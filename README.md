# WTLI2CArrowLake

Renamed from `LegionI2CArrowLake` on 2026-10-31; the kext is still `LegionI2CArrowLake.kext`. Old links redirect here.

A codeless kext (one `Info.plist`, no binary) that lets VoodooI2C drive the I2C controllers of Intel's Arrow Lake-HX / 800-series PCH (`8086:7F4C` to `7F4F`, `7F7A` and `7F7B`), so an I2C touchpad on those laptops works in macOS. VoodooI2C 2.9.1 only matches Sunrise Point, Cannon Lake, Comet Lake and Ice Lake controller IDs; this adds a personality for the Arrow Lake ones with the right timing values and the controller class that wakes the device from D3hot.

Written for a Lenovo Legion 5 15IAX10, whose ELAN06FA touchpad (`PNP0C50`, ACPI `\_SB.PC02.I2C1.TPD0`) sits on I2C1 = `8086:7F4D`.

## Status

| What | Tested on | Result |
|---|---|---|
| Touchpad ELAN06FA on `8086:7F4D` | Legion 5 15IAX10, VoodooI2C 2.9.1 + VoodooI2CHID, macOS 15.8.1, 26.7.1 (25G241) and 26.7.2 (25G332), OpenCore 1.0.8 | pointer, tap, two-finger scroll working since 2026-10-16, except after Windows (cold start needed); interrupt polled (`-vi2c-force-polling`), see below |
| Touchpad on `8086:7F7A` (1.2.0) | Chiledog's Arrow Lake laptop, VoodooI2C 2.9.1 + VoodooI2CHID ([#4](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/4)) | VoodooI2CHID attaches and the touchpad works (2026-10-28); with a VoodooI2C master build it does not, master has no `VoodooI2CPCILakeController` |

## What it can't do

