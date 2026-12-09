#!/system/bin/sh
set -euo pipefail
echo "=== Restoring LXX521 packages ==="
BLOAT_PACKAGES="
com.google.android.apps.magazines
com.google.android.apps.photos
com.google.android.music
com.google.android.videos
com.google.android.youtube
com.google.android.apps.maps
com.google.android.gm
com.google.android.talk
com.google.android.apps.docs
com.google.android.apps.plus
com.google.android.keep
com.google.android.calendar
com.google.android.deskclock
com.google.android.calculator
com.google.android.apps.wellbeing
com.google.android.apps.wallet
com.google.android.apps.nbu.paisa.user
com.google.android.feedback
com.google.android.partnersetup
com.google.android.setupwizard
com.google.android.syncadapters.contacts
com.google.android.syncadapters.calendar
com.android.chrome
com.android.browser
com.android.email
com.android.mms
com.android.stk
com.android.captiveportallogin
com.mediatek.ims
com.mediatek.telecom
com.mediatek.telephony
com.lava.ota
com.lava.bugreport
com.lava.logtool
com.mtk.logger
com.mtk.mtlogger
com.mtk.thermallogger
com.mtk.batterywarning
com.mtk.camera.hdr
com.mtk.camera.panorama
com.mtk.camera.refocus
com.mtk.camera.beauty
com.mtk.camera.mav
com.mtk.camera.gcam
com.mtk.camera.portrait
com.mtk.camera.ai
com.mtk.camera.night
com.mtk.camera.pro
com.mtk.camera.slowmotion
com.mtk.camera.timelapse
com.mtk.camera.document
com.mtk.camera.qrcode
com.mtk.camera.ar
com.mtk.camera.vr
com.mtk.camera.3d
com.mtk.camera.arsticker
com.mtk.camera.facemask
com.mtk.camera.bodyreshape
com.mtk.camera.skinbeauty
com.mtk.camera.makeup
com.mtk.camera.hairstyle
com.mtk.camera.background
com.mtk.camera.watermark
com.mtk.camera.logo
com.mtk.camera.motion
com.mtk.camera.doodle
com.mtk.camera.collage
com.mtk.camera.gif
com.mtk.camera.scanner
com.mtk.camera.translate
com.mtk.camera.measure
com.mtk.camera.level
com.mtk.camera.compass
com.mtk.camera.flashlight
com.mtk.camera.mirror
com.mtk.camera.ruler
com.mtk.camera.magnifier
"
for pkg in $BLOAT_PACKAGES; do pm enable --user 0 "$pkg" 2>/dev/null || true; done
settings put global wifi_scan_always_enabled 1 2>/dev/null || true
settings put global bluetooth_scan_always_enabled 1 2>/dev/null || true
settings put global nearby_scanning_enabled 1 2>/dev/null || true
settings put global ble_scan_always_enabled 1 2>/dev/null || true
settings put secure location_mode 3 2>/dev/null || true
settings put secure wifi_scan_always_enabled 1 2>/dev/null || true
settings put secure bluetooth_scan_always_enabled 1 2>/dev/null || true
settings put secure location_history_enabled 1 2>/dev/null || true
cmd appops set com.google.android.gms RUN_IN_BACKGROUND allow 2>/dev/null || true
cmd appops set com.google.android.gms RUN_ANY_IN_BACKGROUND allow 2>/dev/null || true
cmd appops set com.google.android.googlequicksearchbox RUN_IN_BACKGROUND allow 2>/dev/null || true
echo "=== Restore Complete ==="
