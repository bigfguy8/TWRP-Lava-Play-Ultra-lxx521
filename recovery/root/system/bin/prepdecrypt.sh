#!/system/bin/sh
# LXX521 TrustKernel prep: mount vendor + start TEE BEFORE TWRP decrypt
# Run from partitionmanager.cpp after Setup_Fstab_Partitions, before Decrypt_Data
# T6 paths on tmpfs - never touches encrypted /data

log()  { echo "prepdecrypt: $*" >&2; [ -w /dev/kmsg ] && echo "prepdecrypt: $*" > /dev/kmsg; return 0; }
fail() { log "ERROR: $*"; exit 1; }

wait_for_path() {
    p="$1"; t="$2"; c=0
    while [ "$c" -lt "$t" ]; do [ -e "$p" ] && return 0; sleep 1; c=$((c+1)); done
    return 1
}
wait_prop() {
    p="$1"; v="$2"; t="$3"; c=0
    while [ "$c" -lt "$t" ]; do [ "$(getprop $p)" = "$v" ] && return 0; sleep 1; c=$((c+1)); done
    return 1
}
is_mounted() {
    awk -v mp="$1" '$2 == mp { f=1 } END { exit !f }' /proc/mounts
}

slot="$(getprop ro.boot.slot_suffix)"
case "$slot" in _a|_b) ;; *) fail "bad slot: $slot";; esac
log "slot: $slot"

# 1. vendor
mkdir -p /vendor
if ! is_mounted /vendor; then
    V="/dev/block/mapper/vendor${slot}"
    wait_for_path "$V" 15 || fail "mapper vendor missing: $V"
    mount -t erofs -o ro "$V" /vendor 2>/dev/null || mount -t ext4 -o ro "$V" /vendor 2>/dev/null || fail "vendor mount fail"
    log "vendor mounted"
fi
[ -x /vendor/bin/teed ] || fail "teed missing"

# 2. persist + protect
mkdir -p /mnt/vendor/persist /mnt/vendor/protect_f
is_mounted /mnt/vendor/persist || mount -t ext4 -o noatime,nosuid,nodev /dev/block/by-name/persist /mnt/vendor/persist || fail "persist"
is_mounted /mnt/vendor/protect_f || mount -t ext4 -o noatime,nosuid,nodev /dev/block/by-name/protect1 /mnt/vendor/protect_f || fail "protect1"
mkdir -p /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee
chown system:system /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee
chmod 0770 /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee

# 3. TEE nodes
wait_for_path /dev/tkcore_admin 15 || fail "tkcore_admin missing"
wait_for_path /dev/rpmb0 15 || fail "rpmb0 missing"
chown system:system /dev/tkcore_admin; chmod 0600 /dev/tkcore_admin
[ -e /dev/tkcore_client ] && { chown root:system /dev/tkcore_client; chmod 0660 /dev/tkcore_client; }
chown root:system /dev/rpmb0; chmod 0660 /dev/rpmb0

# 4. tmpfs t6 paths
mkdir -p /tmp/vendor/t6/fs /tmp/vendor/t6/app /tmp/vendor/t6/log
chown system:system /tmp/vendor/t6 /tmp/vendor/t6/fs /tmp/vendor/t6/app /tmp/vendor/t6/log
setprop vendor.trustkernel.fs.mode 3

# 5. TEE -> KeyMint -> Gatekeeper
start teed
wait_prop vendor.trustkernel.ready true 15 || fail "tee not ready"
log "tee ready"
start vendor.keymint-3-0-trustkernel
wait_prop init.svc.vendor.keymint-3-0-trustkernel running 10 || fail "keymint fail"
log "keymint ready"
start vendor.gatekeeper
wait_prop init.svc.vendor.gatekeeper running 10 || fail "gatekeeper fail"
log "gatekeeper ready"
sleep 1
log "TEECOM completed: teed=$(getprop init.svc.teed) keymint=$(getprop init.svc.vendor.keymint-3-0-trustkernel) gk=$(getprop init.svc.vendor.gatekeeper)"
exit 0