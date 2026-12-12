#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0
"""Derive the itel RS4 (S666LN) port from the source kernel tree.

Reads the SRC tree cloned from the SRC kernel tree and
rewrites only the board layer: root properties, simple-framebuffer size,
the DSI panel node, the I2C/SPI device map, and the panel driver header.

    SRC=<path to kernel-src clone> ./tools/gen-board-dts.py
"""
import glob
import os
import re
import sys

SRC = os.environ.get("SRC", "/root/s666ln-work/kernel")
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

DTS_IN = sorted(glob.glob(os.path.join(SRC, "devicetree/mt8781-*.dts")))[0]
DTS_OUT = os.path.join(OUT, "devicetree/mt6789-itel-s666ln.dts")
PANEL_IN = os.path.join(SRC, "drivers/display/panel-q20-hd720-lcm-dsi-vdo.c")
PANEL_OUT = os.path.join(OUT, "drivers/display/panel-s666ln-ft8057s.c")
HDR_OUT = os.path.join(OUT, "drivers/display/include/panel-s666ln-ft8057s.h")
INIT = os.path.join(OUT, "drivers/display/include/s666ln-ft8057s-init.h")

HEADER = """// SPDX-License-Identifier: GPL-2.0
/*
 * Device Tree Source for the itel RS4 (S666LN)
 * MediaTek Helio G99 Ultimate (MT6789U / MT8781), 6.56" 720x1612 120 Hz
 *
 * Derived from the source board dts with the board
 * layer replaced by values read out of this device's vendor firmware
 * (boot.img / vendor_boot.img / dtbo.img of the S666LN ROM):
 *  - FocalTech FT8057S 720x1612 MIPI DSI video panel on &dsi0,
 *    reset GPIO 85, LCD bias ENP GPIO 55 / ENN GPIO 54
 *  - FocalTech FT8057S touch on SPI0, IRQ GPIO 9, reset GPIO 152
 *  - SC8950/SGM41516D switch charger on I2C6 @0x6b, RT1711 PD on I2C5 @0x4e
 *  - MT6366 PMIC (MT6358 compatible), UFS, MT6631 CONNSYS
 *
 * Status: draft.  Display, touch, charger and keypad nodes are marked
 * disabled until their drivers exist, see README.md.
 */
"""

FB_W, FB_H = 720, 1612

