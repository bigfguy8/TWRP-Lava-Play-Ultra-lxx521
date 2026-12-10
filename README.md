# TWRP for Lava Play Ultra 5G (LXX521)

**Unofficial TWRP recovery for the Lava Play Ultra 5G (LXX521), powered by MediaTek MT6878 (Dimensity 7300) and Android 15.**

[![Build Status](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/actions/workflows/main.yml/badge.svg)](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/actions/workflows/main.yml)

---

## Critical Warning

**This is an unofficial recovery. Proceed at your own risk.**

- Unlocking the bootloader will erase all user data on the device.
- Flashing an incorrect image can bootloop or hard-brick your device.
- Always keep a backup of your stock `vendor_boot.img` before flashing any custom recovery.
- **NEVER flash** the following partitions under any circumstances: `preloader`, `nvram`, `nvdata`, `modem`, `persist`. Flashing these can permanently damage the device.
- TEE mode selection is critical: flashing the wrong TEE configuration can result in data loss or bootloops.

---

## TEE Modes

The build supports three TEE configuration modes:

| Mode | Description | Use Case |
|------|-------------|----------|
| **Safe** | TEE services injected without `.disabled` init rc files. Decryption works via stock init.recovery. | Default for most users who want decryption + basic TEE services. |
| **TEE Active** | Custom `init.recovery.mt6878.rc.tee` replaces the standard init. TEE services are activated. | Advanced users requiring TEE-specific features; **can bootloop if incompatible**. |
| **No TEE** | No TEE files or binaries injected. Stock recovery behavior without TrustKernel TEE. | Users who do not need TEE and want the simplest, most stable build. |

---

## Releases

| Version | Base | TEE Mode | Status | Download |
|---------|------|----------|--------|----------|
| **v3.2.0+** | `twrp-14.1` | Inject TEE, modernized build | Stable | [Releases](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases) |
| **v3.0.1-beta** | `twrp-12.1` | Source audit; checksums verified | Beta | [Releases](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases) |
| **v3.0** | `twrp-12.1` | TEE Active (custom init.recovery) | Experimental | [v3.0-lxx521](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases/tag/v3.0-lxx521) |
| **v1.6.1-safe** | `twrp-12.1` | No-TEE fallback build | Guaranteed boot | [v1.6.1-safe-lxx521](https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases/tag/v1.6.1-safe-lxx521) |

### Build Configuration (GitHub Actions)

The build is driven by `.github/workflows/main.yml`:

- `enable_tee` — Inject TEE files (TrustKernel TEE binaries/libraries). Default: `true`.
- `tee_activation` — Replace `init.recovery` with TEE-active version. Requires `enable_tee=true`. Default: `false` (Safer).
- `twrp_branch` — TWRP manifest branch. Options: `twrp-12.1`, `twrp-14`, `twrp-14.1`. Default: `twrp-14.1`.
- `create_release` — Automatically create a GitHub release after a successful build.

---

## Installation & Flashing

1. **Backup your stock `vendor_boot.img`** and verify its SHA256 checksum.
2. Ensure battery is at least **70% charged**.
3. Boot into fastboot mode: `adb reboot fastboot`.
4. Flash the recovery:

```bash
# Method A: mtkclient (recommended)
python mtk.py w vendor_boot_a twrp_lxx521_<VERSION>.img
python mtk.py reset

# Method B: fastboot
fastboot flash vendor_boot_a twrp_lxx521_<VERSION>.img
fastboot reboot recovery

# Method C: SP Flash Tool
# 1. Open SPFlashToolV6.exe as admin
# 2. Choose -> MT6878_Android_scatter.xml
# 3. Set vendor_boot_a -> twrp_lxx521_<VERSION>.img
# 4. Tick ONLY vendor_boot_a -> Download
# 5. Phone OFF -> Vol+ + Vol- -> USB
```

---

## FBE Decryption (v3.2+)

When `enable_tee=true`, the build injects `prepdecrypt.sh` and
`init.recovery.trustkernel.rc` into the recovery ramdisk. On boot,
TWRP runs `prepdecrypt.sh` before `Decrypt_Data()` — mounting the
stock vendor partition and starting the TrustKernel TEE stack
(teed -> KeyMint 3.0 -> Gatekeeper) so file-based encryption can
access the keystore.

**Flash:**
```bash
# Active slot _a
fastboot flash vendor_boot_a twrp_lxx521_<VERSION>.img
fastboot reboot recovery

# Active slot _b
fastboot flash vendor_boot_b twrp_lxx521_<VERSION>.img
fastboot reboot recovery
```

**Verify from TWRP ADB shell:**
```bash
getprop | grep trustkernel    # vendor.trustkernel.ready=true
getprop | grep teed          # init.svc.teed=running
getprop | grep keymint       # init.svc.vendor.keymint-...=running
getprop | grep gatekeeper    # init.svc.vendor.gatekeeper=running
```

TWRP UI: Install -> Select Storage -> Internal Storage should show
real GB, not 0 MB.

---

## Testing

See [TESTING.md](TESTING.md) for the full test matrix.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

---

## Build & verification status

- Branch `decrypt-upgrade`, build `v3.2.2-decrypt`, inputs: `enable_tee=true`, `tee_activation=false`, `create_release=false` (no automatic GitHub Release).
- Device: LAVA LXX521 (MT6878), active slot `_a` (verify with `fastboot getvar current-slot` / `adb shell getprop ro.boot.slot_suffix`), target partition `vendor_boot_a` = 67,108,864 bytes (64 MiB), boot image Header v4 (`VNDRBOOT`).
- CI checks are **single non-polling inspections** (rate limit once, run once, jobs once) — never loop/sleep-poll GitHub Actions.
- **Physical device testing is still PENDING.** A green CI build only proves the image packs; boot/decrypt must be verified on hardware (see TESTING.md).

## Safe device-testing rules

- **Stock backups (0444 rule):** before any write, save stock `vendor_boot_<slot>` plus `vbmeta*` to `~/stock_backups_0444` (chmod 0444, read-only) and `/sdcard/Download/lxx521_stock_backups`; record SHA256 checksums; never overwrite or delete them.
- **RAM-only first:** `fastboot boot vendor_boot.img` (after `adb reboot bootloader`) — never `fastboot flash` as a first test, never `dd` to block devices.
- **Gating:** stop if battery/artifact/header/SHA256 checks fail, the bootloader is locked (`ro.boot.flash.locked=1` / boot rejected), or Internal Storage shows 0MB. Never run `fastboot flashing unlock` unless explicitly authorized (it wipes userdata).
- Only flash `vendor_boot_<active-slot>` after a successful RAM boot; never flash `preloader`, `nvram`, `nvdata`, `modem`, `persist`.