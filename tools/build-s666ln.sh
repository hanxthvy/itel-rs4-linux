#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Build a Linux 7.3.x tree with MT6789 SoC support + the S666LN board dts.
#
#   SRC=/root/s666ln-work/kernel tools/build-s666ln.sh [dtbs|image|boot]
#
# dtbs   prove the devicetree compiles in-tree (seconds)
# image  full kernel + modules
# boot   image, modules into the initramfs, and a flashable boot.img
#
# The boot target is the one that produces something you can flash: the DTB is
# .incbin'd into head.S, and the initramfs is compiled into the kernel, so
# neither a lone `make Image.gz` nor a bare `mkbootimg` picks up new files.
set -euo pipefail

SRC=${SRC:-/root/s666ln-work/kernel}
KSRC=${KSRC:-/root/s666ln-work/src/linux-7.3}
INITRD=${INITRD:-/root/s666ln-work/rootfs/initramfs}
VER=${VER:-7.3.3}
TARBALL=${TARBALL:-/root/s666ln-work/src/linux-7.3.3.tar.xz}
REPO=$(cd "$(dirname "$0")/.." && pwd)
CROSS=${CROSS:-aarch64-linux-gnu-}
JOBS=${JOBS:-$(nproc)}
# In-tree builds append "+" to the vermagic whenever the tree is dirty, which
# makes every out-of-tree module unloadable. Pin the release the same way the
# module builds do.
KR=${KR:-7.3.3-void}
TARGET=${1:-dtbs}
DTB=arch/arm64/boot/dts/mediatek/mt6789-itel-s666ln.dtb
OUT=${OUT:-/root/s666ln-work}

[ -d "$SRC/patches" ] || { echo "no SRC tree at $SRC" >&2; exit 1; }

if [ ! -d "$KSRC" ]; then
	mkdir -p "$(dirname "$KSRC")"
	tar -J -x -f "$TARBALL" -C "$(dirname "$KSRC")"
	mv "$(dirname "$KSRC")/linux-$VER" "$KSRC"

	cd "$KSRC"
	echo "== SoC series 0001-0023"
	for p in "$SRC"/patches/mt6789-soc/00{01..23}-*.patch; do
		patch -Np1 --quiet -i "$p"
	done

	echo "== board dts"
	cp "$REPO/devicetree/mt6789-itel-s666ln.dts" arch/arm64/boot/dts/mediatek/
	MK=arch/arm64/boot/dts/mediatek/Makefile
	grep -q mt6789-itel-s666ln "$MK" || \
		echo 'dtb-$(CONFIG_ARCH_MEDIATEK) += mt6789-itel-s666ln.dtb' >> "$MK"

	# Generic fixes from the SRC series.  0024 (SRC board), 0028, 0032
	# (SRC printk/watchdog hooks) are deliberately skipped: they only make
	# sense together with the SRC devicetree.
	echo "== generic fixes 0025-0035 (minus SRC-only)"
	for n in 0025 0026 0027 0029 0030 0031 0033 0034 0035; do
		p=$(ls "$SRC"/patches/mt6789-soc/$n-*.patch 2>/dev/null || true)
		[ -n "$p" ] || continue
		patch -Np1 --quiet -i "$p" || echo "  skipped $(basename "$p")"
	done

	cp "$SRC/cachyos/config-mt6789-mainline-7.3.aarch64" .config
	make ARCH=arm64 CROSS_COMPILE="$CROSS" olddefconfig >/dev/null
fi

cd "$KSRC"

# head.S .incbin's the DTB and the initramfs is compiled into the kernel, so
# both are only picked up when head.o and vmlinux are rebuilt. Rather than teach
# kbuild about the dtb (its obj/srctree prefixes rewrite the path and the build
# dies on a doubled one), just drop them: the whole point of this target is a
# fresh Image, and head.o costs seconds.

