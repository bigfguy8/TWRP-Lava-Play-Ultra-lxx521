# Changelog

## v3.2.1-decrypt (2026-12-03)
**Status: FBE Decryption + TEE-ACTIVE + CI Fix**

- Fixed CI: create `task_profiles.json` before `mka` (twrp-14.1 minimal build expects it)
- `prepdecrypt.sh`: TEE bring-up before `Decrypt_Data()`
- `init.recovery.trustkernel.rc`: disabled TEE services for recovery init
- `patches/bootable_recovery/0001-prepdecrypt-before-decrypt.patch`: TWRP partitionmanager.cpp patch
- `.gitignore`: restored from base64 to plaintext
- Removed `libkeymint_tool.so` (debug tool)
- Safe TEE defaults unchanged: `enable_tee=true`, `tee_activation=false`

## v3.1-release
**Status: TEE-ACTIVE, Community Test**

- TEE guard, stock file SHA check, LZ4 64MB limit, docs update

## v3.0-lxx521 (2026-10-13)
**Status: TEE-ACTIVE, Community Test Pending**

- TEE-active: teed, keymint, gatekeeper HALs running
