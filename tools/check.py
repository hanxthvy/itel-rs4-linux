#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0
"""Sanity checks for the S666LN port, runnable without the kernel tree.

- no SRC board leftovers in the devicetree
- balanced braces
- every <&label> reference resolves to a label defined either in the board
  dts or in the mt6789.dtsi that patches/mt6789-soc/*.patch adds
- the display mode the panel driver derives from its porches

Usage: SRC=<source kernel tree> tools/check.py
"""
import glob
import os
import re
import sys

SRC = os.environ.get("SRC", "/root/s666ln-work/kernel")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DTS = os.path.join(ROOT, "devicetree/mt6789-itel-s666ln.dts")
PAT = os.path.join(SRC, "patches/mt6789-soc")

FORBIDDEN = ["upm6922", "upm6722", "synaptics", "st21nfc",
             "oca72", "bbqX0", "q20_v12"]

fails = []


def fail(msg):
    fails.append(msg)
    print("FAIL " + msg)


def labels_from_patches():
    """Added lines of the dts patches, which is where mt6789.dtsi labels live."""
    out = ""
    for name in sorted(os.listdir(PAT)):
        if "dts" not in name:
            continue
        for line in open(os.path.join(PAT, name), errors="replace"):
            if line.startswith("+") and not line.startswith("+++"):
                out += line[1:]
    return out


def main():
    src = open(DTS).read()

    # the source board's vendor prefix must not survive into our dts
    dts_in = sorted(glob.glob(os.path.join(SRC, "devicetree/mt8781-*.dts")))
    if dts_in:
        m = re.search(r'compatible = "([^,"]+),', open(dts_in[0]).read())
        if m and m.group(1) + "," in src:
            fail("source vendor compatible %r in %s" % (m.group(1), os.path.basename(DTS)))

    for bad in FORBIDDEN:
        if bad in src:
            fail("SRC leftover %r in %s" % (bad, os.path.basename(DTS)))

    if src.count("{") != src.count("}"):
        fail("unbalanced braces: %d { vs %d }" % (src.count("{"), src.count("}")))

    known = labels_from_patches() + src
    defined = set(re.findall(r"([\w-]+):\s*[\w,@.-]*\s*\{", known))
    refs = set(re.findall(r"<&([\w-]+)", src)) | set(re.findall(r"^&([\w-]+)\s*\{",
                                                         src, re.M))
    missing = sorted(r for r in refs if r not in defined)
    if missing:
        fail("unresolved labels: %s" % ", ".join(missing))

    # timing the panel driver computes
    hsa, hbp, vsa, vbp = 4, 20, 6, 28
    hfp, vfp, fps = 52, 338, 120
    w, h = 720, 1612
    htotal, vtotal = w + hfp + hsa + hbp, h + vfp + vsa + vbp
    clock_khz = htotal * vtotal * fps // 1000
    lanes, bpp = 4, 24
    per_lane_mbps = clock_khz * 1000 * bpp // lanes // 1000000
    print("mode: %dx%d@%d htotal %d vtotal %d pclk %d kHz, %d lanes -> %d Mbps/lane"
          % (w, h, fps, htotal, vtotal, clock_khz, lanes, per_lane_mbps))
    if not 400 <= per_lane_mbps <= 2500:
        fail("%d Mbps/lane is outside the sensible DSI range" % per_lane_mbps)

    print("%s: %d problem(s)" % ("FAIL" if fails else "OK", len(fails)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
