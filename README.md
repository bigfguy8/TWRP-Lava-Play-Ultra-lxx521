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
| **Safe** | TEE files injected; `prepdecrypt.sh` runs before `Decrypt_Data()` and starts the disabled TrustKernel services (tmpfs `t6` datapath). Stock duplicate TEE rc files are skipped so they cannot win. | Default. Decryption target; physical test pending (see Build status). |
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
# Gated fastboot flash — active slot _a shown; use the active slot.
# Verify first: size <= 67108864 bytes, magic VNDRBOOT header v4,
# and sha256sum -c SHA256SUMS exits 0.
fastboot flash vendor_boot_a twrp_lxx521_<VERSION>.img
fastboot reboot recovery

# Rollback to stock (verified read-only backup):
fastboot flash vendor_boot_a <stock-vendor_boot_a.img>
```

Never flash `vbmeta*`, `preloader`, `nvram`, `nvdata`, `modem`, or
`persist`. Never use `mtk.py w` or `dd` to block devices.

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

- Branch `decrypt-upgrade`, build `v3.2.11-decrypt` (tag) / run #126 (`48810038878`, `6718cb0`), inputs: `enable_tee=true`, `tee_activation=false`, `create_release=false` (no automatic GitHub Release). Run #125 (`v3.2.10-decrypt`) verified clean but shipped a malformed vibrator rc line; superseded by #126. See `BUILD_STATUS.md`.
- Device: LAVA LXX521 (MT6878), active slot `_a` (verify with `fastboot getvar current-slot` / `adb shell getprop ro.boot.slot_suffix`), target partition `vendor_boot_a` = 67,108,864 bytes (64 MiB), boot image Header v4 (`VNDRBOOT`).
- CI checks are **single non-polling inspections** (rate limit once, run once, jobs once) — never loop/sleep-poll GitHub Actions.
- **Physical device testing is still PENDING.** A green CI build only proves the image packs; boot/decrypt must be verified on hardware (see TESTING.md).

## Safe device-testing rules

- **Stock backups (0444 rule):** before any write, save stock `vendor_boot_<slot>` plus `vbmeta*` read-only (0444) with SHA256SUMS verified (`sha256sum -c` exit 0) — e.g. `D:\lxx521_output\lxx521_stock_preflash_backup\` on the Windows host, plus `~/stock_backups_0444` / `/sdcard/Download/lxx521_stock_backups` where present; never overwrite or delete them.
- **RAM boot unavailable:** `fastboot boot` is rejected by this LK bootloader (`Booting FAILED (remote: 'unknown command')`, tested) — do not rely on it. Use the gated direct flash above; never `dd` to block devices, never `mtk.py w`.
- **Gating:** stop if battery/artifact/header/SHA256 checks fail, the bootloader is locked (`fastboot getvar unlocked` is not `unlocked: yes`), the active slot is unexpected, or Internal Storage shows 0MB after flashing. Never run `fastboot flashing unlock` unless explicitly authorized (it wipes userdata).
- Only flash `vendor_boot_<active-slot>` after backup + artifact gates pass; never flash `vbmeta*`, `preloader`, `nvram`, `nvdata`, `modem`, `persist`.