- It needs `-vi2c-force-polling`: VoodooGPIO has no community data for the Arrow Lake GPIO controllers (`INTC1082` / `INTC1084`), so the touchpad interrupt cannot be routed and VoodooI2C polls instead. That costs a little CPU and latency, and lowers the report rate (see below).
- It does not fix a touchpad that stays dead after Windows ([#3](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/3), open). After a Windows session, or a forced power-off, the ELAN06FA can give no input for the whole macOS boot, through any number of restarts. The stack loads, but VoodooI2C never logs `Putting device into Precision Touchpad Mode`. A cold start brings it back: shut down, wait about 10 seconds, power on. Until that is fixed, shut down instead of restarting after you used Windows.
- In polling mode the touchpad reports about 73 times a second while a finger moves ([#2](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/2), open). Interrupt-driven precision touchpads usually report at 125 Hz or more, so motion can be less smooth than it should be.
- It only matches the controller. Your touchpad still needs the right VoodooI2C satellite (VoodooI2CHID for `PNP0C50` HID-over-I2C devices) and an ACPI `_STA` that says the device is present under Darwin.
- Tested on two laptops: the Legion 5 15IAX10 (`7F4D`) and one user's Arrow Lake laptop (`7F7A`). The other matched IDs (`7F4C`, `7F4E`, `7F4F`, `7F7B`) have not been tested with this kext.

## Installation

1. Install VoodooI2C (with its VoodooGPIO and VoodooI2CServices plugins) and VoodooI2CHID the usual way. If VoodooPS2 is also loaded, load only one copy of VoodooInput. Then pick by your controller's device ID (on the Legion the controller is named `I2C1`: `ioreg -r -n I2C1 -l | grep device-id`; on other laptops the name differs, so list all of them with `ioreg -r -c IOPCIDevice -l -w0 | grep -E '"name"|"device-id"'`, or read your touchpad's bus in Windows. The value is little-endian bytes: `<4d7f0000>` is `7F4D`, `<7a7f0000>` is `7F7A`. We did not run the second command) and VoodooI2C version:

   | Your controller | VoodooI2C 2.9.1 release (the newest release) | VoodooI2C master from f8371ef3 (2026-12-15), no release yet |
   |---|---|---|
   | `7F4C` to `7F4F` | Install this kext. Tested on `7F4D`. | Do not install this kext. Master matches these IDs itself ([PR #602](https://github.com/VoodooI2C/VoodooI2C/pull/602), tested on `7F4C`, `7F4D` and `7F4E` of another 275HX laptop). We have not run it on our own `7F4D`. |
   | `7F7A`, `7F7B` | Install this kext. Tested on `7F7A` ([#4](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/4)). | Nothing matches these IDs. This kext does not help either: its `IOClass` is gone on master (see below). Use the 2.9.1 release with this kext. |

   Master between 054d5d1 (2025-11-25) and f8371ef3 matches none of these IDs. Master dropped `VoodooI2CPCILakeController` in 054d5d1 ([PR #575](https://github.com/VoodooI2C/VoodooI2C/commit/054d5d1297)) and moved the D0 write into the plain `VoodooI2CPCIController`, so on any master build the `IOClass` below finds no class and this kext never binds. The owner of an ASUS FX608LP reports that naming `VoodooI2CPCIController` there works for his `7F4E`; we have not tested that, and we do not ship a plist for it.
2. Copy `LegionI2CArrowLake.kext` to `EFI/OC/Kexts/` and add it to `config.plist`, `Kernel > Add`, after VoodooI2C and VoodooI2CHID:

   ```
   BundlePath      LegionI2CArrowLake.kext
   ExecutablePath  (empty)
   PlistPath       Contents/Info.plist
   MinKernel       (empty)
   MaxKernel       (empty)
   Enabled         true
   ```

3. Add `-vi2c-force-polling` to `boot-args`.
4. Reboot and check:

   ```
   ioreg -r -c VoodooI2CPCILakeController -l -w0 | grep -E 'IOPCIMatch|I2CClkRate|COMP'
   ioreg -r -c VoodooI2CHIDDevice | head
   ```

5. Rollback: set `Enabled` to false. It has no code, so the worst case is a touchpad that stays dead.

## Properties

| Key | Value | Where it comes from |
|---|---|---|
| `IOPCIMatch` | `0x7f4c8086&0xFFFCFFFF 0x7f7a8086&0xFFFEFFFF` | matches 7F4C to 7F4F (I2C #0 to #3) and 7F7A, 7F7B (I2C #4, #5) |
| `IOClass` | `VoodooI2CPCILakeController` | the VoodooI2C controller class that forces the function to D0 through PMCSR before touching it |
| `I2CClkRate` | 133000000 | Linux `intel-lpss-pci.c`, `bxt_i2c_info` for these IDs |
| `I2CSdaHoldTimeNs` | 42 | same |
| `I2CSdaFallingTimeNs` | 171 | same |
| `I2CSclFallingTimeNs` | 208 | same |
| `IOProbeScore` | 9999 | above VoodooI2C's own personalities, which do not match anyway |

## How it works

VoodooI2C's controller personalities carry the clock and timing values per PCH generation and name a controller class. Linux gives the Arrow Lake-HX LPSS I2C functions the same `bxt_i2c_info` timing table as Ice Lake (0x34E8), so the Ice Lake values are copied. The first version used the plain `VoodooI2CPCIController` class and failed: the firmware leaves the controller in D3hot, every register read returned `0xffffffff` (`COMP_TYPE` included), and VoodooI2C gave up. The `VoodooI2CPCILakeController` class writes the PMCSR (capability 0x80) to bring the function to D0 first, which is what 1.1.0 changed. More in [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Credits

- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C) (alexandred and contributors, GPL-3.0): the driver this plugs into.
- Linux `drivers/mfd/intel-lpss-pci.c`: the device IDs and timing table.
- [CENSEDAXIS20025/ASUS-FX608LP-Hackintosh-Multiboot](https://github.com/CENSEDAXIS20025/ASUS-FX608LP-Hackintosh-Multiboot): an ASUS FX608LP with the same Core Ultra 9 275HX and an ELAN touchpad on `8086:7F4E`. Its notes were the first to show that this personality does not bind on a VoodooI2C master build, and describe patches for pads whose interrupt looks like a valid APIC pin (at or below 0x2f), where VoodooI2C returns before it reads `-vi2c-force-polling`; no code from it is in this repository.
- [bafcz/Hackintosh_LegionY9000P-IRX8_RaptorLake-HX](https://github.com/bafcz/Hackintosh_LegionY9000P-IRX8_RaptorLake-HX) (GPL-3.0, bafcz): an interrupt-driven ELAN06FA touchpad on a Raptor Lake-HX Legion through a modified VoodooI2C and a VoodooGPIO pin table, the route we would follow to get Arrow Lake off polling ([#1](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/1)); no code from it is in this repository.

## Licence

The `Info.plist` is ISC (see `LICENSE`). VoodooI2C itself is GPL-3.0 and is not included here.
