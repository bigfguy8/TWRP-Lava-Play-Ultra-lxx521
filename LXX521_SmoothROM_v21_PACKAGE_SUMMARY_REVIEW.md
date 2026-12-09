# LXX521 SmoothROM v2.1 — Consolidated Package Summary

**Device:** Lava Play Ultra 5G (LXX521 / MT6878)
**Android:** 14 (API 34)
**Chipset:** MediaTek MT6878 (Dimensity 7300)
**Build:** 2026-12-02

---

## Packages

| File | Size | SHA-256 | Purpose |
|------|------|---------|---------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | 45 MB | `3d1f259d…3d0127` | Full ROM — 7 stock partitions + system mods; fresh install / full replacement |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | 12 KB | `1e95cd5b…fd112e` | OTA-safe mods only — no partition images; apply over any LXX521 firmware |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | 13 KB | `022afd11…ef7cf0` | Magisk/KernelSU module; auto-applies on boot |
| `LXX521_Stock_Rollback_20261202.zip` | 45 MB | `584c107e…f868fb` | Emergency rollback — 7 stock partitions, 100% stock |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | 45 MB | `4b6fec71…ed5e53` | All-in-One — auto-detects KernelSU/Magisk/Recovery |

Full SHA-256 values: see MANIFEST.txt / PC_COMMANDS.txt.

---

## Prerequisites (do before flashing)

1. **Unlock bootloader** — wipes all user data. Back up first.
2. **Install TWRP recovery** — `fastboot boot twrp_lxx521.img` to test, or flash to the recovery partition.
3. **Battery ≥ 50%** — keep charger connected during flashing.
4. **PC tooling** — `adb` and `fastboot` installed and working.
5. **Stock images** — kept in `/sdcard/lxx521_device_tree/` for rollback.

---

## Flashing steps

### A. Get zips onto the device
Push to internal storage, or sideload directly from PC:

```bash
adb push LXX521_SmoothROM_20261202_fixed_v21.zip /sdcard/
adb push LXX521_Stock_Rollback_20261202.zip /sdcard/
```

Direct sideload (TWRP → Advanced → ADB Sideload first):

```bash
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip
```

### B. Full ROM (`fixed_v21.zip`) — flashes all 7 partitions to both slots

1. Boot TWRP.
2. Fresh install: Wipe → Format Data → type `yes`.
3. Install → select `LXX521_SmoothROM_20261202_fixed_v21.zip` → Swipe.
4. Reboot System.

### C. Universal OTA-safe / root module — no partition writes; preserves root

- TWRP: Install → `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` → Swipe → Reboot.
- Root module: Magisk App → Modules → Install from storage → `LXX521_SmoothROM_20261202_v21_root_module.zip`.

### D. Emergency rollback — 100% stock

TWRP: Install → `LXX521_Stock_Rollback_20261202.zip` → Swipe → Reboot.

Fastboot — flash **both slots** (wrong active slot can leave device unbootable):

```bash
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
fastboot flash vbmeta_system vbmeta_system.img
fastboot flash vbmeta_vendor vbmeta_vendor.img
```

---

## Post-flash verification

```bash
# Scripts installed
adb shell ls -l /system/bin/debloat.sh /system/bin/ram_management.sh /system/bin/restore_bloat.sh /system/etc/init.d/99-battery-optimize

# Overlay present and context correct
adb shell pm list packages | grep -i liquidglass
adb shell "ls -Z /system/product/overlay/LiquidGlassSystemUIOverlay.apk"
# expect: u:object_r:system_file:s0

# ZRAM active
adb shell "cat /proc/swaps | grep zram"
```

Run mods manually if not auto-applied:

```bash
adb shell /system/bin/debloat.sh
adb shell /system/bin/ram_management.sh
adb shell /system/etc/init.d/99-battery-optimize
```

### Checksums (PC)

```bash
sha256sum *.zip
```
Compare against MANIFEST.txt / PC_COMMANDS.txt. Device-side `verify.sh` runs in TWRP/adb shell (`#!/system/bin/sh`), not on Windows.

---

## Review findings vs. source docs

### Missing steps

1. **No push-to-device step.** PC_COMMANDS.txt opens with `adb pull` from `/sdcard` but never says how the zips got onto the phone.
2. **No bootloader-unlock command** and no data-wipe warning attached to it (listed as a prerequisite only).
3. **No TWRP install/boot step** (`fastboot boot` vs. flashing recovery).
4. **No slot handling** in fastboot commands — docs claim "both slots" but list images without `_a`/`_b` or `--slot`.
5. **No wipe/format-data recommendation** for fresh full-ROM installs (dirty-flash risk).
6. **No overlay enablement check** after flashing (`pm` / overlay manager state).
7. **`verify.sh` is device-side** (`#!/system/bin/sh`) but README_QUICKSTART tells PC users to run it; Windows lacks `sha256sum` natively.
8. **`all_in_one.zip` omitted** from RELEASE_NOTES.md package table (present in MANIFEST.txt and checksum lists).

### Safety risks

- Bootloader unlock erases all user data — no warning in the steps themselves.
- Flashing `vbmeta*` images while AVB is enforced can hard-brick or block boot; no disable-verification guidance.
- `debloat.sh` removes 100+ packages with no published exclusion list; "Mediatek telephony preserved" is claimed but not evidenced — audit before running, or risk losing calls/SMS.
- Mid-flash failure can leave a bootloop; keep the stock rollback zip accessible.

### Clarity issues

- MANIFEST.txt duplicates its SHA-256 block (lines 45–49 and 84–88).
- PC_COMMANDS.txt ordering is confusing (pull-from-phone before push-to-phone).
- README_QUICKSTART `adb pull /sdcard/LXX521_SmoothROM_v21_Complete_Project` pulls a directory not laid out that way on device.
