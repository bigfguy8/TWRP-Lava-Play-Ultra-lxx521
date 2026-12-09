#!/system/bin/sh
set -eu
log() { echo "[RAM_MGMT] $*"; }
ZRAM_DEV="/sys/block/zram0"
if [ -d "$ZRAM_DEV" ]; then
    echo lz4 > "$ZRAM_DEV/comp_algorithm" 2>/dev/null || true
    echo 4G > "$ZRAM_DEV/disksize" 2>/dev/null || true
    echo 1 > "$ZRAM_DEV/reset" 2>/dev/null || true
    mkswap /dev/block/zram0 2>/dev/null || true
    swapon /dev/block/zram0 -p 32767 2>/dev/null || true
    log "ZRAM: 4G LZ4"
else log "ZRAM not available"; fi
if [ -d /sys/module/zswap ]; then
    echo 1 > /sys/module/zswap/parameters/enabled 2>/dev/null || true
    echo lz4 > /sys/module/zswap/parameters/compressor 2>/dev/null || true
    echo z3fold > /sys/module/zswap/parameters/zpool 2>/dev/null || true
    echo 20 > /sys/module/zswap/parameters/max_pool_percent 2>/dev/null || true
    log "ZSWAP: LZ4+z3fold 20%"
fi
if [ -f /sys/kernel/mm/ksm/run ]; then
    echo 1 > /sys/kernel/mm/ksm/run 2>/dev/null || true
    echo 1000 > /sys/kernel/mm/ksm/sleep_millisecs 2>/dev/null || true
    echo 100 > /sys/kernel/mm/ksm/pages_to_scan 2>/dev/null || true
    log "KSM enabled"
fi
echo 10 > /proc/sys/vm/swappiness 2>/dev/null || true
echo 50 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
echo 1 > /proc/sys/vm/overcommit_memory 2>/dev/null || true
echo 0 > /proc/sys/vm/oom_kill_allocating_task 2>/dev/null || true
if [ -f /sys/module/lowmemorykiller/parameters/adj ]; then
    echo "0,100,200,300,400,900" > /sys/module/lowmemorykiller/parameters/adj 2>/dev/null || true
    echo "32768,49152,65536,81920,114688,147456" > /sys/module/lowmemorykiller/parameters/minfree 2>/dev/null || true
    log "LMKD: conservative"
fi
for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo schedutil > "$cpu" 2>/dev/null || true; done
echo 500000 > /sys/devices/system/cpu/cpufreq/schedutil/up_rate_limit_us 2>/dev/null || true
echo 2000000 > /sys/devices/system/cpu/cpufreq/schedutil/down_rate_limit_us 2>/dev/null || true
echo 0 > /sys/devices/system/cpu/cpufreq/schedutil/iowait_boost_enable 2>/dev/null || true
echo 1 > /sys/module/cpuidle/parameters/enable 2>/dev/null || true
echo 10000 > /sys/module/cpuidle/parameters/teo_idle_time_us 2>/dev/null || true
echo "*.backup;*.google*;*analytics*;*metrics*;*crash*;*tombstone*" > /sys/module/wakelock/parameters/blocklist 2>/dev/null || true
log "RAM management v2.1 applied"
