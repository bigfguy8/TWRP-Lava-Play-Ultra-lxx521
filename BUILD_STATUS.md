# BUILD_STATUS

- Device: LAVA LXX521 (MT6878), serial `SPLUKI25IB005691`, active slot `_a`, `vendor_boot_a` limit 67108864 bytes, `VNDRBOOT` header v4
- Latest run: #126 (48810038878, tag `v3.2.11-decrypt`, `6718cb0`) — **in_progress** at last check 2026-12-11; no artifact gate/download/flash yet
- Latest verified artifact: run #125 `vendor_boot.img`, 64569344 bytes, SHA256 `b623e246c944bfa7e5af8d6e96df327d3b6f31855285ec983f76e32152bfc61c`, `sha256sum -c` exit 0 — **superseded** (malformed vibrator rc line, see below); kept at `%TEMP%\run_48790959494_artifacts\`
- Backup gate: PASS — `D:\lxx521_output\lxx521_stock_preflash_backup\` all hashes OK, sizes/magics correct (`VNDRBOOT`/`AVB0`), read-only intact
- Physical testing on LAVA LXX521: PENDING (no device attached at last check; #125 not flashed, #126 not complete)
- Safety: gated `vendor_boot_a` fastboot flash only; never `vbmeta*`, never `mtk.py w`, never `dd`, never `fastboot flashing unlock`; no automatic GitHub Release (`create_release=false`, `tee_activation=false`)

## Update 2026-12-11 (runs #123-#126)

- Run #123 (48598046406, `e12fdfe`, v3.2.8-decrypt): SUCCESS; artifact SHA256 `523b8cd6...75c156` flashed once to `vendor_boot_a` and booted (touch OK); Internal Storage 0MB, decrypt failed, vibration absent — the baseline defects #124+ target.
- Run #124 (48777437924, `17f62cc`, v3.2.9-decrypt): FAILURE in Inject TEE/decrypt step after 1h19m22s. Appends targeted host-root `/init.recovery.mt6878.rc` instead of `$RAMDISK/init.recovery.mt6878.rc` (grep: No such file; redirect: Permission denied; set -e exit 1).
- Fix `7ebdc39`: append target corrected to `"$RAMDISK/init.recovery.mt6878.rc"` + `touch` first. Bash-proved existing-file and missing-file cases.
- Run #125 (48790959494, tag v3.2.10-decrypt, `7ebdc39`): SUCCESS. Artifact `twrp-v3.2.10-decrypt-twrp-14.1-48790959494` downloaded once to `%TEMP%\run_48790959494_artifacts`; zip SHA256 matches API digest `b5e9b64f...81d02ca8a5ed4f0714f60f28189d`.
  - vendor_boot.img: 64569344 bytes (limit 67108864), magic `VNDRBOOT` header v4, SHA256 `b623e246c944bfa7e5af8d6e96df327d3b6f31855285ec983f76e32152bfc61c`; `sha256sum -c SHA256SUMS` exit 0.
  - DEFECT FOUND in shipped `init.recovery.mt6878.rc` line 16: literal `\n` text (printf double-escape in YAML literal block) — vibrator `insmod` line malformed, vibration fix ineffective in #125. Decrypt import line 15 is clean.
  - Firmware rollback backup re-verified: all 4 images OK (`sha256sum -c` exit 0). No device attached (adb/fastboot empty) — NOT flashed.
- Fix `6718cb0`: vibrator rc block now emitted with plain `echo` appends (real newlines, idempotent; bash-proved, zero literal `\n`).
- Run #126 (48810038878, tag v3.2.11-decrypt, `6718cb0`): in_progress at last check (2026-12-11T15:08Z). Defaults: tee_activation=false, create_release=false. Do not flash until completed+success, then re-run artifact gates.
- Repo audit 2026-12-11: no untracked/temp files in tree; `test_scripts.sh` kept (active round-trip test for `.github/scripts/`, `bash -n` clean). Docs cleaned: README/TESTING no longer instruct `mtk.py w` (fastboot `vendor_boot_a` only, rollback = stock backup); `.gitignore` deduped + temp/OS/editor patterns added.
- Physical testing on LAVA LXX521: PENDING — flash #126 artifact (gated: backup verify, unlocked=yes, current-slot=a, single `fastboot flash vendor_boot_a`) when device is in fastboot, then test decrypt (Internal Storage >0), vibration, timezone.