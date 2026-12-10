# TWRP Lava Play Ultra 5G (LXX521) — Build Status

**Branch:** `decrypt-upgrade` · **Device:** LAVA LXX521, MT6878, slot `_a`
**Target:** `vendor_boot_a` ≤ 67,108,864 bytes (64 MiB), Boot Header v4 (`VNDRBOOT`)
**TEE:** Safe mode — `enable_tee=true`, `tee_activation=false`

## Latest completed run

| Field | Value |
|-------|-------|
| Run ID | 48368184445 |
| URL | https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/actions/runs/48368184445 |
| Conclusion | **failure** (1h8m) |
| Failing step | `Decode LZ4` |
| Error | `Decompressed size 73,417,216 exceeds limit 67,108,864` (exit 1) |

That run predates the fixes in this commit: the built ramdisk decompresses to
73,417,216 bytes (~70.02 MiB), above the old 64 MiB `decode_lz4.py` default.

## Root causes found in full audit (fixed in this commit)

1. **`BUILD_PARALLELISM` was undefined** — the rebase/merge dropped the
   `build_parallelism` input and job env, so `mka vendorbootimage ${{ env.BUILD_PARALLELISM }}`
   expanded to nothing (unbounded default parallelism → OOM risk).
2. **`verify_cpio.py` still limited to 64 MiB** — both verify steps called it
   without a limit, so Internal/Independent Verify would have failed with the
   same size error after the decode fix.
3. **Build step lost `pipefail`/exit-code capture** (remote fix dropped in merge):
   a failing `mka` was masked by `tee`'s exit code.
4. **`task_profiles.json` creation dropped** in the same merge.
5. **No Go bootstrap limits on this branch** (`GOMEMLIMIT`/`GOMAXPROCS` absent) —
   the original Soong OOM failure mode (run #48262517628).
6. **Swap step fatal + wasteful**: 16 GB `dd` zero-fill, no fallocate/guards.
7. **Boolean env expressions broken**: `inputs.enable_tee || 'true'` turns an
   explicit `false` into `'true'`; the verify-job `if:` treated the string
   `'false'` as truthy and would skip verification on manual dispatch.
8. **Unguarded steps**: `cp` of kernel modules glob, `prepdecrypt.sh` install,
   `pip install`, `docker prune`; artifact path hard-coded to `/tmp`;
   no pre-decode size/magic log; no packed-size guard before QA.

## Fixes applied

- `build_parallelism` input restored (choice `-j1/-j2/-j4/-j8`, default `-j1`)
  + `BUILD_PARALLELISM` job env; build echo is now dynamic.
- Top-level + build-step env aligned: `CCACHE_MAXSIZE=6G`,
  `_JAVA_OPTIONS=-Xmx4g -XX:+UseSerialGC` (incl. `JACK_SERVER_VM_ARGUMENTS`),
  `GOMEMLIMIT=6GiB`, `GOMAXPROCS=2`, `GOGC=50`.
- `mka vendorbootimage ${{ env.BUILD_PARALLELISM }}` kept (correct target for
  `vendor_boot_a`); `set -o pipefail` + `PIPESTATUS` capture restored,
  failure handler logs log-tail/memory/disk/partial images and exits with the
  real build code; `task_profiles.json` creation restored; `ccache -z/-s`
  diagnostics added.
- Swap: non-fatal 8 GB `fallocate` (dd fallback), `free -h`/`df -h` logged.
- `ENABLE_TEE`/`TEE_ACTIVATION` env use string-safe comparisons; verify-job
  condition is now `github.event.inputs.skip_verify != 'true'`.
- `decode_lz4.py` / `verify_cpio.py`: limit argument accepts MiB (`90`) **or**
  explicit bytes (`94371840`, any value > 1 MiB); cumulative size is checked
  before appending each block. Workflow passes `90` to decode **and** to both
  verify calls. Final packed `vendor_boot.img` QA still enforces
  ≤ 67,108,864 bytes (64 MiB), now also guarded right after packing and at
  Extract Ramdisk.
- Pre-decode log of `ramdisk01.lz4` byte size + LZ4 magic (`02214c18`).
- Artifact dir uses `${RUNNER_TEMP:-${TMPDIR:-/tmp}}/artifact`; upload path is
  `${{ runner.temp }}/artifact`. Failure-log capture checks `/tmp`,
  `$RUNNER_TEMP`, and `$TMPDIR`.
- Guards added for kernel-module copy, prepdecrypt install, pip installs,
  and `docker system prune`.
- `.gitignore`: local run artifacts (`failure_logs/`, `run_logs/`,
  `_tmp_run_*/`, `artifact/`, `release-files/`).

## Validation (this pass)

| Check | Result |
|-------|--------|
| `py_compile` (decode/verify/encode) | OK |
| `yaml.safe_load` + input/env assertions | OK |
| `bash -n` on all 21 extracted `run:` blocks | 21/21 OK |
| `shellcheck --shell=bash -S error` | clean |
| Functional test (stub `lz4`, real 73,417,216-byte payload) | 5/5 PASS: decode accepts at `90` MiB and at `94371840` bytes, rejects at 10,000,000 bytes; `verify_cpio` accepts at `90`, rejects at default 64 MiB |
| Stock `sha256sum -c` (`stock-files/`) | OK |

Note: the local functional test uses a stub `lz4.block` (identity stored
blocks) because no lz4 wheel is available in Termux; it proves the
limit/parsing logic. Real LZ4 decoding on the runner is unchanged.

## Next run

Dispatch `Build TWRP (Verify-First)` on `decrypt-upgrade` with:
`version=v3.2.3-decrypt`, `twrp_branch=twrp-14.1`, `enable_tee=true`,
`tee_activation=false`, `build_parallelism=-j1`, `create_release=false`,
`skip_verify=false`.

Expected artifacts on success: `vendor_boot.img` (VNDRBOOT, ≤ 64 MiB),
`ramdisk01.lz4`, `SHA256SUMS`, `dtb.img`. Verify with
`sha256sum -c SHA256SUMS` beside the image before any use.

## Physical device testing: PENDING

FBE decryption, touch, storage, ADB, and boot/reboot on a real Lava Play
Ultra 5G (LXX521) still require hardware verification. Do not flash until
artifacts are verified locally.

## Safety

No `fastboot flash`, no `dd` to block devices, no bootloader unlock, no
stock-backup modification, no automatic GitHub Release.
