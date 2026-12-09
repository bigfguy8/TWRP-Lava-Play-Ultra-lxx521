# LXX521 SmoothROM v2.1.1 — All-in-One Flash & Audit Runbook

**Device:** Lava Play Ultra 5G (LXX521 / MT6878)  
**Firmware:** Android 15 (API 35) — SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`, incremental 260810)  
**/system:** EROFS, read-only — v2.1.1 performs **zero** `/system` writes; mods ship via KernelSU/Magisk module (`/data/adb/modules/LXX521_SmoothROM`), overlay via `pm install` + `cmd overlay enable`  
**Operator:** executes all steps locally (V cannot physically access the device)

**Rule:** flash only after SHA-256 verification passes and stock rollback images are confirmed present.  
**NVRAM/IMEI rule:** never flash nvram/nvdata/protect*/md1* partitions; the stock rollback set excludes them by design.

---

## Phase 0 — Pre-flight (operator PC)

### 0.1 Confirm stock rollback images present
```bash
ls -l /sdcard/lxx521_device_tree/
# expect: boot.img init_boot.img vendor_boot.img dtbo.img
#         vbmeta.img vbmeta_system.img vbmeta_vendor.img
```
If any are missing, extract them from `LXX521_Stock_Rollback_20261202.zip` before proceeding.  
**Do not flash NVRAM/IMEI partitions** (`nvram`, `nvdata`, `protect_f`, `protect_s`, `md1_*`) under any circumstance.

### 0.2 Verify SHA-256 checksums

**Windows PowerShell (native):**
```powershell
pwsh -File verify.ps1 -Path C:\path\to\zips
# expect: [OK] for all 5 files; exit code 0
```

**Linux / macOS / Android recovery / Git-Bash:**
```bash
sh verify.sh /path/to/zips
# expect: [OK] for all 5 files; exit code 0
```

**Expected hashes** (from `docs/CHECKSUMS.txt` / `MANIFEST_all_in_one.txt`):
- `LXX521_SmoothROM_20261202_fixed_v21.zip`              `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127`
- `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e`
- `LXX521_SmoothROM_20261202_v21_root_module.zip`        `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd`
- `LXX521_Stock_Rollback_20261202.zip`                   `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53`
- `LXX521_SmoothROM_20261202_v21_all_in_one.zip`         `<computed after build>`

**Abort** if any `[FAIL]` or `[MISSING]`.

### 0.3 Prerequisites
- Bootloader unlocked (unlock wipes all user data — back up first).
- TWRP recovery installed or Magisk/KernelSU recovery environment reachable.
- Battery ≥ 50%, charger connected.
- `adb`/`fastboot` working on PC.

---

## Phase 1 — Flash

### 1.0 Firmware match warning (device_tree/*.img)
The 7 partition images in this package are **SW_V13 / Android 15** builds.
Before flashing partitions, confirm the device firmware:
```bash
adb shell getprop ro.build.display.id     # must contain SW_V13
adb shell getprop ro.build.version.release  # must be 15
```
The all_in_one installer re-checks this from `/system/build.prop` at flash
time and **aborts on mismatch**. Overriding requires the marker file
`/sdcard/LXX521_ALLOW_FIRMWARE_MISMATCH` — flashing SW_V13 images on other
firmware can hard-brick. For fastboot, perform this check manually.

### 1.1 Push the ZIP to the device
```bash
adb push LXX521_SmoothROM_20261202_v21_all_in_one.zip /sdcard/
```

### 1.2 Boot TWRP and flash
1. `adb reboot recovery` (or hardware key combo to TWRP).
2. In TWRP: **Install** → select `LXX521_SmoothROM_20261202_v21_all_in_one.zip` → **Swipe to confirm**.
3. The `update-binary` controller logs: environment detected, target slots, each partition flashed, mods installed, self-checksum result.
4. **Reboot System**.

### 1.3 Sideload alternative (TWRP → Advanced → ADB Sideload)
```bash
adb sideload LXX521_SmoothROM_20261202_v21_all_in_one.zip
```

---

## Phase 2 — Bootloop detection (first 3–5 minutes after reboot)

Watch the device screen and `adb` concurrently.

### 2.1 Live boot (PASS)
| Indicator | Expected |
|-----------|----------|
| Screen | Boot animation (`bootanimation.zip`) plays smoothly, progresses, then settles to lockscreen/home |
| `adb` | Stays connected; `adb devices` lists the device |
| `getprop sys.boot_completed` | Eventually returns `1` |
| logcat | `bootanimation`, `surfaceflinger`, `init` progress lines; no repeating `restarting`/`panic` |
| /proc/swaps | `/dev/block/zram0` present after debloat runs |

### 2.2 Bootloop / restart loop (FAIL)
| Indicator | Expected |
|-----------|----------|
| Screen | Boot animation starts, cuts to black, device reboots; animation restarts from frame 0 repeatedly |
| `adb` | Connects, then drops repeatedly (`device` ↔ `offline` ↔ empty) |
| logcat (captured in recovery) | Repeated `init: Service ... is restarting`, `process died`, or kernel panic; `last_kmsg` shows crash |
| `getprop` | `sys.boot_completed` never reaches `1` before next reboot |

**Distinguishing test:** If `adb shell` stays connected long enough to run `getprop sys.boot_completed` and it returns `1`, it is a live boot, not a loop. If `adb` drops before you can run a second command, treat as bootloop.

---

## Phase 3 — Bootloop recovery (only if Phase 2 = FAIL)

### 3.1 First attempt — format data (dirty-flash residue)
Boot to TWRP:
1. **Wipe** → **Format Data** → type `yes`.
2. **Reboot System**.
3. Re-run Phase 2 detection.

### 3.2 Second attempt — flash stock rollback (preserves NVRAM/IMEI)
Boot to TWRP:
1. **Install** → `LXX521_Stock_Rollback_20261202.zip` → **Swipe**.
2. **Reboot System**.

This restores the 7 stock partitions (boot, init_boot, vendor_boot, dtbo, vbmeta, vbmeta_system, vbmeta_vendor). It intentionally does **not** touch NVRAM/IMEI partitions.

### 3.3 Third attempt — fastboot flash individual stock images
From PC (bootloader/fastboot mode):
```bash
fastboot flash boot /sdcard/lxx521_device_tree/boot.img
fastboot flash init_boot /sdcard/lxx521_device_tree/init_boot.img
fastboot flash vendor_boot /sdcard/lxx521_device_tree/vendor_boot.img
fastboot flash dtbo /sdcard/lxx521_device_tree/dtbo.img
fastboot flash vbmeta /sdcard/lxx521_device_tree/vbmeta.img
fastboot flash vbmeta_system /sdcard/lxx521_device_tree/vbmeta_system.img
fastboot flash vbmeta_vendor /sdcard/lxx521_device_tree/vbmeta_vendor.img
fastboot reboot
```

### 3.4 Partitions that must never be flashed (NVRAM/IMEI/calibration)
```
nvram, nvdata, protect_f, protect_s, protect1, protect2,
md1_rom, md1_arm7, md1_dsp, md1_boot, nvram_*
```
Flashing these can permanently destroy IMEI/baseband calibration. The stock rollback ZIP and the fastboot list above exclude them.

---

## Phase 4 — Full post-flash audit

Run after a confirmed live boot. All commands via `adb shell` unless noted.

### 4.1 Build script audit (`build_all_in_one.sh`)
```bash
# On the source tree (PC side):
sh -n build_all_in_one.sh                # syntax check; expect no output
grep -n "zip -r" build_all_in_one.sh     # confirm META-INF system docs packaged
grep -n "MANIFEST_all_in_one.txt" build_all_in_one.sh  # confirm manifest included
```
**Pass:** syntax clean; ZIP root contains `META-INF/`, `system/`, `docs/`, `MANIFEST_all_in_one.txt`.

### 4.2 update-binary audit (controller logic)
Inspect `META-INF/com/google/android/update-binary` for these behaviors:

| Check | What to confirm |
|-------|-----------------|
| Env detect | `detect_env()` returns twrp/magisk/ksu/unknown |
| Slot detection | `detect_slots()` returns `_a _b` or the active `_a`/`_b`; no double-underscore bug |
| Dual-slot flash | `dd` issued for `<name>_a` AND `<name>_b` for boot/init_boot/vendor_boot/dtbo |
| vbmeta safety | vbmeta/vbmeta_system/vbmeta_vendor flashed to both slots; `avbctl disable-verification` attempted when present |
| Mods install | module payload → `/data/adb/modules/LXX521_SmoothROM` (EROFS-safe); scripts magic-mount into the `/system/bin` **view** at boot; no `/system` writes |
| Overlay install | `pm install` + `cmd overlay enable --user 0 com.smoothrom.liquidglass.overlay` in `service.sh` (idempotent) — never a `/system/product/overlay` copy |
| Overlay SELinux | `chcon u:object_r:system_file:s0` on LiquidGlassSystemUIOverlay.apk |
| First-boot debloat | `/system/etc/init.d/99-run-debloat` written with `sleep 30` + `/system/bin/debloat.sh` |
| Self-verify | ZIP hash compared against MANIFEST_all_in_one.txt via sha256sum |

**Static findings on the delivered source (V audit):**
- `detect_slots()` fixed: `_a`/`_b` passthrough, `a`/`b` → `_a`/`_b` (no `__a`).
- `set -u` without `set -e`: a failed `dd`/`mount` is logged but does not abort; `flash_to_slots` return code is not checked by `main`. **Operational note:** watch TWRP install log for `[!]` errors; treat any `dd failed` line as a failed flash even if the ZIP reports "complete".
- `extract_pkg` requires `unzip` or `busybox` — both present in TWRP.
- `avbctl` call is guarded with `|| true`; on recoveries without `avbctl` it is silently skipped.

### 4.3 vbmeta / slot handling audit
```bash
adb shell "ls -l /dev/block/by-name/ | grep -E '^(boot|init_boot|vendor_boot|dtbo|vbmeta)'"
# expect: boot_a boot_b init_boot_a init_boot_b vendor_boot_a vendor_boot_b
#         dtbo_a dtbo_b vbmeta_a vbmeta_b vbmeta_system_a vbmeta_system_b
#         vbmeta_vendor_a vbmeta_vendor_b
```
**Pass:** both `_a` and `_b` block devices exist for all 7 partition families.

AVB state (optional, requires root/adb root):
```bash
adb root
adb shell avbctl get-vbmeta-state 2>/dev/null || echo "avbctl not available in userspace"
```

### 4.4 debloat.sh telephony safety audit
```bash
# 1. Confirm protected packages still enabled
adb shell pm list packages enabled | grep -E 'ims|telecom|telephony|mms|stk' | grep -i mediatek
# expect: com.mediatek.ims, com.mediatek.telecom, com.mediatek.telephony present

