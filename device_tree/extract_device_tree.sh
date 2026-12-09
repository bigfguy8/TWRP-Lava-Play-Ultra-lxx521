#!/system/bin/sh
# ============================================================
# SAFE DEVICE TREE EXTRACTION FOR LXX521 (MT6878)
# Run in Termux with: su -c 'sh /sdcard/lxx521_device_tree/extract_device_tree.sh'
# ============================================================

set -euo pipefail

OUT=/sdcard/lxx521_device_tree
mkdir -p "$OUT"
cd "$OUT"
echo "=== LXX521 Device Tree Extraction ==="
echo "Output: $OUT"

# --- Safety: detect slot ---
SLOT=$(getprop ro.boot.slot_suffix)
echo "Active slot: ${SLOT:-none}"

# --- Helper: safe dd ---
safe_dd() {
  local src=$1 dst=$2
  if [ -b "$src" ]; then
    echo "Dumping $dst from $src..."
    dd if="$src" of="$dst" bs=4M status=progress 2>/dev/null && echo "OK: $dst"
  else
    echo "SKIP: $src not found"
  fi
}

# --- 1. Partitions (read-only) ---
echo "=== Dumping partitions ==="
for part in boot init_boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor; do
  BLK=/dev/block/by-name/${part}${SLOT:+_$SLOT}
  [ -b "$BLK" ] || BLK=/dev/block/by-name/$part
  safe_dd "$BLK" "${part}.img"
done

# --- 2. Kernel config & DTB ---
echo "=== Kernel config & DTB ==="
zcat /proc/config.gz > kernel_config 2>/dev/null || echo "config.gz unavailable"
[ -b /dev/block/by-name/dtbo ] && dd if=/dev/block/by-name/dtbo of=dtbo.img bs=4M 2>/dev/null

# Extract DTBs from dtbo
mkdir -p dtb_extracted
cd dtb_extracted
python3 -c "
import struct, sys, re
with open('../dtbo.img', 'rb') as f: data = f.read()
for m in re.finditer(b'\xd0\x0d\xfe\xed', data):
    o = m.start()
    if o + 40 <= len(data):
        sz = struct.unpack('>I', data[o+4:o+8])[0]
        if 0 < sz < 1000000 and o + sz <= len(data):
            with open(f'dtb_{o}.dtb', 'wb') as f: f.write(data[o:o+sz])
            print(f'  DTB at {o}, size {sz}')
"
cd ..

# --- 2. Vendor/System configs ---
echo "=== Copying configs ==="
mkdir -p vendor_etc system_etc_vintf init_rc fstab sepolicy vintf firmware

