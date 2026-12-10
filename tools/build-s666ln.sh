#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Build a Linux 7.3.x tree with MT6789 SoC support + the S666LN board dts.
#
#   Q25=/root/q25-work/q25 tools/build-s666ln.sh [dtbs]
#
# Default target is dtbs: it proves the devicetree compiles in-tree without
# spending 20 minutes on vmlinux.  Pass "image" for the full kernel.
set -euo pipefail

Q25=${Q25:-/root/q25-work/q25}
KSRC=${KSRC:-/root/q25-work/linux-7.3}
VER=${VER:-7.3.3}
TARBALL=${TARBALL:-/root/q25-work/linux-$VER.tar.xz}
REPO=$(cd "$(dirname "$0")/.." && pwd)
CROSS=${CROSS:-aarch64-linux-gnu-}
JOBS=${JOBS:-$(nproc)}
TARGET=${1:-dtbs}

[ -d "$Q25/patches" ] || { echo "no Q25 tree at $Q25" >&2; exit 1; }

if [ ! -d "$KSRC" ]; then
	mkdir -p "$(dirname "$KSRC")"
	tar -J -x -f "$TARBALL" -C "$(dirname "$KSRC")"
	mv "$(dirname "$KSRC")/linux-$VER" "$KSRC"

	cd "$KSRC"
	echo "== SoC series 0001-0023"
	for p in "$Q25"/patches/mt6789-soc/00{01..23}-*.patch; do
		patch -Np1 --quiet -i "$p"
	done

	echo "== board dts"
	cp "$REPO/devicetree/mt6789-itel-s666ln.dts" arch/arm64/boot/dts/mediatek/
	MK=arch/arm64/boot/dts/mediatek/Makefile
	grep -q mt6789-itel-s666ln "$MK" || \
		echo 'dtb-$(CONFIG_ARCH_MEDIATEK) += mt6789-itel-s666ln.dtb' >> "$MK"

	# Generic fixes from the Q25 series.  0024 (Q25 board), 0028, 0032
	# (Q25 printk/watchdog hooks) are deliberately skipped: they only make
	# sense together with the Q25 devicetree.
	echo "== generic fixes 0025-0035 (minus Q25-only)"
	for n in 0025 0026 0027 0029 0030 0031 0033 0034 0035; do
		p=$(ls "$Q25"/patches/mt6789-soc/$n-*.patch 2>/dev/null || true)
		[ -n "$p" ] || continue
		patch -Np1 --quiet -i "$p" || echo "  skipped $(basename "$p")"
	done

	cp "$Q25/cachyos/config-mt6789-mainline-7.3.aarch64" .config
	make ARCH=arm64 CROSS_COMPILE="$CROSS" olddefconfig >/dev/null
fi

cd "$KSRC"
if [ "$TARGET" = dtbs ]; then
	make ARCH=arm64 CROSS_COMPILE="$CROSS" -j"$JOBS" dtbs
	ls -l arch/arm64/boot/dts/mediatek/mt6789-itel-s666ln.dtb
else
	make ARCH=arm64 CROSS_COMPILE="$CROSS" -j"$JOBS" Image.gz modules
	ls -l arch/arm64/boot/Image.gz
fi
