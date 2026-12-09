# LXX521 SmoothROM v2.1.1 — All-in-One ZIP (Android 15 / EROFS revision)

**Device:** Lava Play Ultra 5G (LXX521 / MT6878)
**Firmware target:** Android 15 (API 35) — SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`)
**/system:** EROFS, read-only — this installer performs **zero** `/system` writes.

## What changed vs v2.1.0

| Area | v2.1.0 | v2.1.1 |
|------|--------|--------|
| Mods | `cp` to `/system/bin` (impossible on EROFS — failed silently) | KSU/Magisk module payload → `/data/adb/modules/LXX521_SmoothROM` |
| Overlay | copy to `/system/product/overlay` | `pm install` + `cmd overlay enable` at first boot (`service.sh`) |
| Firmware | no check | hard guard: SW_V13 + Android 15, abort on mismatch (override: `/sdcard/LXX521_ALLOW_FIRMWARE_MISMATCH`) |
| Slots | both slots | both slots (`dd`, fsync), unchanged |
| Shell | `set -euo pipefail` (breaks Android `mksh`) | POSIX `set -u` |

## Contents

| Path | Role |
|------|------|
| `META-INF/com/google/android/update-binary` | Recovery controller: firmware guard → dual-slot flash → module install → verify |
| `META-INF/com/google/android/updater-script` | Dummy (edify never executed; logic is in update-binary) |
| `module/` | Full KSU/Magisk module payload (module.prop, service.sh, post-fs-data.sh, system/bin scripts, overlay APK) |
| `boot.img` … `vbmeta_vendor.img` | 7 SW_V13 stock images (A/B both slots) |
| `docs/` | This README, CHECKSUMS.txt pointer, flash & audit runbook |

## Prerequisites

1. **Bootloader unlocked** (wipes all user data — back up first).
2. **Battery ≥ 50%**, charger connected.
3. **Firmware check** (automatic in installer): `ro.build.display.id` contains `SW_V13` AND `ro.build.version.release` = `15`. Mismatched `device_tree/*.img` on other firmware **can brick**.
4. Stock rollback zip kept on device.

## Flash

```bash
adb push LXX521_SmoothROM_20261202_v21_all_in_one.zip /sdcard/
# TWRP → Install → select zip → Swipe → Reboot
# or: TWRP Advanced → ADB Sideload, then:
adb sideload LXX521_SmoothROM_20261202_v21_all_in_one.zip
```

At first boot the module's `service.sh` runs automatically:
- `pm install` + `cmd overlay enable --user 0 com.smoothrom.liquidglass.overlay`
- one-shot debloat (telephony preserved: ims/telecom/telephony/mms/stk never disabled)
- RAM (ZRAM/ZSWAP/KSM/LMKD) + battery/thermal tuning

## Verify (post-flash)

```bash
adb shell getprop sys.boot_completed                       # 1
adb shell "cmd overlay list | grep -i liquid"              # [x] com.smoothrom.liquidglass.overlay
adb shell "pm path com.smoothrom.liquidglass.overlay"      # package installed via pm
adb shell "ls -l /system/bin/debloat.sh"                   # module magic mount view
adb shell su -c 'ls -l /data/adb/modules/LXX521_SmoothROM' # real module dir (root)
adb shell "cat /proc/swaps | grep zram"                    # zram active
```

## Checksums

Authoritative list lives **outside** the zips (a zip cannot contain its own hash): `CHECKSUMS.txt` at the workspace root and in `docs/`.

```powershell
powershell -ExecutionPolicy Bypass -File verify.ps1 -Path <zips-dir> -List CHECKSUMS.txt
```
```bash
sh verify.sh <zips-dir> <dir-with-CHECKSUMS.txt>
```

## Safety notes

- vbmeta images flash to both slots; if AVB blocks boot after flashing, use `fastboot flash vbmeta --disable-verity --disable-verification vbmeta.img` (bootloader must be unlocked).
- Bootloop → TWRP → `LXX521_Stock_Rollback_20261202.zip` (never touches nvram/nvdata/protect*/md1*).
- NVRAM/IMEI/baseband partitions are never flashed by any path in this package.

## Build

```powershell
# On PC (forward-slash-safe zip entries via .NET ZipArchive):
powershell -ExecutionPolicy Bypass -File build_zip.ps1
```
