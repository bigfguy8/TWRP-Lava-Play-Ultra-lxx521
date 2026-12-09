#!/system/bin/sh
# Fixed Flashable ZIP Generator - v2

set -euo pipefail
ZIP_NAME="LXX521_SmoothROM_20261202_fixed_v2.zip"
WORK_DIR="/tmp/flashable_build_v2"
ZIP_DIR="/sdcard"

echo "=== Building FIXED Flashable ZIP v2 ==="
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"/{META-INF,system}

mkdir -p "$WORK_DIR/META-INF/com/google/android"

# FIXED update-binary - NO duplicate flashing
cat > "$WORK_DIR/META-INF/com/google/android/update-binary" << 'EOF2'
#!/sbin/sh
ui_print "========================================"
ui_print "  LXX521 SmoothROM Installer"
ui_print "  Smooth | Debloated | Battery | iOS Glass"
ui_print "========================================"

ui_print " "
ui_print "Mounting partitions..."
mount /system_root 2>/dev/null || mount /system
mount /vendor
mount /product
mount /system_ext
mount /odm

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
  ui_print "  Installed ram_management.sh"
fi

if [ -d /tmp/init.d ]; then
  mkdir -p /system/etc/init.d
  cp /tmp/init.d/* /system/etc/init.d/
  chmod 755 /system/etc/init.d/*
  ui_print "  Installed init.d scripts"
fi

if [ -d /tmp/overlay ]; then
  cp -r /tmp/overlay/* /system/product/overlay/ 2>/dev/null
  ui_print "  Installed liquid glass overlays"
fi

chmod 755 /system/bin/debloat.sh 2>/dev/null
chmod 755 /system/bin/ram_management.sh 2>/dev/null
chmod 755 /system/etc/init.d/* 2>/dev/null

echo "#!/system/bin/sh
sleep 30
/system/bin/debloat.sh
" > /system/etc/init.d/99-run-debloat
chmod 755 /system/etc/init.d/99-run-debloat

ui_print " "
ui_print "========================================"
ui_print "  Installation Complete!"
ui_print "  Reboot to enjoy SmoothROM"
ui_print "========================================"

exit 0
EOF2
chmod 755 "$WORK_DIR/META-INF/com/google/android/update-binary"

# updater-script - ONLY package_extract_file for partitions
cat > "$WORK_DIR/META-INF/com/google/android/updater-script" << 'EOF2'
show_progress(0.1, 0);
ui_print("========================================");
ui_print("  LXX521 SmoothROM Installer");
ui_print("  Smooth | Debloated | Battery | iOS Glass");
ui_print("========================================");
ui_print(" ");

show_progress(0.2, 10);
ui_print("Mounting partitions...");
run_program("/sbin/mount", "/system_root");
run_program("/sbin/mount", "/vendor");
run_program("/sbin/mount", "/product");
run_program("/sbin/mount", "/system_ext");
run_program("/sbin/mount", "/odm");

show_progress(0.3, 10);
ui_print("Flashing partitions...");

package_extract_file("boot.img", "/dev/block/by-name/boot_a");
package_extract_file("boot.img", "/dev/block/by-name/boot_b");
package_extract_file("init_boot.img", "/dev/block/by-name/init_boot_a");
package_extract_file("init_boot.img", "/dev/block/by-name/init_boot_b");
package_extract_file("vendor_boot.img", "/dev/block/by-name/vendor_boot_a");
package_extract_file("vendor_boot.img", "/dev/block/by-name/vendor_boot_b");
package_extract_file("dtbo.img", "/dev/block/by-name/dtbo_a");
package_extract_file("dtbo.img", "/dev/block/by-name/dtbo_b");
package_extract_file("vbmeta.img", "/dev/block/by-name/vbmeta_a");
package_extract_file("vbmeta.img", "/dev/block/by-name/vbmeta_b");
package_extract_file("vbmeta_system.img", "/dev/block/by-name/vbmeta_system_a");
package_extract_file("vbmeta_system.img", "/dev/block/by-name/vbmeta_system_b");
package_extract_file("vbmeta_vendor.img", "/dev/block/by-name/vbmeta_vendor_a");
package_extract_file("vbmeta_vendor.img", "/dev/block/by-name/vbmeta_vendor_b");

show_progress(0.5, 10);
ui_print("Installing system modifications...");

package_extract_dir("system", "/system");

show_progress(0.7, 10);
ui_print("Setting permissions...");
set_perm_recursive(0, 0, 0755, 0644, "/system/bin/debloat.sh");
set_perm_recursive(0, 0, 0755, 0644, "/system/bin/ram_management.sh");
set_perm_recursive(0, 0, 0755, 0644, "/system/etc/init.d");
set_perm_recursive(0, 0, 0755, 0644, "/system/product/overlay");

show_progress(0.9, 10);
ui_print("Running post-install...");

run_program("/system/bin/sh", "-c", "echo '#!/system/bin/sh\nsleep 30\n/system/bin/debloat.sh' > /system/etc/init.d/99-run-debloat");
set_perm(0, 0, 0755, "/system/etc/init.d/99-run-debloat");

show_progress(1.0, 0);
ui_print(" ");
ui_print("========================================");
ui_print("  Installation Complete!");
ui_print("  Reboot to enjoy SmoothROM");
ui_print("========================================");
EOF2

# Copy partition images
echo "Copying partition images..."
cp /sdcard/lxx521_device_tree/*.img "$WORK_DIR/" 2>/dev/null

# Copy system scripts - VERIFY COPY
echo "Copying system scripts..."
mkdir -p "$WORK_DIR/system/bin"
cp -v /sdcard/lxx521_custom_rom/rom_source/scripts/debloat.sh "$WORK_DIR/system/bin/"
cp -v /sdcard/lxx521_custom_rom/rom_source/scripts/ram_management.sh "$WORK_DIR/system/bin/"
mkdir -p "$WORK_DIR/system/etc/init.d"
cp -v /sdcard/lxx521_custom_rom/rom_source/scripts/init.d/* "$WORK_DIR/system/etc/init.d/"

# Copy overlay (liquid glass)
mkdir -p "$WORK_DIR/system/product/overlay"
cp -rv /sdcard/lxx521_custom_rom/rom_source/overlay/* "$WORK_DIR/system/product/overlay/" 2>/dev/null

# VERIFY files exist in work dir
echo "=== VERIFYING work dir ==="
ls -la "$WORK_DIR/system/bin/"
ls -la "$WORK_DIR/system/etc/init.d/"
ls -la "$WORK_DIR/system/product/overlay/"

# Create ZIP
echo "Creating ZIP..."
cd "$WORK_DIR"
export PATH=/data/data/com.termux/files/usr/bin:$PATH
zip -r "/sdcard/LXX521_SmoothROM_20261202_fixed_v2.zip" . -x "*.git*" 2>/dev/null

echo ""
echo "=== FIXED ZIP CREATED ==="
ls -lh "/sdcard/LXX521_SmoothROM_20261202_fixed_v2.zip"
sha256sum "/sdcard/LXX521_SmoothROM_20261202_fixed_v2.zip"
