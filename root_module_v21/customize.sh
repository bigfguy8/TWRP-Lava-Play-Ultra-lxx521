# LXX521 SmoothROM v2.1 module — customize.sh (Magisk + KernelSU compatible)
SKIPUNZIP=0

MODPATH="${MODPATH:-$MODDIR}"

ui_print "- LXX521 SmoothROM v2.1.1 (Android 15 / SW_V13 / EROFS-safe)"
ui_print "- Zero /system writes: scripts magic-mount into /system/bin"
ui_print "- LiquidGlass overlay installs via pm install at first boot"
ui_print "- Telephony packages (ims/telecom/telephony/mms/stk) preserved"

# Firmware sanity: warn (not abort) if not SW_V13
BUILD_ID=$(getprop ro.build.display.id 2>/dev/null)
case "$BUILD_ID" in
    *SW_V13*) ui_print "- Firmware match: $BUILD_ID" ;;
    "")       ui_print "! Could not read ro.build.display.id — continuing" ;;
    *)        ui_print "! WARNING: firmware is '$BUILD_ID', module tuned for SW_V13" ;;
esac

set_perm_recursive "$MODPATH/system/bin" 0 0 0755 0755
set_perm_recursive "$MODPATH/system/etc" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755

ui_print "- Installed. Reboot, then check: cmd overlay list | grep liquid"
