#!/bin/sh
# flash.sh - dd boot-s666ln.img ke boot_a, reboot, tunggu SSH, lalu cek.
#   HP=root@10.15.19.82 IMG=/root/s666ln-work/boot-s666ln.img tools/flash.sh
set -eu
H=${HP:-root@10.15.19.82}
IMG=${IMG:-/root/s666ln-work/boot-s666ln.img}
REPO=$(cd "$(dirname "$0")/.." && pwd)
SSH="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=4 -o BatchMode=yes"
SCP="scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

[ -f "$IMG" ] || { echo "no image at $IMG; run tools/build-s666ln.sh boot" >&2; exit 1; }
echo "== image $(md5sum "$IMG")"
$SCP "$IMG" "$H:/tmp/b.img"
# skrip rootfs ikut diperbarui supaya HP tidak memakai versi lama
$SCP "$REPO/boot/miko-audio-init" "$REPO/boot/miko-vol" "$REPO/boot/netaid" \
	"$REPO/boot/smoke-test" "$H:/usr/local/bin/"
$SCP "$REPO/boot/sv-audio-run" "$H:/etc/sv/audio/run"
$SSH "$H" 'chmod +x /usr/local/bin/miko-audio-init /usr/local/bin/miko-vol
	dd if=/tmp/b.img of=/dev/disk/by-partlabel/boot_a bs=1M conv=fsync 2>&1 | tail -1
	sync; reboot' || true

for i in $(seq 1 40); do
	sleep 3
	$SSH "$H" true 2>/dev/null && break
done
echo "== naik: $($SSH "$H" 'uname -v')"
$SSH "$H" 'smoke-test | tail -20'