adb shell pm list packages enabled | grep -E 'com.android.mms|com.android.stk'
# expect: com.android.mms, com.android.stk present

# 2. Confirm debloat log shows them skipped
adb shell cat /cache/lxx521_debloat.log
# expect: lines "[keep] com.mediatek.ims (telephony protected)" etc.

# 3. Confirm bloat candidates disabled
adb shell pm list packages disabled | grep -E 'youtube|photos|chrome|wellbeing'
# expect: selected Google/Lava/MTK extras listed as disabled

# 4. Telephony functional check
adb shell dumpsys telephony.registry | head -n 20
# expect: call state, service state output (not "not registered" permanently)
```
**Pass:** all five protected packages enabled; debloat log shows `[keep]` for each; `dumpsys telephony.registry` returns telephony state.

### 4.5 Post-flash device state audit
```bash
# A. Module installed (real files) + scripts visible via magic mount
adb shell su -c 'ls -l /data/adb/modules/LXX521_SmoothROM'
# expect: module.prop service.sh post-fs-data.sh customize.sh uninstall.sh overlay/ system/
adb shell ls -l /system/bin/debloat.sh /system/bin/ram_management.sh /system/bin/restore_bloat.sh /system/bin/verify.sh
# expect: all four present (module magic-mount view) after reboot

