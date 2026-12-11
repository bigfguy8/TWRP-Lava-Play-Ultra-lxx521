# TWRP Lava Play Ultra 5G (LXX521) — Build Status (`main`)

**Device:** LAVA LXX521, MT6878, slot `_a` · **Target:** `vendor_boot_a` ≤ 67,108,864 bytes (64 MiB), Header v4 (`VNDRBOOT`)
**TEE:** Safe mode — `enable_tee=true`, `tee_activation=false`

## Run #112 — 48479963974 (failure, 18m52s, 2026-12-10T05:29:47Z, branch `main`, head `6edc3d8`)

- https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/actions/runs/48479963974
- Soong bootstrap compile finished (`[99% 1161/1162] cp .../soong_build`, 05:45:13),
  then `soong_build` generation ran ~3m23s and received SIGTERM twice
  (05:48:36) → `soong bootstrap failed with: signal: killed` →
  `The operation was canceled`; API conclusion: **failure**. No artifacts
  were produced; `main` had no failure-log capture and no dmesg OOM check.
- This run used the old `origin/main` workflow: `CCACHE_MAXSIZE: 10G`,
  `_JAVA_OPTIONS: -Xmx3g`, **no `GOMEMLIMIT`/`GOMAXPROCS`, no swap at all**,
  `mka recoveryimage vendorbootimage -j2`, `decode_lz4.py` without the 90 MiB
  limit. Local commit `0660c0c` (parallelism input, `CCACHE_MAXSIZE=6G`, docs)
  had never been pushed, so the UI dispatch used the pre-fix workflow.

## Run #113 — 48486003325 (failure at Sync, transient network)

Triggered by tag `v3.2.0-stable-fix7` on the fixed workflow (env verified in
log: `CCACHE_MAXSIZE=6G`, `GOMEMLIMIT=6GiB`, `BUILD_PARALLELISM=-j1`,
`tee_activation=false`). Failed in **Sync TWRP Manifest**:
`RPC failed; HTTP 503` fetching `platform/frameworks/av`
(`android-14.0.0_r67`) from googlesource — transient server error, not a
code/config bug. New Capture/Upload failure-log steps ran correctly.
Fix: `repo sync` now retries up to 3 attempts with 60s backoff (sync is
incremental, retries only fetch missing repos) — commit `3438131` on `main`,
cherry-picked to `decrypt-upgrade` as `59a55cc`.

## Fixes applied to `main` in this commit

Same class of fixes as `decrypt-upgrade` commit `9227eff`, adapted to `main`:

- Top env de-duplicated and aligned: `CCACHE_MAXSIZE=6G` (single entry),
  `_JAVA_OPTIONS=-Xmx4g -XX:+UseSerialGC`, `JACK_SERVER_VM_ARGUMENTS` `-Xmx4g`,
  added `GOMEMLIMIT=6GiB`, `GOMAXPROCS=2`, `GOGC=50`.
- String-safe `ENABLE_TEE`/`TEE_ACTIVATION` env; verify-job condition is now
  `skip_verify != 'true'` (previously skipped verification on dispatch).
- **Swap added to Setup Disk Space** (did not exist on `main`): non-fatal
  8 GB `fallocate` file (dd fallback) with `free -h`/`df -h` logging.
- Build step: Go/Java env, `task_profiles.json` creation, memory diagnostics,
  `ccache -z/-s`, **`mka vendorbootimage ${{ env.BUILD_PARALLELISM }}` only**
  (no `recoveryimage`), `set -o pipefail` + `PIPESTATUS` capture via
  `stdbuf ... tee /tmp/build.log`, failure handler with log tail, **dmesg OOM
  check**, memory/disk, partial images.
- Added **Capture Failure Logs + Upload Build Log Artifact** steps downstream
  (build.log from `/tmp`/`$RUNNER_TEMP`/`$TMPDIR`, dmesg tail) — previously
  absent on `main`, which is why run #112 left no diagnostic artifacts.
- Extract Ramdisk: built-image size/header guard (≤ 67,108,864 bytes).
- Decode LZ4: pre-decode byte-size + magic log; passes `90` (94,371,840 bytes).
- Build `vendor_boot.img`: packed-size (non-zero, ≤ 67,108,864) and `VNDRBOOT`
  header guard immediately after packing.
- `verify_cpio.py` called with `90` in Internal Verify and Independent Verify.
- Prepare Artifact uses `${RUNNER_TEMP:-${TMPDIR:-/tmp}}/artifact`; upload
  path `${{ runner.temp }}/artifact`.
