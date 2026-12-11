#!/bin/sh
exec >/tmp/switch.log 2>&1
set -x
mkdir -p /mnt
grep -q " /mnt " /proc/mounts || mount -t ext4 -o rw /dev/sdc64 /mnt || exit 1
[ -x /mnt/void/sbin/init ] || exit 1
mount --move /dev /mnt/void/dev || exit 1
mount --move /proc /mnt/void/proc || exit 1
mount --move /sys /mnt/void/sys || exit 1
exec switch_root /mnt/void /sbin/init
