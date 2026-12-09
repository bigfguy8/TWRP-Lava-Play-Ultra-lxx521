# TWRP Testing Guide — Lava Play Ultra 5G (LXX521)

## ⚠️ Critical Safety Warnings

- **Unlocking the bootloader erases ALL user data.** Back up everything first.
- **Flashing an incorrect image can bootloop or hard-brick your device.**
- **Always keep a backup of your stock `vendor_boot.img`** before flashing any custom recovery.
- **NEVER flash** `preloader`, `nvram`, `nvdata`, `modem`, or `persist` partitions.
- **TEE mode selection is critical:** flashing the wrong TEE configuration can result in data loss or bootloops.
- **Do not flash automatically.** Test with `fastboot boot` before flashing.

---

## Latest Release

- **v3.2.0-stable** (TWRP 14.1, Safe TEE default): Safe mode recommended for most users
- Download from GitHub Releases: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/releases

---

## TEE Mode Selection (Before Flashing)

| Mode | Workflow Inputs | Use Case |
|------|-----------------|----------|
| **Safe** (default) | `enable_tee=true`, `tee_activation=false` | Most users; FBE decryption works |
| **TEE Active** | `enable_tee=true`, `tee_activation=true` | Advanced TEE features; may bootloop |
| **No TEE** | `enable_tee=false`, `tee_activation=false` | Simplest build; no TEE services |

**Default recommendation:** Safe mode unless you specifically need TEE-activated features.

---

## Before Flashing

1. **Charge battery to ≥ 70%** — critical to avoid flashing with low battery
2. **Backup stock `vendor_boot.img`** — save the original for rollback
3. **Verify SHA256 checksum** of stock `vendor_boot.img` before flashing
4. **Backup stock `vbmeta*.img`** — optional, for verified boot rollback
5. **Have mtkclient or SP Flash Tool ready** for recovery flashing

---

## Non-Destructive Testing (Recommended First)

**Test recovery without flashing:**

```bash
# Boot to fastboot mode
adb reboot fastboot

# Temporarily boot TWRP (does not flash)
fastboot boot twrp_lxx521_v3.2.0-stable.img

# If TWRP boots successfully, proceed to flash
# If bootloop, flash stock vendor_boot.img to recover
```

**Flash to vendor_boot_a (mtkclient):**

```bash
python mtk.py w vendor_boot_a twrp_lxx521_v3.2.0-stable.img
python mtk.py reset
```

**Recovery (if bootloop):**

```bash
python mtk.py w vendor_boot_a vendor_boot_stock.img
python mtk.py reset
```

---

## Post-Flash Test Matrix

| # | Test | Expected (PASS) | Fail Meaning |
|---|------|-----------------|--------------|
| 1 | Phone boots into TWRP | TWRP UI, no bootloop | Bootloop → flash stock `vendor_boot.img` |
| 2 | Touch works | Responsive | TWRP touch missing / digitizer issue |
| 3 | **Internal Storage** | Shows real GB, **NOT 0MB** | 0MB = TEE mismatch → try Safe mode |
| 4 | **FBE decrypt** | Files visible in Internal Storage | Data not decrypted → must use Safe mode |
| 5 | Backup / Restore | Works to SD / OTG | Feature broken / storage not mounted |
| 6 | ADB sideload | `adb sideload` works | Not supported on this build |
| 7 | OTG mount | USB stick accessible | Storage init missing |
| 8 | Reboot to system | Boots back to Android | Bootchain broken / TEE conflict |

---

## TEE Status Check (from shell / TWRP terminal)

```bash
# Verify teed running
getprop | grep -i trustkernel
getprop | grep -i teed

# Verify keymint + gatekeeper
getprop | grep keymint
getprop | grep gatekeeper
```

### Expected Results by TEE Mode

**Safe mode** (`enable_tee=true, tee_activation=false`):
- `getprop | grep -i trustkernel` — may show HAL service names (safe)
- `getprop | grep -i teed` — may be empty or show stock services
- Decryption: **WORKS** — files visible in Internal Storage

**TEE Active mode** (`enable_tee=true, tee_activation=true`):
- `getprop | grep -i trustkernel` — shows TrustKernel services
- `getprop | grep -i teed` — shows `teed` running
- Decryption: **MAY FAIL** — 0MB storage if incompatible

**No TEE mode** (`enable_tee=false`):
- `getprop | grep -i trustkernel` — empty
- `getprop | grep -i teed` — empty
- Decryption: **WORKS** — stock behavior

---

## Log Collection

```bash
# Pull recovery log
adb pull /tmp/recovery.log

# TEE-specific log (if available)
adb shell "cat /tmp/recovery_tee.log" 2>/dev/null
adb pull /tmp/recovery_tee.log 2>/dev/null
```

---

## TEE Recovery if Fail

If internal storage shows **0MB** or decryption fails:

```bash
# Re-flash with stock vendor_boot to recover
python mtk.py w vendor_boot_a vendor_boot_stock.img
python mtk.py reset

# Or try different TEE mode:
# - Safe mode: enable_tee=true, tee_activation=false
# - No TEE: enable_tee=false, tee_activation=false
```

---

## Report Issues

Create an issue: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521/issues

Include:
- Build version + SHA256
- Boot status (PASS/FAIL)
- Internal storage size (0MB or real MB)
- `recovery.log` + `recovery_tee.log`
- TEE mode used (Safe/Active/No TEE)
- Screenshots
