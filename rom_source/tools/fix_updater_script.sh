#!/system/bin/sh
# Fix updater-script for proper overlay APK installation with SELinux context

set -euo pipefail

export PATH=/data/data/com.termux/files/usr/bin:/data/data/com.termux/files/usr/opt/android-sdk/build-tools/37.0.0:$PATH

BASE_DIR=/sdcard/lxx521_custom_rom
SRC_DIR=/sdcard/lxx521_custom_rom/rom_source
OUT_DIR=$BASE_DIR
DEVICE_TREE=/sdcard/lxx521_device_tree

WORK_DIR=$HOME/smoothrom_v21_final

echo "=== Building Final SmoothROM v2.1 with Fixed Updater ==="
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"/{META-INF,system}

mkdir -p "$WORK_DIR/META-INF/com/google/android"

# update-binary - NO dd flashing
cat > "$WORK_DIR/META-INF/com/google/android/update-binary" << 'EOF'
#!/sbin/sh
ui_print "========================================"
ui_print "  LXX521 SmoothROM v2.1 Installer"
ui_print "  Smooth | Debloated | Battery | iOS Glass v2.1"
ui_print "========================================"

ui_print " "
ui_print "Mounting partitions read-write..."
run_program("/sbin/mount", "/system_root");
run_program("/sbin/mount", "-o", "rw,remount", "/system_root");
run_program("/sbin/mount", "/vendor");
run_program("/sbin/mount", "-o", "rw,remount", "/vendor");
run_program("/sbin/mount", "/product");
run_program("/sbin/mount", "-o", "rw,remount", "/product");
run_program("/sbin/mount", "/system_ext");
run_program("/sbin/mount", "/odm");

ui_print " "
ui_print "Installing system modifications..."

if [ -f /tmp/debloat.sh ]; then
  cp /tmp/debloat.sh /system/bin/debloat.sh
  chmod 755 /system/bin/debloat.sh
  ui_print "  Installed debloat.sh"
fi

if [ -f /tmp/ram_management.sh ]; then
  cp /tmp/ram_management.sh /system/bin/ram_management.sh
  chmod 755 /system/bin/ram_management.sh
  ui_print "  Installed ram_management.sh v2.1"
fi

if [ -f /tmp/restore_bloat.sh ]; then
  cp /tmp/restore_bloat.sh /system/bin/restore_bloat.sh
  chmod 755 /system/bin/restore_bloat.sh
  ui_print "  Installed restore_bloat.sh"
fi

if [ -d /tmp/init.d ]; then
  mkdir -p /system/etc/init.d
  cp /tmp/init.d/* /system/etc/init.d/
  chmod 755 /system/etc/init.d/*
  ui_print "  Installed init.d scripts"
fi

if [ -f /tmp/LiquidGlassSystemUIOverlay.apk ]; then
  mkdir -p /system/product/overlay
  cp /tmp/LiquidGlassSystemUIOverlay.apk /system/product/overlay/
  chmod 644 /system/product/overlay/LiquidGlassSystemUIOverlay.apk
  # Set SELinux context for overlay APK
  chcon u:object_r:system_file:s0 /system/product/overlay/LiquidGlassSystemUIOverlay.apk 2>/dev/null || true
  ui_print "  Installed LiquidGlassSystemUIOverlay v2.1 APK"
fi

chmod 755 /system/bin/debloat.sh 2>/dev/null
chmod 755 /system/bin/ram_management.sh 2>/dev/null
chmod 755 /system/bin/restore_bloat.sh 2>/dev/null
chmod 755 /system/etc/init.d/* 2>/dev/null

echo "#!/system/bin/sh
sleep 30
/system/bin/debloat.sh
" > /system/etc/init.d/99-run-debloat
chmod 755 /system/etc/init.d/99-run-debloat

ui_print " "
ui_print "========================================"
ui_print "  Installation Complete!"
ui_print "  Reboot to enjoy SmoothROM v2.1"
ui_print "========================================"

exit 0
