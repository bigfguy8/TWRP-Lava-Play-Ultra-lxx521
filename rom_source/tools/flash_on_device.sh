#!/system/bin/sh
ZIP="/sdcard/LXX521_SmoothROM_$(date +%Y%m%d).zip"
if [ ! -f "$ZIP" ]; then
  echo "ZIP not found: $ZIP"
  echo "Run make_flashable_zip.sh first"
  exit 1
fi
echo "Flashing $ZIP via TWRP..."
reboot recovery
