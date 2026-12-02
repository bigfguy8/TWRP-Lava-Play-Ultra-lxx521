# Changelog

## v3.2.0-decrypt (2026-12-02)
**Status: FBE Decryption + TEE-ACTIVE**

- prepdecrypt.sh: mounts stock vendor via /dev/block/mapper/vendor<slot>,
  starts TrustKernel TEE (teed -> KeyMint 3.0 -> Gatekeeper) BEFORE
  TWRP Decrypt_Data(). T6 paths on /tmp (tmpfs) - never touches
  encrypted /data.
- init.recovery.trustkernel.rc: disabled TEE services for recovery init,
  started by prepdecrypt.sh not by init.
- patches/bootable_recovery/0001-prepdecrypt-before-decrypt.patch:
  TWRP partitionmanager.cpp patch to call prepdecrypt.sh before
  Decrypt_Data().
- .gitignore: restored from base64 to plaintext.
- Removed libkeymint_tool.so (debug tool, not needed in recovery).
- Safe TEE defaults unchanged: enable_tee=true, 	ee_activation=false.

## v3.1-release
**Status: TEE-ACTIVE, Community Test**

- v3.1: TEE guard, stock file SHA check, LZ4 64MB limit, docs update

## v3.0-lxx521 (2026-10-13)
**Status: TEE-ACTIVE, Community Test Pending**

- TEE-active: 	ee, keymint, gatekeeper HALs running