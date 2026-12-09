#!/system/bin/sh
# =====================================================================
# LXX521 SmoothROM v2.1 — service.sh (late_start, runs as root)
# KernelSU / Magisk module. EROFS-safe: no /system writes.
#   1. LiquidGlass overlay: pm install + cmd overlay enable (idempotent)
#   2. One-shot telephony-preserved debloat (marker-guarded)
#   3. RAM + battery/thermal tuning every boot
# Module scripts are magic-mounted into /system/bin at boot by KSU/Magisk.
# =====================================================================
MODDIR=${0%/*}
mkdir -p "$MODDIR/logs"
LOG="$MODDIR/logs/service.log"
log() { echo "[SVC $(date '+%m-%d %H:%M:%S')] $*" >> "$LOG" 2>/dev/null; }

# Wait for boot completion (late_start usually guarantees it; belt+braces).
n=0
while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ $n -lt 60 ]; do
    sleep 2; n=$((n+1))
done
sleep 10
log "=== service.sh start (boot_completed=1, waited ${n}x2s) ==="

# ---------------------------------------------------------------------
# 1) LiquidGlass overlay — pm install + enable. NO /system writes.
#    Static RRO (isStatic=true) targeting com.android.systemui.
# ---------------------------------------------------------------------
PKG="com.smoothrom.liquidglass.overlay"
APK="$MODDIR/overlay/LiquidGlassSystemUIOverlay.apk"
if [ -f "$APK" ]; then
    if ! pm path "$PKG" >/dev/null 2>&1; then
        cp "$APK" /data/local/tmp/lg_overlay.apk 2>/dev/null
        chmod 644 /data/local/tmp/lg_overlay.apk 2>/dev/null
        if pm install -r /data/local/tmp/lg_overlay.apk >> "$LOG" 2>&1; then
            log "overlay APK installed via pm"
        else
            log "overlay pm install FAILED (see above)"
        fi
        rm -f /data/local/tmp/lg_overlay.apk 2>/dev/null
    else
        log "overlay already installed"
    fi
    cmd overlay enable --user 0 "$PKG" >> "$LOG" 2>&1 || true
    cmd overlay list 2>/dev/null | grep -i liquidglass >> "$LOG" 2>&1 || log "overlay not visible in overlay list yet"
else
    log "overlay APK missing from module — skipping"
fi

# ---------------------------------------------------------------------
# 2) One-shot debloat (marker file survives reboots; OTA-safe).
# ---------------------------------------------------------------------
if [ ! -f "$MODDIR/.debloat_done" ]; then
    LXX521_LOG="$MODDIR/logs/debloat.log" \
        sh "$MODDIR/system/bin/debloat.sh" >> "$LOG" 2>&1 \
        && touch "$MODDIR/.debloat_done" \
        && log "debloat completed (one-shot)" \
        || log "debloat FAILED"
else
    log "debloat already applied (marker present)"
fi

# ---------------------------------------------------------------------
# 3) RAM management + battery/thermal tuning — every boot, idempotent.
# ---------------------------------------------------------------------
LXX521_LOG="$MODDIR/logs/ram.log" sh "$MODDIR/system/bin/ram_management.sh" >> "$LOG" 2>&1 || log "ram_management errored"
LXX521_LOG="$MODDIR/logs/battery.log" sh "$MODDIR/system/etc/init.d/99-battery-optimize" >> "$LOG" 2>&1 || log "battery-optimize errored"

log "=== service.sh done ==="
exit 0
