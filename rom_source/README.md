# LXX521 SmoothROM - Complete Build Package

## Features
- ✅ **Smooth Performance**: Custom kernel governor, scheduler, CPU idle
- ✅ **Debloated**: Removes 100+ bloatware packages, disables telemetry
- ✅ **Battery Optimized**: Wakelock blocker, thermal tuning, GPU capping
- ✅ **RAM Management**: ZRAM 4GB, ZSWAP, KSM, LMKD tuned
- ✅ **iOS Liquid Glass**: Frosted glass SystemUI, blur effects, morphing
- ✅ **Easy Flash**: Single flashable ZIP for TWRP

## Structure
```
rom_source/
├── kernel/
│   ├── lxx521_defconfig
│   └── patches/
├── device/
│   └── lava/lxx521/
├── vendor/
│   └── proprietary/
├── build/
│   └── make_rom.sh
├── scripts/
│   ├── debloat.sh
│   ├── ram_management.sh
│   └── init.d/
├── overlay/
│   └── liquid_glass/
├── tools/
│   └── make_flashable_zip.sh
└── README.md
```

## Build Instructions

### 1. Build Custom Kernel
```bash
git clone https://github.com/SiliconxLab/android_device_lava_lxx521-kernel -b lineage-23.2 kernel/lava/lxx521
cd kernel/lava/lxx521
cp ../../rom_source/kernel/lxx521_defconfig arch/arm64/configs/lxx521_defconfig
make O=out ARCH=arm64 lxx521_defconfig
make O=out ARCH=arm64 -j$(nproc) 2>&1 | tee build.log
```

### 2. Build ROM (LineageOS/TWRP)
```bash
repo init -u https://github.com/LineageOS/android.git -b lineage-21
repo sync -j$(nproc)
git clone https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521 device/lava/lxx521
ln -s ../../kernel/lava/lxx521 device/lava/lxx521-kernel
source build/envsetup.sh
lunch twrp_lxx521-eng
mka recoveryimage -j$(nproc)
```

### 3. Create Flashable ZIP (on device)
```bash
sh /sdcard/lxx521_device_tree/rom_source/tools/make_flashable_zip.sh
```

### 4. Flash via TWRP
1. Boot to TWRP
2. Install > Select `LXX521_SmoothROM_YYYYMMDD.zip`
3. Swipe to confirm
4. Reboot

## Safety
- All partition images are **original stock** (not modified)
- System mods only via overlay/scripts (no partition modification)
- Debloat uses `pm disable-user` (reversible)
- Rollback: flash stock images from backup