I2C_MAP = """/*
 * I2C / SPI device map, read from the vendor 5.10 devicetree of this device
 * (vendor_boot dtbo + board overlay).  Anything marked "disabled" has no
 * mainline driver yet, the node documents the wiring so it can be written.
 *
 *   i2c0 0x58 AWINIC haptic         i2c5 0x3e LCD bias IC, 0x4e RT1711 PD
 *   i2c3 0x28 NXP PN544 NFC         i2c6 0x6b SC8950/SGM41516D charger
 *   i2c4 0x34 FS15xx amp (main)     i2c7 0x35 FS15xx amp (second)
 *   i2c9 0x1b RFC adapter, 0x5f HL7138 pump, 0x6a SC8548 divider charger
 *   spi0 FocalTech FT8057S touch
 */
&i2c0 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\thaptic: haptic@58 {
\t\tcompatible = "awinic,aw8622x-haptic";
\t\treg = <0x58>;
\t\tinterrupts-extended = <&pio 8 IRQ_TYPE_EDGE_FALLING>;
\t\treset-gpios = <&pio 155 GPIO_ACTIVE_HIGH>;
\t\tstatus = "disabled";\t/* TODO: no mainline aw862xx driver */
\t};
};

&i2c3 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tnfc: nfc@28 {
\t\tcompatible = "nxp,pn544-i2c";
\t\treg = <0x28>;
\t\tinterrupt-parent = <&pio>;
\t\tinterrupts = <1 IRQ_TYPE_LEVEL_HIGH>;
\t\tenable-gpios = <&pio 44 GPIO_ACTIVE_HIGH>;
\t\tfirmware-gpios = <&pio 10 GPIO_ACTIVE_HIGH>;
\t\tstatus = "disabled";\t/* TODO: no mainline pn544 i2c driver */
\t};
};

&i2c4 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tamp_main: audio-codec@34 {
\t\tcompatible = "foursemi,fs15xx";
\t\treg = <0x34>;
\t\tstatus = "disabled";\t/* TODO: no mainline fs15xx driver */
\t};
};

&i2c5 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tlcd_bias: lcd-bias@3e {
\t\tcompatible = "mediatek,i2c_lcd_bias";
\t\treg = <0x3e>;
\t\tstatus = "disabled";\t/* TODO: bias IC behind the gate-IC driver */
\t};

\ttypec: usb-typec@4e {
\t\tcompatible = "richtek,rt1711h";
\t\treg = <0x4e>;
\t\tinterrupts-extended = <&pio 69 IRQ_TYPE_LEVEL_LOW>;
\t\twakeup-source;

\t\tconnector {
\t\t\tcompatible = "usb-c-connector";
\t\t\tlabel = "USB-C";
\t\t\tdata-role = "device";
\t\t\tpower-role = "sink";
\t\t\tsink-pdos = <PDO_FIXED(5000, 3000, PDO_FIXED_USB_COMM)>;
\t\t\top-sink-microwatt = <10000000>;

\t\t};
\t};
};

/* SGM41516D switch charger (SC8950 compatible register map) */
&i2c6 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tcharger: charger@6b {
\t\tcompatible = "southchip,sc8950";
\t\treg = <0x6b>;
\t\tinterrupts-extended = <&pio 4 IRQ_TYPE_EDGE_FALLING>;
\t\tstatus = "disabled";\t/* TODO: no mainline sc8950 driver */
\t};
};

&i2c7 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tamp_second: audio-codec@35 {
\t\tcompatible = "foursemi,fs15xx";
\t\treg = <0x35>;
\t\tstatus = "disabled";\t/* TODO: no mainline fs15xx driver */
\t};
};

&i2c9 {
\tclock-frequency = <400000>;
\tstatus = "okay";

\tsc8548: charger@6a {
\t\tcompatible = "southchip,sc8548";
\t\treg = <0x6a>;
\t\tstatus = "disabled";\t/* TODO: divider charger */
\t};

\thl7138: charge-pump@5f {
\t\tcompatible = "halo,hl7138";
\t\treg = <0x5f>;
\t\tstatus = "disabled";\t/* TODO: charge pump */
\t};

\trfc_ta: rfc-adapter@1b {
\t\tcompatible = "richtek,rfc-ta";
\t\treg = <0x1b>;
\t\tstatus = "disabled";
\t};
};

/* FT8057S touch: the vendor DT does not describe the SPI0 pinmux, so the bus
 * stays disabled until those pins are read back from the device. */
&spi0 {
\t#address-cells = <1>;
\t#size-cells = <0>;
\tstatus = "disabled";

\ttouchscreen@0 {
\t\tcompatible = "focaltech,ft8057s";
\t\treg = <0>;
\t\tspi-max-frequency = <25000000>;
\t\tinterrupt-parent = <&pio>;
\t\tinterrupts = <9 IRQ_TYPE_EDGE_FALLING>;
\t\treset-gpios = <&pio 152 GPIO_ACTIVE_HIGH>;
\t\tpanel = <&panel>;
\t\tpinctrl-names = "default";
\t\tpinctrl-0 = <&ctp_pins_eint_as_int &ctp_pins_rst_output1>;
\t};
};

"""

DSI_NODE = """&dsi0 {
\tstatus = "okay";
\t#address-cells = <1>;
\t#size-cells = <0>;

\tpanel: panel@0 {
\t\tcompatible = "itel,s666ln-ft8057s";
\t\treg = <0>;
\t\treset-gpios = <&pio 85 GPIO_ACTIVE_HIGH>;
\t\t/* LCD bias: ENP then ENN, driven as one rail by the driver */
\t\tavdd-gpios = <&pio 55 GPIO_ACTIVE_HIGH>;
\t\tbias-neg-gpios = <&pio 54 GPIO_ACTIVE_HIGH>;
\t\t/* no backlight link: the vendor bias IC on I2C5 has no mainline
\t\t * driver, and a phandle to a disabled node makes the panel probe
\t\t * defer forever.  LK leaves the bias rail on. */
\t\tboard_name = "s666ln";

\t\tport {
\t\t\tpanel_in1: endpoint {
\t\t\t\tremote-endpoint = <&dsi_out>;
\t\t\t};
\t\t};
\t};

\tports {
\t\tport {
\t\t\tdsi_out: endpoint {
\t\t\t\tremote-endpoint = <&panel_in1>;
\t\t\t};
\t\t};
\t};
};

"""


