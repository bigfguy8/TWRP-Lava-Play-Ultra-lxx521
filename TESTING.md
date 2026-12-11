# TWRP Testing Guide - Lava Play Ultra 5G (lxx521)

## Latest Build

- **v3.2.11-decrypt** (tag) / run #126: see `BUILD_STATUS.md` for verified status. Physical decrypt / vibration / timezone testing pending.
- v3.0 (TEE-active, community test): [v3.0-lxx521](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases/tag/v3.0-lxx521)
- v1.6.1-safe (guaranteed boot, no TEE): [v1.6.1-safe-lxx521](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases/tag/v1.6.1-safe-lxx521)

## Before Flashing (gates — stop if any fail)

1. Battery >= 70%
2. Stock backup verified read-only: `vendor_boot_<slot>` (stock SHA256 prefix `4242b560...`) + `vbmeta*`, `sha256sum -c SHA256SUMS` exit 0
3. Artifact verified: size <= 67108864 bytes, magic `VNDRBOOT` header v4, `sha256sum -c SHA256SUMS` exit 0
4. Device in fastboot: `unlocked: yes`, `current-slot: a`

## Flash (gated, fastboot only)

- `fastboot flash vendor_boot_a <verified-vendor_boot.img>` -> `fastboot reboot recovery`
- Active slot `_a` shown; use the active slot. Never flash `vbmeta*`. Never use `mtk.py w` or `dd` to block devices.
- Do **NOT** flash to a `recovery` partition (recovery lives in `vendor_boot` on this device).

## Post-Flash Test Matrix

| # | Test | Expected (PASS) | Fail Meaning |
|---|------|------|---|
| 1 | Phone boots into TWRP | TWRP UI, no bootloop | Bootloop -> flash stock |
| 2 | Touch works | Responsive | TWRP touch missing |
| 3 | **Internal Storage** | Shows real GB, **NOT 0MB** | 0MB = TEE fail |
| 4 | FBE decrypt | Files visible in Internal Storage | Data not decrypted |
| 5 | Backup / Restore | Works to SD / OTG | Feature broken |
| 6 | ADB sideload | `adb sideload` works | Not supported |
| 7 | OTG mount | USB stick accessible | Storage init missing |
| 8 | Reboot to system | Boots back to Android | Bootchain broken |
| 9 | Vibration / haptics | Vibrate on tap/action | No `/sys/class/leds/*vibrator*` or timed_output node; check modules |
| 10 | Timezone / clock | Correct local time (`date`, `persist.sys.timezone`) | Clock/timezone wrong; check after decrypt |

## The Key TEE Test

After flashing, open TWRP -> **Install -> Select Storage -> Internal Storage**:

- **0MB** -> TEE fail -> collect log (below)
- **Real size** -> TEE working -> success

## Log Collection

```bash
# Pull recovery log
adb pull /tmp/recovery.log

# TEE-specific log
adb pull /tmp/recovery_tee.log
```

## TEE Status Check

```bash
# Verify teed running
getprop | grep -i trustkernel
getprop | grep -i teed

# Verify keymint + gatekeeper
getprop | grep keymint
getprop | grep gatekeeper
```

## Recovery if Fail (rollback to stock)

```bash
# Verified read-only stock backup:
fastboot flash vendor_boot_a <stock-vendor_boot_a.img>
# Then reboot to system / recovery as needed.
```

## Report Issues

Create an issue: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/issues

Include:
- Build version + SHA256
- Boot status (PASS/FAIL)
- Internal storage size (0MB or real MB)
- `recovery.log` + `recovery_tee.log`
- Screenshots