# B. Module service ran
adb shell su -c 'cat /data/adb/modules/LXX521_SmoothROM/logs/service.log | tail -n 20'
# expect: "overlay installed" / "debloat completed (one-shot)" / tuning applied
# and the one-shot marker exists:
adb shell su -c 'ls -l /data/adb/modules/LXX521_SmoothROM/.debloat_done'

# C. Overlay installed via pm and ENABLED (replaces v2.1.0 file-copy check)
adb shell "pm path com.smoothrom.liquidglass.overlay"
# expect: package:/data/app/.../base.apk
adb shell "cmd overlay list | grep -i liquid"
# expect: [x] com.smoothrom.liquidglass.overlay  ([x] = enabled)

# D. ZRAM active
adb shell su -c 'cat /proc/swaps | grep zram'
# expect: /dev/block/zram0 partition ... (size/priority vary by build)

# F. Boot completed
adb shell getprop sys.boot_completed
# expect: 1

# G. Governor / CPU boost
adb shell cat /sys/devices/system/cpu/cpufreq/schedutil/up_rate_limit_us
# expect: 500000
adb shell cat /sys/module/cpu_boost/parameters/enabled
# expect: 0

# H. logcat sanity (no reboot loop)
adb logcat -d | tail -n 50
# expect: recent boot lines, surfaceflinger/bootanimation/init; NO repeating "restarting" or panic
```
**Pass:** all checks return expected values; `/proc/swaps` shows zram; overlay context is `system_file:s0`; telephony packages enabled.

---

## Phase 5 — Sign-off

Record results:
```
[ ] Checksums verified (all 5 OK)
[ ] Stock rollback images present & NVRAM/IMEI excluded
[ ] Flash completed without dd errors in TWRP log
[ ] Boot animation completed → lockscreen (live boot, not loop)
[ ] getprop sys.boot_completed = 1
[ ] Telephony packages enabled (ims/telecom/telephony/mms/stk)
[ ] Overlay context u:object_r:system_file:s0; overlay state=true
[ ] /proc/swaps shows zram active
[ ] logcat clean (no restart loop)
```
If any box is unchecked → Phase 3 recovery → re-audit.