def cut(src, start_marker, end_marker, replacement=""):
    """Replace src[start_marker .. end_marker) with replacement."""
    a = src.index(start_marker)
    b = src.index(end_marker, a)
    return src[:a] + replacement + src[b:]


def cleanup(src):
    # The DRM fbdev emulation allocates its scanout buffer from CMA, and the
    # SRC tree has no linux,cma node, so mediatek-drm fails with -ENOMEM
    # ("fbdev: Failed to setup emulation").  64 MB is plenty for 720x1612x4.
    if 'linux,cma' not in src:
        src = src.replace("\treserved-memory {\n\t\t#address-cells = <2>;\n\t\t#size-cells = <2>;\n\t\tranges;\n",
                          "\treserved-memory {\n\t\t#address-cells = <2>;\n\t\t#size-cells = <2>;\n\t\tranges;\n\n"
                          "\t\tlinux,cma {\n"
                          "\t\t\tcompatible = \"shared-dma-pool\";\n"
                          "\t\t\treusable;\n"
                          "\t\t\t/* below 4 GB: the display engine cannot address\n"
                          "\t\t\t * the top of this board's 8 GB DRAM, and CMA\n"
                          "\t\t\t * placed there breaks drm_gem_dma (-ENOMEM). */\n"
                          "\t\t\treg = <0 0xc0000000 0 0x4000000>;\n"
                          "\t\t\tsize = <0 0x4000000>;\n"
                          "\t\t\talignment = <0 0x100000>;\n"
                          "\t\t\tlinux,cma-default;\n"
                          "\t\t};\n", 1)

    # Memory: 8 GB variant, same MTK layout as the SRC (kernel starts 1 GB up).
    src = re.sub(r"\tmemory@40000000 \{\n\t\tdevice_type = \"memory\";\n\t\treg = <0 0x40000000 3 0x00000000>;\n",
                 "\t/* 8 GB board: LK maps DRAM from 0x40000000, 7 GB usable.\n"
                 "\t * TODO: confirm against /proc/iomem once the kernel boots. */\n"
                 "\tmemory@40000000 {\n"
                 "\t\tdevice_type = \"memory\";\n"
                 "\t\treg = <0 0x40000000 1 0xC0000000>;\n", src)
    # No LK initrd: the bring-up kernel carries its own initramfs, so the
    # SRC addresses below would only point at garbage on this device.
    src = re.sub(r"\t\tlinux,initrd-start = .*\n\t\tlinux,initrd-end = .*\n", "", src)

    """Drop the SRC-only board bits (keyboard MCU, RGB LEDs, keyboard keys)."""
    src = src.replace(" * PSCI CPU idle states (values from the stock q20_v12_factory DT). Only the",
                      " * PSCI CPU idle states (values from the S666LN vendor DT). Only the")

    # Fuel gauge: the driver is SRC specific (sense resistor + CAR tune + OCV).
    src = cut(src, "\t/*\n\t * MT6366 FGADC", "\t/* SoC AUXADC",
              "\t/*\n"
              "\t * Battery gauge: the S666LN vendor DT keeps the MT6366 FGADC\n"
              "\t * coulomb counter inside the PMIC, same block as the SRC.\n"
              "\t * Vendor mtk_gauge values for this board: R_FG_VALUE = 5 mOhm,\n"
              "\t * CAR_TUNE_VALUE = 100 x10 per mille. The SRC driver reads them\n"
              "\t * as properties, so the numbers are known; what is missing is the\n"
              "\t * battery OCV table for this cell.\n"
              "\t */\n"
              "\tfuel_gauge: fuel-gauge {\n"
              "\t\tcompatible = \"itel,s666ln-mt6358-gauge\";\n"
              "\t\tmediatek,pmic = <&pmic>;\n"
              "\t\tmonitored-battery = <&battery>;\n"
              "\t\tio-channels = <&pmic_adc MT6358_AUXADC_BATADC>;\n"
              "\t\tio-channel-names = \"vbat\";\n"
              "\t\titel,s666ln-fg-rsense-micro-ohms = <5000>;\n"
              "\t\titel,s666ln-fg-car-tune-permille = <1000>;\n"
              "\t\tstatus = \"disabled\";\t/* TODO: OCV table for this cell */\n"
              "\t};\n\n")

    # No RGB notification LEDs on the RS4 that we could confirm.
    src = cut(src, "\t/* Board RGB Notification LEDs */",
              "\t/* Volume Down GPIO key")

    # Volume keys: vendor DT only maps KEY_VOLUMEDOWN through the KPD block
    # (kp@10010000 hw-init-map[0]) plus the PMIC power key.  The SRC GPIO
    # numbers below belong to the SRC, so they must not be inherited.
    src = cut(src, "\t/* Volume Down GPIO key", "\t/* Board Keyboard",
              "\t/*\n"
              "\t * Keys: power key through the MT6366 PMIC keys block above,\n"
              "\t * volume down through KPD (kp@10010000, hw-init-map[0] = 0x72).\n"
              "\t * TODO: mainline has no driver for the MT6789 KPD block yet, and\n"
              "\t * volume up is not described anywhere in the vendor DT we have.\n"
              "\t */\n"
              "\tgpio-keys {\n"
              "\t\tstatus = \"disabled\";\n"
              "\t};\n\n")

    src = cut(src, "\t/* Board Keyboard & Optical Trackpad Power Sequencing",
              "};\n\n&pwrap {")
    return src