# Entri Kconfig/Makefile untuk driver audio tidak bisa ikut sebagai berkas
# salinan (isinya menempel di berkas kernel), jadi ditambahkan idempotent.
ensure_audio_kconfig() {
	grep -q SND_SOC_FS15XX sound/soc/codecs/Kconfig || \
		python3 - <<'PYEOF'
k = 'sound/soc/codecs/Kconfig'
s = open(k).read()
a = 'config SND_SOC_FS210X\n'
i = s.find(a)
assert i > 0
entry = ('config SND_SOC_FS15XX\n'
         '\ttristate "FourSemi FS15xx speaker amplifier"\n'
         '\tdepends on I2C\n'
         '\thelp\n'
         '\t  Minimal driver for the FourSemi FS15xx/FS1599 speaker amplifier.\n\n')
open(k, 'w').write(s[:i] + entry + s[i:])
PYEOF
	grep -q 'snd-soc-fs15xx-objs' sound/soc/codecs/Makefile || \
		python3 - <<'PYEOF'
m = 'sound/soc/codecs/Makefile'
out = []
for ln in open(m):
    out.append(ln)
    if 'CONFIG_SND_SOC_FS210X' in ln:
        out.append('snd-soc-fs15xx-objs := fs15xx.o\n')
        out.append('obj-$(CONFIG_SND_SOC_FS15XX) += snd-soc-fs15xx.o\n')
open(m, 'w').write(''.join(out))
PYEOF
	grep -q 'CONFIG_SND_SOC_FS15XX=m' .config || {
		./scripts/config --module SND_SOC_FS15XX
		make ARCH=arm64 CROSS_COMPILE="$CROSS" olddefconfig >/dev/null
	}
}

