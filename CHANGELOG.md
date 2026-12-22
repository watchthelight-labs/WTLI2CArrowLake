# Changelog

## Unreleased

- Release zip: `tools/package.sh <zip>` makes it with `LICENSE` next to the kext folder and fails when either is missing; CI runs it and `tests/package_test.sh` on every push. The 1.2.0 zip and the ones before it have no `LICENSE`. No change to the kext.
- Docs: VoodooI2C is GPL-3.0 (its `LICENSE.txt`, also at 2.9.1), not GPL-2.0 as the README said.
- Docs: the README has a table of which controller ID needs this kext with which VoodooI2C. For `7F4C` to `7F4F` a VoodooI2C master build from f8371ef3 matches them itself, so this kext is for the 2.9.1 release only; `7F7A` and `7F7B` are still only matched here, and not on master. HOW-IT-WORKS says what master changed and that VoodooI2C's own fix for the interrupt type (3e30404d) replaces a nub patch we had drafted. No change to the kext.
- README: lists two open problems, the touchpad that stays dead after Windows until a cold start ([#3](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/3)) and the polling rate of about 73 Hz ([#2](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/2)).

## 1.2.0 (2026-10-28)

- Also matches I2C #4 and #5 of the 800-series PCH (`8086:7F7A`, `7F7B`), which some laptops use for the touchpad. Linux drives them with the same LPSS I2C settings as 7F4C. Tested the same day by Chiledog on an Arrow Lake laptop with its touchpad on 7F7A ([#4](https://github.com/watchthelight-labs/WTLI2CArrowLake/issues/4)): works with the VoodooI2C 2.9.1 release and VoodooI2CHID. The Legion 5 touchpad sits on 7F4C-7F4F.

## 1.1.0 (2026-10-16)

- Controller class changed to `VoodooI2CPCILakeController`, which brings the function out of D3hot through PMCSR before using it. 1.0.0 read `0xffffffff` from every register and the touchpad stayed dead.

## 1.0.0 (2026-10-15)

- First version: VoodooI2C personality for `8086:7F4C` to `7F4F` with the Ice Lake / `bxt_i2c_info` timing values.
