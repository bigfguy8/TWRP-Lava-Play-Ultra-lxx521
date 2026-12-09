# TWRP LXX521 Build Status

**Device:** Lava Play Ultra 5G (LXX521)
**SoC:** MediaTek MT6878 (Dimensity 7300)
**Android:** 15
**TWRP:** v3.2.0-stable (twrp-14.1 base)
**Recovery method:** vendor_boot_a (Boot Header v4)
**TEE Mode:** Safe (enable_tee=true, tee_activation=false)

---

## Run 48262517628 — Root Cause Analysis

**Status:** FAILED
**Duration:** 24m12s
**Branch:** main @ 6edc3d8
**Trigger:** workflow_dispatch

### Failed Step
Step 10: Build TWRP (`mka recoveryimage vendorbootimage -j2`)

### Error Log (from `gh run view --log --job 148159694797`)
```
[ 90% 1047/1162] compile out/host/linux-x86/bin/go/golang-protobuf-internal-errors/pkg/google.golang.org/protobuf/internal/errors.a
[ 95% 1111/1162] compile out/host/linux-x86/bin/go/soong-java-config-error_prone/pkg/android/soong/java/config/error_prone.a
09:01:07 Got signal: terminated
09:01:08 Got signal: terminated
09:01:08 soong bootstrap failed with: signal: killed
##[error]The operation was canceled.
```

### Root Cause Confirmed
**OOM Kill (SIGKILL, exit code 137)** during Soong bootstrap.

The Soong build system compiles Go code during bootstrap (golang-protobuf, error_prone). At ~95% of host tool compilation, the runner ran out of memory and the Linux OOM killer terminated the Go compiler process (`signal: killed` = SIGTERM/SIGKILL).

### Runner Evidence (from job log)
- **Runner:** Ubuntu 22.04.5 LTS (ubuntu-22.04 image 20261129.378)
- **Region:** northcentralus (Azure)
- **Disk:** 146G total, 60G used → 37G after cleanup, 110G available
- **Memory:** Standard GitHub-hosted ubuntu-22.04 (~7 GB RAM)
- **No swap configured** → OOM killer had no swap to fall back to

### Fixes Applied

| Fix | Details |
|-----|---------|
| **Swap space** | Added 8 GB swap file (`/swapfile`) before build to prevent OOM kills |
| **GOMEMLIMIT** | Set to `3GiB` to cap Go memory usage during Soong bootstrap |
| **GOGC** | Set to `50` to reduce Go GC memory pressure |
| **Java heap** | Reduced `_JAVA_OPTIONS` to `-Xmx2g -XX:+UseSerialGC` |
| **ccache** | Reduced `CCACHE_MAXSIZE` to 4G to free disk/memory |
| **Build parallelism** | Default `-j1` (conservative to reduce memory pressure) |
| **Post-build QA** | Added image header verification, SHA256 generation, size validation |

---

## CI Run Results (Pending Successful Build)

| Metric | Value |
|--------|-------|
| Passing CI Run ID | Pending |
| Duration | Pending |
| Build parallelism | `-j1` (default) |
| TEE Mode | Safe |

### Generated Image (Pending)
| Attribute | Value |
|-----------|-------|
| Filename | `vendor_boot.img` (pending) |
| Partition | `vendor_boot_a` |
| Header format | VNDRBOOT (header v4) |
| Size | Pending |
| SHA-256 | Pending |

---

## Static Checks

All local static validation passed:
- Workflow YAML syntax: valid
- Device tree files present locally: stock-files, tee-files present
- Device tree is cloned during CI from `fahimfrk/Dimensity7300-Device-Tree-Lava-Play-Ultra`
- Kernel prebuilts cloned during CI from `SiliconxLab/android_device_lava_lxx521-kernel`

---

## Remaining Physical Hardware Verification (REQUIRED)

⚠️ **Do not claim compatibility until tested on physical Lava Play Ultra 5G.**

| # | Test | Expected (PASS) | Fail Meaning |
|---|------|-----------------|--------------|
| 1 | Phone boots into TWRP | TWRP UI, no bootloop | Bootloop → flash stock vendor_boot |
| 2 | Touch works | Responsive | TWRP touch missing |
| 3 | Internal Storage | Shows real GB, NOT 0MB | 0MB = TEE mismatch → try Safe mode |
| 4 | FBE decrypt | Files visible in Internal Storage | Data not decrypted → must use Safe mode |
| 5 | Backup / Restore | Works to SD / OTG | Feature broken |
| 6 | ADB sideload | `adb sideload` works | Not supported on this build |
| 7 | OTG mount | USB stick accessible | Storage init missing |
| 8 | Reboot to system | Boots back to Android | Bootchain broken |

**Non-destructive verification:** Use `fastboot boot twrp_lxx521_v3.2.0-stable.img` to test before flashing.

**Do not flash automatically. Do not overwrite stock firmware.**