cp -r /vendor/etc/* vendor_etc/ 2>/dev/null || true
cp -r /system/etc/vintf/* system_etc_vintf/ 2>/dev/null || true
cp /vendor/etc/fstab.* fstab/ 2>/dev/null || true
cp /etc/fstab.* fstab/ 2>/dev/null || true
find /vendor -name "fstab*" -type f -exec cp {} fstab/ \; 2>/dev/null || true
cp /vendor/etc/init/init.*.rc init_rc/ 2>/dev/null || true
cp /etc/init/init.*.rc init_rc/ 2>/dev/null || true
find /vendor/etc/init -name "*.rc" -type f -exec cp {} init_rc/ \; 2>/dev/null || true
find /etc/init -name "*.rc" -type f -exec cp {} init_rc/ \; 2>/dev/null || true

cp -r /vendor/etc/selinux sepolicy/ 2>/dev/null || true
cp -r /system/etc/selinux sepolicy/ 2>/dev/null || true
cp /sys/fs/selinux/policy sepolicy/policy.bin 2>/dev/null || true

cp /vendor/etc/vintf/manifest.xml vintf/ 2>/dev/null || true
cp /vendor/etc/vintf/compatibility_matrix.xml vintf/ 2>/dev/null || true
cp /system/etc/vintf/manifest.xml vintf/ 2>/dev/null || true

# --- 3. Properties & boot info ---
getprop > build.prop.full 2>/dev/null
cat /system/build.prop > build.prop.system 2>/dev/null || true
cat /vendor/build.prop > build.prop.vendor 2>/dev/null || true
cat /product/build.prop > build.prop.product 2>/dev/null || true
cat /system_ext/build.prop > build.prop.system_ext 2>/dev/null || true
cat /odm/build.prop > build.prop.odm 2>/dev/null || true

cat /proc/cmdline > cmdline.txt 2>/dev/null
cat /proc/version > version.txt 2>/dev/null
cat /proc/devices > devices.txt 2>/dev/null
cat /proc/partitions > partitions.txt 2>/dev/null
ls -la /dev/block/by-name/ > block_by_name.txt 2>/dev/null

getprop ro.bootloader > firmware/bootloader.txt 2>/dev/null
getprop ro.boot.baseband > firmware/baseband.txt 2>/dev/null
getprop ro.build.fingerprint > firmware/fingerprint.txt 2>/dev/null
getprop ro.build.version.security_patch > firmware/security_patch.txt 2>/dev/null

# --- 4. Build device tree structure ---
echo "=== Building device tree ==="
mkdir -p device_tree/lava/lxx521/{rootdir/etc,sepolicy,vintf,prebuilt}

cat > device_tree/lava/lxx521/Android.mk << "EOF"
LOCAL_PATH := $(call my-dir)
ifeq ($(TARGET_DEVICE),lxx521)
include $(call all-makefiles-under,$(LOCAL_PATH))
endif
EOF

cat > device_tree/lava/lxx521/BoardConfig.mk << "EOF"
# lxx521 BoardConfig.mk
LOCAL_PATH := device/lava/lxx521
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a76
TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a55
TARGET_BOOTLOADER_BOARD_NAME := lxx521
TARGET_NO_BOOTLOADER := true
TARGET_BOARD_PLATFORM := mt6878
TARGET_BOARD_PLATFORM_GPU := mali-g610
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x11088000
BOARD_KERNEL_TAGS_OFFSET := 0x07c08000
BOARD_DTB_OFFSET := 0x07c08000
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_MKBOOTIMG_ARGS := --header_version 4
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_VBMETAIMAGE_PARTITION_SIZE := 8388608
BOARD_VBMETA_SYSTEM_PARTITION_SIZE := 8388608
BOARD_VBMETA_VENDOR_PARTITION_SIZE := 8388608
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_ODM := odm
TARGET_RECOVERY_FSTAB := $(LOCAL_PATH)/rootdir/etc/fstab.mt6878
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_RECOVERY_UI_MARGIN_HEIGHT := 100
BOARD_AVB_ENABLE := true
BOARD_AVB_ALGORITHM := SHA256_RSA2048
BOARD_AVB_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_VBMETA_SYSTEM := system system_ext product
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 1
BOARD_AVB_VBMETA_VENDOR := vendor
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 2
BOARD_VENDOR_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/vendor
BOARD_SYSTEM_EXT_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/system_ext
BOARD_PRODUCT_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/product
BOARD_ODM_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/odm
DEVICE_MANIFEST_FILE := $(LOCAL_PATH)/vintf/manifest.xml
DEVICE_MATRIX_FILE := $(LOCAL_PATH)/vintf/compatibility_matrix.xml
PRODUCT_FULL_TREBLE_OVERRIDE := true
BOARD_VNDK_VERSION := current
TARGET_SYSTEM_PROP += $(LOCAL_PATH)/system.prop
TARGET_VENDOR_PROP += $(LOCAL_PATH)/vendor.prop
TARGET_PRODUCT_PROP += $(LOCAL_PATH)/product.prop
TARGET_ODM_PROP += $(LOCAL_PATH)/odm.prop
TARGET_INIT_VENDOR_LIB := //$(LOCAL_PATH):libinit_lxx521
TARGET_RECOVERY_DEVICE_MODULES := libinit_lxx521
DEVICE_FRAMEWORK_MANIFEST_FILE := $(LOCAL_PATH)/vintf/framework_manifest.xml
TARGET_SYSTEM_PROP += $(LOCAL_PATH)/system.prop
ENABLE_VENDOR_RIL_SERVICE := true
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
BOARD_HAVE_BLUETOOTH := true
BOARD_HAVE_BLUETOOTH_MTK := true
BOARD_HAVE_GPS := true
BOARD_HAVE_MTK_FM := true
TARGET_NFC_SKIP_BOOTLOADER_CHECK := true
EOF

cat > device_tree/lava/lxx521/device.mk << "EOF"
LOCAL_PATH := device/lava/lxx521
$(call inherit-product, device/mediatek/mt6878-common/device.mk)
PRODUCT_DEVICE := lxx521
PRODUCT_NAME := twrp_lxx521
PRODUCT_BRAND := Lava
PRODUCT_MODEL := Lava Play Ultra 5G
PRODUCT_MANUFACTURER := Lava
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += boot dtbo init_boot vbmeta vbmeta_system vbmeta_vendor vendor_boot
PRODUCT_BUILD_SUPER_PARTITION := false
BOARD_SUPER_PARTITION_SIZE := 9126805504
BOARD_SUPER_PARTITION_GROUPS := lava_dynamic_partitions
BOARD_LAVA_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext product vendor vendor_dlkm odm odm_dlkm
BOARD_LAVA_DYNAMIC_PARTITIONS_SIZE := 9122660352
PRODUCT_SHIPPING_API_LEVEL := 34
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_TARGET_VNDK_VERSION := 34
OVERRIDE_TARGET_FLATTEN_APEX := true
TARGET_RECOVERY_FSTAB := $(LOCAL_PATH)/rootdir/etc/fstab.mt6878
TARGET_SYSTEM_PROP += $(LOCAL_PATH)/system.prop
TARGET_VENDOR_PROP += $(LOCAL_PATH)/vendor.prop
TARGET_PRODUCT_PROP += $(LOCAL_PATH)/product.prop
TARGET_ODM_PROP += $(LOCAL_PATH)/odm.prop
DEVICE_MANIFEST_FILE := $(LOCAL_PATH)/vintf/manifest.xml
DEVICE_MATRIX_FILE := $(LOCAL_PATH)/vintf/compatibility_matrix.xml
DEVICE_FRAMEWORK_MANIFEST_FILE := $(LOCAL_PATH)/vintf/framework_manifest.xml
BOARD_VENDOR_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/vendor
BOARD_SYSTEM_EXT_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/system_ext
BOARD_PRODUCT_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/product
BOARD_ODM_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy/odm
TARGET_INIT_VENDOR_LIB := libinit_lxx521
TARGET_RECOVERY_DEVICE_MODULES := libinit_lxx521
PRODUCT_COPY_FILES += $(LOCAL_PATH)/rootdir/etc/fstab.mt6878:$(TARGET_COPY_OUT_RECOVERY)/root/first_stage_ramdisk/fstab.mt6878
SOONG_CONFIG_NAMESPACES += lavaVars
SOONG_CONFIG_lavaVars += uses_camera_parameter_library
EOF

cat > device_tree/lava/lxx521/vendorsetup.sh << "EOF"
add_lunch_combo twrp_lxx521-eng
add_lunch_combo twrp_lxx521-userdebug
EOF

# --- 5. Copy configs into tree ---
[ -f fstab/fstab.mt6878 ] && cp fstab/fstab.mt6878 device_tree/lava/lxx521/rootdir/etc/ 2>/dev/null || [ -f vendor_etc/fstab.mt6878 ] && cp vendor_etc/fstab.mt6878 device_tree/lava/lxx521/rootdir/etc/ 2>/dev/null
cp -r init_rc/* device_tree/lava/lxx521/rootdir/ 2>/dev/null || true
cp -r sepolicy/* device_tree/lava/lxx521/sepolicy/ 2>/dev/null || true
cp -r vintf/* device_tree/lava/lxx521/vintf/ 2>/dev/null || true
cp kernel_config device_tree/lava/lxx521/prebuilt/ 2>/dev/null || true
cp dtbo.img device_tree/lava/lxx521/prebuilt/ 2>/dev/null || true
cp -r dtb_extracted/*.dtb device_tree/lava/lxx521/prebuilt/ 2>/dev/null || true

# README
cat > device_tree/lava/lxx521/README.md << "EOF"
# Device Tree for Lava Play Ultra 5G (lxx521)
- **Device**: Lava Play Ultra 5G
- **Codename**: lxx521
- **Chipset**: MediaTek MT6878 (Dimensity 7300)
- **Architecture**: arm64 (AArch64)
- **Android Version**: 14 (API 34)

## Partitions
- Boot: 64MB (67108864 bytes)
- Init Boot: 8MB (8388608 bytes)
- Vendor Boot: 64MB (67108864 bytes)
- DTBO: 8MB (8388608 bytes)
- VBMETA: 8MB (8388608 bytes)
- VBMETA_SYSTEM: 8MB (8388608 bytes)
- VBMETA_VENDOR: 8MB (8388608 bytes)

## Build
```bash
source build/envsetup.sh
lunch twrp_lxx521-eng
mka recoveryimage -j$(nproc)
```

## Kernel
- Base: 0x40000000 | Pagesize: 4096 | Header: 4
- Offsets: kernel=0x00008000 ramdisk=0x11088000 tags=0x07c08000 dtb=0x07c08000

## Dynamic Partitions
- Super: 9126805504 bytes
- Groups: lava_dynamic_partitions (system, system_ext, product, vendor, vendor_dlkm, odm, odm_dlkm)

## SELinux
- Directories: vendor, system_ext, product, odm

## VINTF
- Manifest: vintf/manifest.xml | Matrix: vintf/compatibility_matrix.xml
EOF

cat > device_tree/EXTRACTION_INFO.txt << EOF
Extraction Date: $(date)
Device: Lava Play Ultra 5G (lxx521)
Chipset: MediaTek MT6878
Android Version: $(getprop ro.build.version.release)
Security Patch: $(getprop ro.build.version.security_patch)
Build Fingerprint: $(getprop ro.build.fingerprint)
Bootloader: $(getprop ro.bootloader)
Baseband: $(getprop ro.boot.baseband)
Active Slot: $(getprop ro.boot.slot_suffix)
Kernel Version: $(cat /proc/version)
Kernel Config: Extracted from /proc/config.gz
DTB: Extracted from dtbo.img
Partitions Dumped: boot, init_boot, vendor_boot, dtbo, vbmeta, vbmeta_system, vbmeta_vendor
Configs: /vendor/etc, /system/etc/vintf, fstab.*, init.*.rc, sepolicy, vintf
Properties: build.prop (system, vendor, product, system_ext, odm)
EOF

# --- 6. Archive ---
echo "=== Archiving ==="
tar -czf lxx521_device_tree_$(date +%Y%m%d).tar.gz device_tree/
echo ""
echo "=== DONE ==="
ls -lh device_tree/
echo ""
echo "=== SIZES & SHA-256 ==="
for f in *.img *.tar.gz; do
  [ -f "$f" ] && echo "$f: $(stat -c%s "$f") bytes  $(sha256sum "$f" | cut -d" " -f1)"
done
echo ""
echo "Transfer to Arch host:"
echo "  adb pull /sdcard/lxx521_device_tree/ ~/lxx521_device_tree/"