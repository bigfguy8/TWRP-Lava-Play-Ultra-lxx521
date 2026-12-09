#!/system/bin/sh
# LXX521 SmoothROM v2.1 — uninstall.sh (runs as root on module removal)
MODDIR=${0%/*}

# Re-enable every package the debloat disabled (telephony was never touched).
if [ -f "$MODDIR/system/bin/restore_bloat.sh" ]; then
    sh "$MODDIR/system/bin/restore_bloat.sh" >/dev/null 2>&1
fi

# Remove the LiquidGlass overlay package.
pm uninstall com.smoothrom.liquidglass.overlay >/dev/null 2>&1

rm -f "$MODDIR/.debloat_done" 2>/dev/null
exit 0
