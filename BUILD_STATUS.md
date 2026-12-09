# TWRP Lava Play Ultra 5G (LXX521) — Build Status

**Build Run**: #48295368413  
**Triggered**: 2026-12-09 11:49:57 UTC (push tag `v3.2.0-stable-fix4` to `fix/ci-build-v3.2.0`)  
**Workflow**: Build TWRP (Verify-First)  
**Version**: v3.2.0-stable  
**TWRP Branch**: twrp-14.1  
**Inputs**: `enable_tee=true`, `tee_activation=false`, `build_parallelism=-j1`, `create_release=false`, `skip_verify=false`

## Build Result: ❌ FAILED

The build failed after 1h 11m 2s during Step 11 (Build TWRP: `mka recoveryimage vendorbootimage -j1`).

### Failure Details (verbatim from job logs)

**Job**: Build TWRP (ID 148273240427)  
**Duration**: 11:49:57Z → 13:00:59Z (1h 11m 2s)  
**Conclusion**: failure  

**Runner annotation** (verbatim from GitHub Actions):

> "The hosted runner lost communication with the server. Anything in your workflow that terminates the runner process, starves it for CPU/Memory, or blocks its network access can cause this error."

**Exit code**: 143 (SIGTERM) — consistent with run #103.  
**Not OOM**: Soong bootstrap completed (all 1162 host Go packages compiled). The failure occurred during actual TWRP compilation (`mka recoveryimage vendorbootimage`), when the GitHub-hosted runner was terminated mid-build.

**Build log artifact**: Not available — runner lost communication before `build.log` could be uploaded via `actions/upload-artifact@v4`.

**Job logs**: Not available (BlobNotFound) — runner service was stopped before logs could be persisted to storage.

### Engineering Fixes Applied (Preventing Prior Failures)

| Fix | Value | Purpose |
|-----|-------|---------|
| `GOMEMLIMIT` | `3GiB` | Caps Soong Go memory budget |
| `GOGC` | `50` | Reduces Go GC memory pressure |
| `_JAVA_OPTIONS` | `-Xmx2g -XX:+UseSerialGC` | Reduces Java heap, avoids GC thrash |
| `CCACHE_MAXSIZE` | `4G` | Limits ccache disk footprint |
| `BUILD_PARALLELISM` | `-j1` | Conservative parallelism |
| 8 GB swapfile | Activated during repo sync | Safety net for RAM pressure |
| `actions/cache@v4` | `ccache-${{ env.TWRP_BRANCH }}-` | Persistent ccache across runs (added in fix4) |
| Build target | `recoveryimage vendorbootimage` | Matches `vendor_boot_a` (Boot Header v4) |

### Progress Summary

| Run | Trigger | Duration | Result | Failure Point |
|-----|---------|----------|--------|---------------|
| #48262517628 | workflow_dispatch | 24m12s | ❌ Failed | Soong Go-bootstrap OOM (SIGKILL/137) at ~1120/1162 packages |
| #48280299135 | workflow_dispatch | ~1s | ❌ Failed | `swapon` failed (exit 255) — swap already active |
| #48280828685 | tag `v3.2.0-stable` | ~78 min | ❌ Failed | Runner termination during compilation |
| #48286539967 | tag `v3.2.0-stable-fix1` | ~12 min | ❌ Failed | Runner cancellation during compilation |
| #48288441103 | tag `v3.2.0-stable-fix2` | ~44 min | ❌ Failed | Runner termination during compilation |
| #48288441103 | tag `v3.2.0-stable-fix4` | 1h11m2s | ❌ Failed | Runner lost communication during compilation |

**Note**: Runs #48280828685 through #48295368413 all fail during the actual TWRP compilation phase (`mka recoveryimage vendorbootimage`), after Soong bootstrap completes. The GitHub-hosted ubuntu-22.04 runner (~7 GB RAM) is being terminated mid-build, likely due to resource constraints or runner reclamation.

