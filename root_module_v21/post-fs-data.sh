#!/system/bin/sh
# =====================================================================
# LXX521 SmoothROM v2.1 — post-fs-data.sh (early boot, runs as root)
# Early sysfs tuning BEFORE zygote. All writes guarded; EROFS untouched.
# Heavy work (pm, overlay) lives in service.sh — never block post-fs-data.
# =====================================================================
MODDIR=${0%/*}
mkdir -p "$MODDIR/logs" 2>/dev/null

# schedutil + rate limits (guarded, idempotent)
for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [ -f "$cpu" ] && echo schedutil > "$cpu" 2>/dev/null
done
[ -f /sys/devices/system/cpu/cpufreq/schedutil/up_rate_limit_us ] && \
    echo 500000 > /sys/devices/system/cpu/cpufreq/schedutil/up_rate_limit_us 2>/dev/null
[ -f /sys/devices/system/cpu/cpufreq/schedutil/down_rate_limit_us ] && \
    echo 2000000 > /sys/devices/system/cpu/cpufreq/schedutil/down_rate_limit_us 2>/dev/null

exit 0
