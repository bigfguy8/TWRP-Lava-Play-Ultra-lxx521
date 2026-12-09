#!/bin/sh
# =====================================================================
# LXX521 SmoothROM v2.1.1 — verify.sh (cross-platform, external list)
# Reads expected hashes from CHECKSUMS.txt (authoritative, kept OUTSIDE
# the zips — a zip cannot contain its own hash). Works on Android
# recovery, Linux, macOS, Git-Bash. Windows: use verify.ps1.
#
# Usage:
#   sh verify.sh <dir-with-zips> [dir-with-CHECKSUMS.txt]
#   (defaults: CWD for zips, script dir for CHECKSUMS.txt)
# =====================================================================
set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)
TARGET_DIR="${1:-.}"
LIST_DIR="${2:-$SCRIPT_DIR}"

# Locate CHECKSUMS.txt: explicit dir, target dir, then script dir
LIST=""
for c in "$LIST_DIR/CHECKSUMS.txt" "$TARGET_DIR/CHECKSUMS.txt" "$SCRIPT_DIR/CHECKSUMS.txt" /sdcard/lxx521_custom_rom/docs/CHECKSUMS.txt; do
    if [ -f "$c" ]; then LIST="$c"; break; fi
done
[ -n "$LIST" ] || { echo "ERROR: CHECKSUMS.txt not found (pass its dir as arg 2)"; exit 2; }

# Pick an available SHA-256 implementation
pick_hasher() {
    command -v sha256sum >/dev/null 2>&1 && { echo "sha256sum"; return; }
    command -v shasum   >/dev/null 2>&1 && { echo "shasum -a 256"; return; }
    command -v openssl  >/dev/null 2>&1 && { echo "openssl dgst -sha256"; return; }
    command -v sha256   >/dev/null 2>&1 && { echo "sha256"; return; }
    echo ""
}
HASHER=$(pick_hasher)
[ -n "$HASHER" ] || { echo "ERROR: no SHA-256 tool found"; exit 2; }

fail=0; checked=0
echo "=== LXX521 SmoothROM v2.1.1 checksum verification ==="
echo "zips:   $TARGET_DIR"
echo "list:   $LIST"
echo "hasher: $HASHER"
echo ""

while IFS= read -r line; do
    case "$line" in ''|\#*) continue ;; esac
    set -- $line
    file="$1"; want="$2"
    fpath="$TARGET_DIR/$file"
    if [ ! -f "$fpath" ]; then
        echo "[MISSING] $file"; fail=1; continue
    fi
    case "$HASHER" in
        *openssl*) got=$(openssl dgst -sha256 "$fpath" | awk '{print $NF}') ;;
        *)         got=$($HASHER "$fpath" | awk '{print $1}') ;;
    esac
    checked=$((checked+1))
    if [ "$got" = "$want" ]; then
        echo "[OK]    $file"
    else
        echo "[FAIL]  $file"
        echo "        expected: $want"
        echo "        got:      $got"
        fail=1
    fi
done < "$LIST"

echo ""
[ $fail -eq 0 ] && echo "=== checked $checked file(s); ALL_PASS ===" || echo "=== checked $checked file(s); FAILURES ==="
exit $fail