def patch_dts(src):
    src = re.sub(r"Zinwa [A-Z0-9]+", "Board", src)
    src = re.sub(r'\tcompatible = "[^"]*", "mediatek,mt8781"',
                 '\tcompatible = "board", "mediatek,mt8781"', src, count=1)
    src = re.sub(r"\A// SPDX-License-Identifier: GPL-2.0\n/\*.*?\*/\n", HEADER, src,
                 count=1, flags=re.S)
    src = src.replace('\tmodel = "Board";', '\tmodel = "itel RS4 (S666LN)";')
    src = src.replace(
        '\tcompatible = "board", "mediatek,mt8781", "mediatek,mt6789";',
        '\tcompatible = "itel,s666ln", "mediatek,mt6789";')

    # simple-framebuffer left on screen by the bootloader
    src = src.replace(
        "\t\t\treg = <0 0xff97c000 0 ((720 + 16) * 720 * 4)>;\n"
        "\t\t\twidth = <720>;\n"
        "\t\t\theight = <720>;\n",
        "\t\t\treg = <0 0xfb000000 0 (%d * %d * 4)>;\n"
        "\t\t\twidth = <%d>;\n"
        "\t\t\theight = <%d>;\n" % (FB_W, FB_H, FB_W, FB_H))
    src = src.replace(
        "\t\t\tstride = <((720 + 16) * 4)>;",
        "\t\t\tstride = <(%d * 4)>;" % FB_W)
    src = src.replace(
        "\t\tframebuffer_mem: framebuffer@ff97c000 {\n"
        "\t\t\treg = <0 0xff97c000 0 0x683000>;",
        "\t\t/* LK scans out of the display pool at 0xfb000000 (verified on the\n"
        "\t\t * device: /proc/iomem shows fb000000-feffffff reserved and the\n"
        "\t\t * pixels there are the boot logo). 720 x 1612 x 4, stride 2880. */\n"
        "\t\tframebuffer_mem: framebuffer@fb000000 {\n"
        "\t\t\treg = <0 0xfb000000 0 0x470000>;")

    # USB: the SRC leaves this to the Type-C port controller, but our RT1711H
    # path did not drive the role change reliably and the gadget enumerated
    # with dead bulk endpoints (control only).  Force the controller into
    # peripheral mode so MUSB initialises its endpoints as a device.
    src = cut(src, "&usb2 {", "&u2phy {", """&usb2 {
	status = "okay";
	dr_mode = "peripheral";
	maximum-speed = "high-speed";
};

""")

    # panel node
    start = src.index("&dsi0 {")
    end = src.index("\n};\n", start) + len("\n};\n")
    src = src[:start] + DSI_NODE + src[end:]

    # peripheral map: everything from the I2C1 note to the &pio block
    start = src.index("/*\n * I2C1 / I2C9:")
    end = src.index("&pio {")
    src = src[:start] + I2C_MAP + src[end:]
    return cleanup(src)


