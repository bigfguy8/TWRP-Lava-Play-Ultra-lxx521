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