sync_board() {
	cp "$REPO/devicetree/mt6789-itel-s666ln.dts" arch/arm64/boot/dts/mediatek/
	cp "$REPO/drivers/display/panel-s666ln-ft8057s.c" drivers/gpu/drm/panel/
	# Audio: sumbernya di repo, bukan di hp. Dulu hanya ada di /lib/modules
	# ponsel, jadi hilang begitu rootfs di-flash ulang.
	cp "$REPO"/drivers/audio/*.c "$REPO"/drivers/audio/*.h sound/soc/mediatek/mt6789/ 2>/dev/null || true
	cp "$REPO/drivers/codecs/foursemi/fs15xx.c" sound/soc/codecs/ 2>/dev/null || true
	# Amplifier speaker: pakai driver mainline fs210x (FS1599 kompatibel
	# FS2104, ID 0x0001 di byte rendah) plus patch lokal di repo.
	cp "$REPO"/drivers/codecs/foursemi/fs210x.c "$REPO"/drivers/codecs/foursemi/fs210x.h \
	   "$REPO"/drivers/codecs/foursemi/fs-amp-lib.c "$REPO"/drivers/codecs/foursemi/fs-amp-lib.h sound/soc/codecs/ 2>/dev/null || true
	cp "$REPO/drivers/codecs/richtek/rt5512.c" "$REPO/drivers/codecs/richtek/rt5512.h" sound/soc/codecs/ 2>/dev/null || true
	cp "$REPO/drivers/drm/mtk_dsi.c" drivers/gpu/drm/mediatek/ 2>/dev/null || true
	ensure_audio_kconfig
	cp "$REPO/drivers/display/include/panel-s666ln-ft8057s.h" drivers/gpu/drm/panel/ 2>/dev/null || true
	cp "$REPO/drivers/input/ft8057s-spi.c" drivers/input/touchscreen/
	if [ -d "$INITRD" ]; then
		cp "$REPO/boot/init" "$INITRD/init"
		cp "$REPO/boot/void-init" "$INITRD/void-init"
		cp "$REPO/boot/wifi-up" "$INITRD/bin/wifi-up" 2>/dev/null || true
		# initramfs/init copies these two into the rootfs before switch_root,
		# so a stale copy here silently overwrites whatever was installed on
		# the rootfs. Rebuild wmt-init and ship it with the image.
		"${CROSS}gcc" -O2 -static -o "$INITRD/bin/wmt-init" "$REPO/boot/wmt-init.c" ||
			echo "warning: wmt-init build failed" >&2
		cp "$REPO/boot/wpa_supplicant.conf" "$INITRD/wpa_supplicant.conf" 2>/dev/null || true
		chmod 755 "$INITRD/init" "$INITRD/void-init" "$INITRD/bin/wifi-up" \
			"$INITRD/bin/wmt-init" 2>/dev/null || true
	fi
}

case "$TARGET" in
dtbs)
	sync_board
	make ARCH=arm64 CROSS_COMPILE="$CROSS" -j"$JOBS" mediatek/mt6789-itel-s666ln.dtb
	ls -l "$DTB"
	;;
image)
	sync_board
	make ARCH=arm64 CROSS_COMPILE="$CROSS" KERNELRELEASE="$KR" -j"$JOBS" Image.gz modules
	ls -l arch/arm64/boot/Image.gz
	;;
boot)
	sync_board
	make ARCH=arm64 CROSS_COMPILE="$CROSS" -j"$JOBS" mediatek/mt6789-itel-s666ln.dtb
	make ARCH=arm64 CROSS_COMPILE="$CROSS" KERNELRELEASE="$KR" -j"$JOBS" Image.gz
	for m in drivers/gpu/drm/panel/panel-s666ln-ft8057s.ko \
	         drivers/input/touchscreen/ft8057s-spi.ko \
	         drivers/spi/spi-mt65xx.ko; do
		make ARCH=arm64 CROSS_COMPILE="$CROSS" KERNELRELEASE="$KR" -j"$JOBS" "$m"
	done
	# modules must land in the initramfs BEFORE the kernel is linked, or the
	# packed pair is stale in exactly the way that wastes an hour
	# Modul audio ikut image, bukan cuma numpang di /lib/modules ponsel:
	# dulu sempat hilang seluruhnya saat rootfs ditulis ulang.
	# `make modules` penuh, bukan satu per satu: modpost modul tunggal gagal
	# karena simbol antar modul audio (mtk_spk_set_type) tidak ada di
	# Module.symvers kalau pasangannya tidak ikut dibangun.
	make ARCH=arm64 CROSS_COMPILE="$CROSS" KERNELRELEASE="$KR" -j"$JOBS" modules
	mkdir -p "$INITRD/ko/audio"
	cp sound/soc/mediatek/common/snd-soc-mtk-common.ko \
	   sound/soc/codecs/snd-soc-mt6358.ko \
	   sound/soc/codecs/snd-soc-fs15xx.ko \
	   sound/soc/mediatek/mt6789/snd-soc-mt6789-afe.ko \
	   sound/soc/mediatek/mt6789/mt6789-mt6366.ko \
	   sound/soc/codecs/snd-soc-fs-amp-lib.ko \
	   sound/soc/codecs/snd-soc-fs210x.ko "$INITRD/ko/audio/"
	# Firmware amplifier (FourSemi FS1599) ikut image: tanpa ini amplifier
	# tidak mau keluar suara walau I2S dan pinmux sudah benar.
	mkdir -p "$INITRD/ko/firmware/foursemi"
	cp "$REPO/firmware/foursemi/fs1599.fsm" "$INITRD/ko/firmware/foursemi/"
	cp drivers/gpu/drm/panel/panel-s666ln-ft8057s.ko "$INITRD/ko/panel.ko"
	cp drivers/input/touchscreen/ft8057s-spi.ko "$INITRD/ko/touch.ko"
	cp drivers/spi/spi-mt65xx.ko "$INITRD/ko/spi-mt65xx.ko"
	# CONNSYS modules do NOT belong in the initramfs. /bin/wifi-up insmods
	# them during boot, and a wmt_drv without btif_drv/connadp/connfem next
	# to it wedges the CONNSYS probe; with panic=10 on the cmdline that is a
	# reset loop with no console at all, which reads exactly like a dead image.
	# They are shipped on the rootfs (/ko/connsys) and loaded once the shell
	# is up. See docs/kernel.md, "What must not go into the initramfs".
	if [ -d "$INITRD/ko/connsys" ] && [ -n "$(ls -A "$INITRD/ko/connsys" 2>/dev/null)" ]; then
		echo "refusing to build: $INITRD/ko/connsys is not empty" >&2
		exit 1
	fi
	rm -f arch/arm64/kernel/head.o vmlinux arch/arm64/boot/Image arch/arm64/boot/Image.gz
	make ARCH=arm64 CROSS_COMPILE="$CROSS" KERNELRELEASE="$KR" -j"$JOBS" Image.gz

	mkbootimg --header_version 4 --pagesize 4096 \
		--kernel arch/arm64/boot/Image.gz \
		--cmdline "console=tty0 console=ttyGS0 loglevel=7 rdinit=/init panic=10 softlockup_panic=1 hardlockup_panic=1 clk_ignore_unused pd_ignore_unused arm64.nomte vt.global_cursor_default=0" \
		--os_version 16.0.0 --os_patch_level 2026-11 \
		-o "$OUT/boot-s666ln.img"
	ls -l "$OUT/boot-s666ln.img"
	;;
*)
	echo "unknown target: $TARGET (dtbs|image|boot)" >&2
	exit 1
	;;
esac
