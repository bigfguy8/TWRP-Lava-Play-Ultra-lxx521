LXX521 SmoothROM v2.1.1 - Quick Start
======================================

DEVICE: Lava Play Ultra 5G (LXX521 / MT6878)
FIRMWARE: Android 15 (API 35) - SW_V13 (260810)
/system: EROFS read-only -> mods ship via KernelSU/Magisk module ONLY

==================================================
RECOMMENDED INSTALL (no partition writes)
==================================================
1. Verify checksums (PC):
   powershell -ExecutionPolicy Bypass -File verify.ps1 -Path . -List CHECKSUMS.txt
2. Push and install:
   adb push LXX521_SmoothROM_20261202_v21_root_module.zip /sdcard/
   KernelSU app -> Modules -> Install from storage -> root_module.zip
   (or Magisk app -> Modules -> Install from storage)
3. Reboot. service.sh then:
   - pm installs + enables LiquidGlass overlay
   - runs debloat once (telephony preserved)
   - applies RAM + battery/thermal tuning
4. Verify on device:
   adb shell "cmd overlay list | grep -i liquid"
   adb shell "ls -l /system/bin/debloat.sh"        (module magic mount)
   adb shell "cat /proc/swaps | grep zram"

==================================================
FULL PARTITION FLASH (all_in_one, SW_V13 only)
==================================================
1. Verify checksums (above).
2. Firmware check: ro.build.display.id must contain SW_V13 and
   ro.build.version.release must be 15. The all_in_one installer
   enforces this and aborts on mismatch (override file:
   /sdcard/LXX521_ALLOW_FIRMWARE_MISMATCH - use only if you know why).
3. adb push LXX521_SmoothROM_20261202_v21_all_in_one.zip /sdcard/
4. TWRP -> Install -> all_in_one.zip -> Swipe -> Reboot
   (flashes 7 images to BOTH A/B slots; installs module to
   /data/adb/modules; ZERO /system writes; never touches
   nvram/nvdata/protect*/md1*)

==================================================
EMERGENCY ROLLBACK
==================================================
TWRP -> Install -> LXX521_Stock_Rollback_20261202.zip -> Reboot
Or fastboot the 7 stock images from device_tree/ (SW_V13 matched).
NVRAM/IMEI partitions are never flashed.

==================================================
CHECKSUMS
====================================================
Authoritative list: CHECKSUMS.txt (workspace root; a zip cannot
contain its own hash). Contents:

LXX521_SmoothROM_20261202_fixed_v21.zip              3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127
LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip 1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e
LXX521_SmoothROM_20261202_v21_root_module.zip        6bb869afa434a541b35d9b3c73f30bc125a77d786e58 [v2.1.1]
LXX521_Stock_Rollback_20261202.zip                   584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53
LXX521_SmoothROM_20261202_v21_all_in_one.zip         4a461be9b74e47668979cf90f4d1b5a99e44296b5e992288569ed1942b9b60f7 [v2.1.1]

Note: copy/paste truncated? Trust CHECKSUMS.txt - it is generated
by build_zip.ps1 and verified by verify.ps1/verify.sh.
