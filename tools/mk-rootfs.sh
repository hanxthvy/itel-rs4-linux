#!/bin/sh
# Build the persistent root filesystem tarball that the initramfs installs into
# the phone's userdata partition on first boot.
#
#   ./tools/mk-rootfs.sh /root/s666ln-work
#
# Needs, in the work dir: alpine-minirootfs.tar.gz, initramfs/{ko,bin,etc}, and
# optionally kernel/firmware for the CONNSYS blobs.
set -eu
W=${1:-/root/s666ln-work}
STAGE=$W/rootfs-stage
OUT=$W/initramfs/rootfs.tar.gz

rm -rf "$STAGE"
mkdir -p "$STAGE"
tar -xzf "$W/alpine-minirootfs.tar.gz" -C "$STAGE"

cp -a "$W/initramfs/ko" "$STAGE/ko"
cp -a "$W/initramfs/usr/lib/." "$STAGE/usr/lib/" 2>/dev/null || true
cp -a "$W/initramfs/bin/fboot" "$W/initramfs/bin/hydra-net" "$STAGE/bin/" 2>/dev/null || true
cp -a "$W/initramfs/usr/bin/fastfetch" "$STAGE/usr/bin/" 2>/dev/null || true
cp -a "$W/initramfs/sbin/wpa_supplicant" "$STAGE/sbin/" 2>/dev/null || true
cp -a "$W/initramfs/usr/sbin/iw" "$W/initramfs/usr/sbin/iwlist" "$STAGE/usr/sbin/" 2>/dev/null || true

mkdir -p "$STAGE/lib/firmware"
[ -d "$W/kernel/firmware" ] && cp -a "$W/kernel/firmware/." "$STAGE/lib/firmware/" || true

cp "$W/initramfs/usr/lib/os-release" "$STAGE/etc/os-release"
printf 'void\n' > "$STAGE/etc/hostname"
cp "$W/initramfs/etc/resolv.conf" "$STAGE/etc/resolv.conf"

# /sbin/init must be our script, not the busybox symlink the tarball ships.
rm -f "$STAGE/sbin/init"
cp "$W/rootfs-init.sh" "$STAGE/sbin/init"
chmod 755 "$STAGE/sbin/init"

tar -czf "$OUT" -C "$STAGE" .
echo "$OUT: $(du -h "$OUT" | cut -f1)"