def patch_panel(src, init):
    src = src.replace('#include "include/panel-q20-hd720-lcm-dsi-vdo.h"',
                      '#include "include/panel-s666ln-ft8057s.h"')
    src = src.replace('#define LCM_NAME "panel-q20_hd720_lcm_dsi_vdo"',
                      '#define LCM_NAME "panel-s666ln-ft8057s"')
    src = src.replace('{ .compatible = "mediatek,q20_panel_general,vdo", },',
                      '{ .compatible = "itel,s666ln-ft8057s", },')
    src = src.replace('{ .compatible = "mediatek,q20_panel_general,vdo", };',
                      '{ .compatible = "itel,s666ln-ft8057s", },')
    src = src.replace("\tdsi->lanes = 2;", "\tdsi->lanes = 4;")
    # SRC stretched HFP to 257 to hold 60 Hz on its 2-lane link; here the
    # porches come from the FT8057 family reference (720x1600 @120 Hz).
    src = src.replace("#define MODE_0_HFP_LINK\t\t257",
                      "#define MODE_0_HFP_LINK\t\tMODE_0_HFP")
    # SRC keys its power-off branch on board_name; ours matches the DT
    src = src.replace('#define HODAFONE_Q20_V12_BOARD_NAME "q20_v12"',
                      '#define HODAFONE_Q20_V12_BOARD_NAME "s666ln"')
    # drop the SRC init table and put the extracted S666LN one in its place
    start = src.index("static void lcm_panel_init")
    body = src.index("#if 0", start)
    stop = src.index("#endif", body) + len("#endif")
    src = src[:body] + init + src[stop:]
    return src


def main():
    dts = patch_dts(open(DTS_IN).read())
    os.makedirs(os.path.dirname(DTS_OUT), exist_ok=True)
    # This generator emits a board layer from the SRC template and knows nothing
    # about the edits made since (pinctrl groups, touch node, bootargs). Writing
    # it silently would undo them, which is exactly what happened once.
    if os.path.exists(DTS_OUT) and "--force" not in sys.argv:
        raise SystemExit("REFUSING to overwrite %s: it has hand edits. "
                         "Re-run with --force if you really mean to regenerate."
                         % DTS_OUT)
    open(DTS_OUT, "w").write(dts)

    init = open(INIT).read() if os.path.exists(INIT) else ""
    panel = patch_panel(open(PANEL_IN).read(), init)
    os.makedirs(os.path.dirname(PANEL_OUT), exist_ok=True)
    open(PANEL_OUT, "w").write(panel)

    hdr = open(os.path.join(SRC, "drivers/display/include/"
                                 "panel-q20-hd720-lcm-dsi-vdo.h")).read()
    hdr = hdr.replace("PANEL_Q20_HD720_LCM_DSI_VDO", "PANEL_S666LN_FT8057S")
    hdr = hdr.replace("#define FRAME_WIDTH                 720",
                      "#define FRAME_WIDTH                 720")
    hdr = hdr.replace("#define FRAME_HEIGHT                720",
                      "#define FRAME_HEIGHT                1612")
    hdr = hdr.replace("#define PHYSICAL_WIDTH              62000",
                      "#define PHYSICAL_WIDTH              68000")
    hdr = hdr.replace("#define PHYSICAL_HEIGHT             62000",
                      "#define PHYSICAL_HEIGHT             152000")
    hdr = hdr.replace("#define DATA_RATE                   652",
                      "#define DATA_RATE                   1140")
    hdr = hdr.replace("#define HSA                         50",
                      "#define HSA                         4")
    hdr = hdr.replace("#define HBP                         40",
                      "#define HBP                         20")
    hdr = hdr.replace("#define VSA                         5",
                      "#define VSA                         6")
    hdr = hdr.replace("#define VBP                         35",
                      "#define VBP                         28")
    hdr = hdr.replace("#define MODE_0_FPS                  60",
                      "#define MODE_0_FPS                  60")
    hdr = hdr.replace("#define MODE_0_VFP                  68",
                      "#define MODE_0_VFP                  2345")
    hdr = hdr.replace("#define MODE_0_HFP                  60",
                      "#define MODE_0_HFP                  64")
    open(HDR_OUT, "w").write(hdr)

    print("wrote %s\nwrote %s\nwrote %s" % (DTS_OUT, PANEL_OUT, HDR_OUT))


if __name__ == "__main__":
    sys.exit(main())
