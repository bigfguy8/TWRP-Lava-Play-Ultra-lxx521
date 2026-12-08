# Changelog

All notable changes to this project will be documented in this file.

## v3.2.0-stable (2026-12-08)
**Stable release based on TWRP 14.1**
- Modernized GitHub Actions workflow (production-ready)
- Updated dependency installation for Ubuntu 22.04
- Improved disk space management in builds
- Enhanced TEE configuration handling
- Added independent verification step
- Added build artifact packaging with SHA256 checksums
- Improved README and documentation
- Fixed bootctrl HAL libbase linking
- Fixed kernel VINTF check overrides
- Guava restoration for TWRP 14.1 builds
- Optimized swap memory setup (removed excessive 16GB swap)
- Added configurable TEE modes (Safe, TEE Active, No TEE)
- Updated BoardConfig.mk defaults via device tree

## v3.0-lxx521 (2026-10-13)
**TEE-ACTIVE: Community test pending**
- TEE-active: `tee`, `keymint`, `gatekeeper` HALs running
- Custom `init.recovery.mt6878.rc.tee` initialized
- Added TEE mode selection (Safe/Active/No TEE)
- Updated CHANGELOG format

## v3.0.1-beta (2026-10-01)
**Source audit; checksums verified**
- Beta release based on TWRP 12.1
- Source code audit completed
- Checksums verified for all releases
- Basic TEE support included

## v1.6.1-safe (2026-09-15)
**No-TEE fallback build - Guaranteed boot**
- No TEE files injected for maximum stability
- FBE decryption compatible (safe mode)
- Guaranteed boot without TEE compatibility issues
- Basic recovery functionality

## v1.5.0 (2026-09-01)
**Initial unofficial TWRP port for Lava Play Ultra 5G**
- TWRP 12.1 base port
- MediaTek MT6878 (Dimensity 7300) support
- Android 15 compatibility foundation
- vendor_boot installation method
- Basic recovery features