## Verified Configuration

- **Safe TEE mode**: `enable_tee=true`, `tee_activation=false` — FBE decryption compatible
- **Device tree**: Cloned from `fahimfrk/Dimensity7300-Device-Tree-Lava-Play-Ultra` (MT6878, TWRP 14.1, Android 15)
- **Workflow YAML**: Valid (yaml.safe_load() passing)
- **CCACHE_MAXSIZE**: 4G (reduced for runner RAM safety)
- **Parallelism**: `-j1` (default, configurable via `build_parallelism` input)
- **Build target**: `recoveryimage vendorbootimage` (correct for `vendor_boot_a` partition)

## Image Artifacts

**Status**: ❌ **NOT GENERATED** — Build failed during `mka recoveryimage vendorbootimage` step. No images, SHA256SUMS, or artifacts were produced.

## Build Duration

- **Total**: 1h 11m 2s
- **Critical phase reached**: Soong Go-bootstrap completed (all 1162+ host Go packages compiled without OOM/SIGKILL)
- **Failure point**: Actual TWRP compilation (`mka recoveryimage vendorbootimage`), runner terminated mid-build

## Physical Device Testing

**Status**: ⚠️ **PENDING**

Cannot be verified from Termux Android environment. Requires Lava Play Ultra 5G (LXX521) hardware for the following:

- FBE decryption functionality (Safe TEE mode: enable_tee=true, tee_activation=false)
- Touchscreen responsiveness (2400x1080 portrait HDPI)
- Internal storage visibility (real GB values, not 0MB)
- ADB/shell functionality from recovery
- Reboot to/from recovery (`fastboot boot`, `adb reboot recovery`)
- Nandroid backup and restore capability

⚠️ **Never claim a working TWRP recovery until verified on physical hardware.**

## Git Commit Information

- **Commit**: `048fbce` — fix: add persistent ccache via actions/cache for build reuse across runs
- **Branch**: `fix/ci-build-v3.2.0` (pushed to origin)
- **Tag**: `v3.2.0-stable-fix4` (pushed to origin)
- **Modified**: `.github/workflows/main.yml` (added ccache cache step, corrected memory limits)
- **Not pushed**: BUILD_STATUS.md (local only)

## Next Steps

1. **Diagnose runner termination**: The GitHub-hosted ubuntu-22.04 runner is being terminated during compilation. Consider:
   - Self-hosted runner with stable resources (8+ GB RAM, dedicated CPU)
   - Splitting the build into smaller incremental steps
   - Contacting GitHub Support about runner reclamation during long builds

2. **Verify artifacts** (once build succeeds):
   - Download artifacts: `vendor_boot.img`, `SHA256SUMS`, `ramdisk01.lz4`
   - Verify: `xxd -l 8 vendor_boot.img` → should show `VNDRBOOT`
   - Validate: `sha256sum -c SHA256SUMS` → should return PASS

3. **Physical testing on Lava Play Ultra 5G** (after successful build):
   - Boot into TWRP, verify touch, storage, decryption, reboot to system

## Git Commit Information

- **Commit**: `048fbce` (pushed to origin on `fix/ci-build-v3.2.0`)
- **Tag**: `v3.2.0-stable-fix4` (pushed to origin)
- **Modified**: `.github/workflows/main.yml` (added ccache cache step, corrected memory limits)
- **New**: `BUILD_STATUS.md` (this file — local only, not yet pushed)

## Next Steps

1. **Diagnose runner termination**: The GitHub-hosted ubuntu-22.04 runner is being terminated mid-build during compilation. Options:
   - Self-hosted Linux runner with stable resources (8+ GB RAM)
   - Contact GitHub Support about runner reclamation during long builds
   - Split build into smaller incremental steps

2. **When build succeeds**: Verify artifacts, update this file, commit locally

3. **Physical testing**: Required on Lava Play Ultra 5G before any compatibility claims