- Release job no longer auto-creates a release on tag push: condition is now
  `create_release == 'true' && skip_verify != 'true'` (default `false`).
- Guards: kernel-module `cp`, pip installs (+ `import lz4` check), verify-job `sudo`.
- Repo sync retries (3 attempts, 60s backoff) for transient googlesource 503s.
- `.github/scripts/decode_lz4.py` and `verify_cpio.py` replaced with the
  `decrypt-upgrade` versions (MiB-or-bytes limit parsing, pre-append size
  check; byte-identical to the tested `9227eff` scripts).
- `.gitignore` on `main` was a single 744-byte base64 blob (all patterns
  ineffective); replaced with the decoded `decrypt-upgrade` version.

This push also publishes the previously local-only commit `0660c0c`
(build-parallelism input, `CCACHE_MAXSIZE=6G`, QA docs).

## Validation (this pass, on `main`)

| Check | Result |
|-------|--------|
| `py_compile` (decode/verify/encode) | OK |
| `yaml.safe_load` + assertions (inputs `enable_tee`/`tee_activation`/`create_release` defaults, `build_parallelism`, env, pipefail/task_profiles/dmesg in build step) | OK |
| `bash -n` extracted `run:` blocks | 20/20 OK |
| `shellcheck --shell=bash -S error` | clean |
| Scripts vs tested `decrypt-upgrade` versions | byte-identical (`git diff` empty); 73,417,216-byte functional tests passed there |
| Stock `sha256sum -c` | OK |
| Leftover `10G` / `-Xmx3g` / `3GiB` / `recoveryimage` | none |

## SUCCESS run 48598046406 (`decrypt-upgrade`)

First end-to-end successful build (2026-12-10): Build exit code 0,
Internal Verify PASSED, Independent Verify PASSED, artifact uploaded
(87,686,418-byte zip, artifact ID 16433544335), zero `##[error]` lines.
Inputs: `version=v3.2.8-decrypt`, `twrp-14.1`, `enable_tee=true`,
`tee_activation=false`, `build_parallelism=-j2`, `GOMEMLIMIT=4GiB`.

Local re-verification (artifact downloaded to
`~/tmp/run_48598046406_artifacts/twrp-v3.2.8-decrypt-twrp-14.1-48598046406/`,
exact filename preserved, not renamed):

- `vendor_boot.img`: **64,569,344 bytes** (≤ 67,108,864), magic `VNDRBOOT`,
  header_version 4, page_size 4096, ramdisk_size 64,248,524
  (= stock ramdisk00 29,095,374 + repacked ramdisk01 35,153,150),
  cmdline `bootopt=64S3,32N2,64N2 androidboot.selinux=permissive`
- SHA-256: `523b8cd60baecccb00b1484969bef8014b420ddacc87b1bf4bfaf1c45b75c156`
  — local `sha256sum -c SHA256SUMS`: **OK** (exit 0)
- `ramdisk01.lz4`: 35,153,150 bytes, LZ4 legacy magic `02214c18`
  (CI decoded original ramdisk: 73,417,216 bytes / 3454 files;
  repacked with TEE injection: 77,481,472 bytes)
- `dtb.img`: 310,953 bytes (stock, unchanged)

Physical device testing (FBE decryption, touch, storage, ADB,
boot/reboot) remains **PENDING** — artifact integrity is verified,
device behavior is not. No `fastboot boot`/`flash` attempted.

## Next run

Dispatch `Build TWRP (Verify-First)` on **`main`** with:
`version=v3.2.0-stable`, `twrp_branch=twrp-14.1`, `enable_tee=true`,
`tee_activation=false`, `build_parallelism=-j1`, `create_release=false`,
`skip_verify=false`.

On success verify: `vendor_boot.img` beside `SHA256SUMS`, non-zero,
≤ 67,108,864 bytes, `VNDRBOOT` header, `sha256sum -c SHA256SUMS` PASS.
The same fixes are already live on `decrypt-upgrade` (`9227eff`).

## Physical device testing: PENDING

FBE decryption, touch, storage, ADB, boot/reboot on a real Lava Play Ultra
5G (LXX521) still require hardware verification. Do not flash until
artifacts are verified locally.

## Safety

No `fastboot flash`, no `dd` to block devices, no bootloader unlock, no
stock-backup modification, no automatic GitHub Release.
