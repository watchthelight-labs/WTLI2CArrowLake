# How LegionI2CArrowLake works

## The problem

VoodooI2C matches Intel LPSS I2C controllers by PCI ID, one personality per PCH generation, each carrying the bus clock and the SDA/SCL timing values for that silicon. 2.9.1 knows Sunrise Point, Cannon Lake, Comet Lake and Ice Lake. The Arrow Lake-HX / 800-series PCH functions `8086:7F4C`, `7F4D`, `7F4E`, `7F4F` (I2C #0 to #3) and `7F7A`, `7F7B` (I2C #4, #5) are not in the list, so nothing attaches and a touchpad on those buses never appears.

## The timing values

Linux `drivers/mfd/intel-lpss-pci.c` assigns these IDs `bxt_i2c_info`: clock 133 MHz, SDA hold 42 ns, SDA falling 171 ns, SCL falling 208 ns. VoodooI2C's Ice Lake personality (0x34E8, also `bxt_i2c_info` in Linux) carries exactly those numbers, so the personality here is the Ice Lake one with the `IOPCIMatch` changed to `0x7f4c8086&0xFFFCFFFF 0x7f7a8086&0xFFFEFFFF`: the first entry masks the two low bits of the device ID and covers 7F4C to 7F4F, the second masks one bit and covers 7F7A and 7F7B (added in 1.2.0).

## D3hot

Version 1.0.0 used `VoodooI2CPCIController` as the class and did not work: the controller enumerated, VoodooI2C attached, and every register read returned `0xffffffff`, including `COMP_TYPE`, which the driver checks first. That is what a PCI function in D3hot looks like: the firmware had left the unused I2C controller powered down, and nothing had brought it back. VoodooI2C's `VoodooI2CPCILakeController` subclass (used for its Ice Lake and newer personalities) writes the power management control register (PMCSR, in the capability at offset 0x80) to put the function in D0 before it maps the registers. Switching the class to that one is the whole of 1.1.0, and the touchpad has worked since.

## VoodooI2C master

Master and the 2.9.1 release differ in two ways that matter here.

- Since [054d5d1](https://github.com/VoodooI2C/VoodooI2C/commit/054d5d1297) (2025-11-25) there is no `VoodooI2CPCILakeController`. `VoodooI2CPCIController` finds the power management capability itself and writes D0, which is what the Lake class did at the fixed offset 0x80. The `IOClass` of this kext names a class that does not exist on master, so the personality cannot bind there.
- Since [f8371ef](https://github.com/VoodooI2C/VoodooI2C/commit/f8371ef39a) (2026-12-15, PR #602) the Ice Lake personality also matches `0x7f4c8086&0xFFFCFFFF`, which is `7F4C` to `7F4F`, with the same clock and timing values as this kext. For those four IDs master does the job of this kext. Its author tested `7F4C`, `7F4D` and `7F4E` on a Legion Y9000P (Core Ultra 9 275HX) and macOS 26.7. We have not booted master on our `7F4D`. If the controller still reads `0xffffffff` there, the D0 write on master is not enough on this firmware, and this kext (with the 2.9.1 release) is the working setup.

`7F7A` and `7F7B` are in neither: master has no entry for them, so they stay supported by this kext on the 2.9.1 release only. A variant of the plist with `IOClass` `VoodooI2CPCIController` for these two IDs could bind on master. Nobody has tested one, so none is shipped.

Which kext to install for which ID is in the README.

## Interrupts

The touchpad's interrupt line is a GPIO pin. VoodooGPIO routes those for the PCH generations it has community data for; Arrow Lake's GPIO controllers (`INTC1082`, `INTC1084`) are not among them. With `-vi2c-force-polling` VoodooI2C polls the device instead, which is what runs here. Adding the Arrow Lake GPIO community tables to VoodooGPIO (from the Linux `pinctrl-meteorlake` / Arrow Lake pinctrl driver) is the proper fix and is not done.

VoodooI2C master has one fix on the VoodooI2C side of this. Commit [3e30404](https://github.com/VoodooI2C/VoodooI2C/commit/3e30404d) (2026-12-01, PR #595) sets the pin's interrupt type before the nub asks for it, which stops delivery from stalling after about 0.3 s on a level-triggered pin. It is only in master, not in the 2.9.1 release, and it needs a VoodooGPIO personality for the pin first. A patch for the nub that we had described in [VoodooI2C issue 591](https://github.com/VoodooI2C/VoodooI2C/issues/591) is therefore not needed. The VoodooGPIO side for Arrow Lake is still open: an unmerged pull request ([VoodooGPIO #24](https://github.com/VoodooI2C/VoodooGPIO/pull/24)) adds opt-in Meteor Point-S interrupts, and one tester has reported on it. Nothing here has run with it.

## Checking

```
ioreg -r -c VoodooI2CPCILakeController -l -w0
```

shows the controller with the four timing properties and, below it, the device nub and `VoodooI2CHIDDevice`. If the controller is there but the register dump shows `0xffffffff`, the D0 transition did not happen; if nothing matches at all, check that `IOPCIMatch` covers your device ID (`ioreg -r -n I2C1 -l | grep device-id`).
