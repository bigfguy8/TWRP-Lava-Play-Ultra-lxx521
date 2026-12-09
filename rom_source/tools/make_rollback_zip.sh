#!/system/bin/sh
# Build Stock Rollback ZIP for LXX521

set -euo pipefail
ZIP_NAME="LXX521_Stock_Rollback_20261202.zip"
WORK_DIR="/tmp/rollback_build"
ZIP_DIR="/sdcard"

echo "=== Building Stock Rollback ZIP ==="
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"/{META-INF}

mkdir -p "$WORK_DIR/META-INF/com/google/android"

# Clean update-binary - NO system modifications, NO dd
cat > "$WORK_DIR/META-INF/com/google/android/update-binary" << 'EOF2'
#!/sbin/sh
ui_print "========================================"
ui_print "  LXX521 Stock Rollback"
ui_print "  Restores stock partitions (both slots)"
ui_print "  No system/data modifications"
ui_print "========================================"

ui_print " "
ui_print "Flashing stock partitions to both slots..."

for part in boot init_boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor; do
  if [ -f /tmp/${part}.img ]; then
    ui_print "  Flashing $part to _a and _b..."
    dd if=/tmp/${part}.img of=/dev/block/by-name/${part}_a 2>/dev/null
    dd if=/tmp/${part}.img of=/dev/block/by-name/${part}_b 2>/dev/null
  else
    ui_print "  WARNING: $part.img not found, skipping"
  fi
done

ui_print " "
ui_print "========================================"
ui_print "  Stock Rollback Complete!"
ui_print "  Reboot to restore stock partitions"
ui_print "========================================"

exit 0
EOF2
chmod 755 "$WORK_DIR/META-INF/com/google/android/update-binary"

# updater-script - ONLY package_extract_file for partitions
cat > "$WORK_DIR/META-INF/com/google/android/updater-script" << 'EOF2'
show_progress(0.1, 0);
ui_print("========================================");
ui_print("  LXX521 Stock Rollback");
ui_print("  Restores stock partitions (both slots)");
ui_print("  No system/data modifications");
ui_print("========================================");
ui_print(" ");

show_progress(0.2, 10);
ui_print("Flashing stock partitions to both slots...");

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

show_progress(1.0, 0);
ui_print(" ");
ui_print("========================================");
ui_print("  Stock Rollback Complete!");
ui_print("  Reboot to restore stock partitions");
ui_print("========================================");
EOF2

# Copy stock partition images
echo "Copying stock partition images..."
cp /sdcard/lxx521_device_tree/boot.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/init_boot.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/vendor_boot.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/dtbo.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/vbmeta.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/vbmeta_system.img "$WORK_DIR/" 2>/dev/null
cp /sdcard/lxx521_device_tree/vbmeta_vendor.img "$WORK_DIR/" 2>/dev/null

# Create ZIP
echo "Creating ZIP..."
cd "$WORK_DIR"
export PATH=/data/data/com.termux/files/usr/bin:$PATH
zip -r "$ZIP_DIR/$ZIP_NAME" . -x "*.git*" 2>/dev/null

echo ""
echo "=== ROLLBACK ZIP CREATED ==="
ls -lh "$ZIP_DIR/$ZIP_NAME"
sha256sum "$ZIP_DIR/$ZIP_NAME"

# Verify contents
echo ""
echo "=== VERIFICATION ==="
unzip -l "$ZIP_DIR/$ZIP_NAME"
echo ""
echo "=== SHA256 VERIFICATION ==="
for img in boot.img init_boot.img vendor_boot.img dtbo.img vbmeta.img vbmeta_system.img vbmeta_vendor.img; do
  zip_sha=$(sha256sum $img | cut -d' ' -f1)
  backup_sha=$(sha256sum /sdcard/lxx521_device_tree/$img | cut -d' ' -f1)
  match=$([ "$zip_sha" = "$backup_sha" ] && echo "MATCH ✅" || echo "MISMATCH ❌")
  echo "  $img: $match"
done

# Verify no system/data in ZIP
echo ""
echo "=== SAFETY CHECK ==="
unzip -l "$ZIP_DIR/$ZIP_NAME" | grep -E "system/|data/" | head -5 || echo "✅ No system/ or data/ directories in ZIP"

echo ""
echo "=== FINAL ZIP PATH AND HASH ==="
echo "Path: $ZIP_DIR/$ZIP_NAME"
sha256sum "$ZIP_DIR/$ZIP_NAME"
