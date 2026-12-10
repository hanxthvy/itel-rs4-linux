# Mainline Linux on the itel RS4 (S666LN)

Running a close-to-mainline Linux kernel on the itel RS4, MediaTek Helio G99
Ultimate (MT6789U / MT8781), 6.56" 720x1612 panel.

**Status: it boots into a text console on the phone's own display**, with the
full kernel log printed from the first second and an interactive shell over USB.
Not a daily driver yet: no input device inside Linux, no WiFi/BT, no charger
driver, no camera, no suspend.

## Verified on the device

    kernel        Linux 7.3.3 + the MT6789 SoC patch series from the Q25 port
    boot chain    stock MediaTek LK, untouched; DTB linked into Image.gz,
                  flashed to boot_a, boot_b left stock as the way home
    display       mediatek-drm -> DSI0 -> FT8057S, fbcon on mediatekdrmfb,
                  720x1612, console 90x100, log visible from the first second
    cpu           8 cores up
    memory        6.8 GiB usable
    storage       sda / sdb / sdc (UFS), zram
    console       USB ACM gadget 1d6b:1d4b, interactive shell

Board identification, from adb on the stock ROM (non root):

    ro.board.platform  mt6789        ro.hardware        mt6789
    ro.product.board   k6993v1_64    vendor device      S666LN
    Display            720x1612, modes 60 / 90 / 120 Hz, 269.2 dpi -> 68x152 mm
    Slot               _a, flash.locked 0, verifiedbootstate orange
    DSI                lanes 4, RGB888, read out of the vendor panel module

## How it boots

The Zinwa Q25 port (<https://github.com/wolf109909/zinwa-q25-linux>) supplies
the MT6789 SoC patch series and the boot-chain trick: keep LK, link your own DTB
into `Image.gz`, patch `head.S` so the built-in DTB replaces the one LK passes,
so `chosen/bootargs`, memory and initrd are ours. Flash the result to `boot_a`
as an Android boot image v4, leave `vendor_boot` stock.

Board wiring comes from this device's own firmware (`originos.zip`:
super/boot/vendor_boot/dtbo), decoded with `dtc`. No kernel change is needed for
USB: the gadget lives entirely in the initramfs.

## The display is where the work is

The panel is `ft8057s_hdp_dsi_vdo_dpt_ctc_120hz_s666ln`. Its vendor module
carries the init sequence but not the timings, and no sibling panel's numbers
are close enough: with borrowed porches the screen shows text for a few seconds
and then tears or goes black, because the panel loses sync on the second frame.

The real timing is whatever LK left in the DSI controller. Read it before any
driver touches it, with an `early_initcall` peeker:

    DSI_VSA_NL  0x20  = 6        vertical counts, lines
    DSI_VBP_NL  0x24  = 28
    DSI_VFP_NL  0x28  = 2345
    DSI_VACT_NL 0x2c  = 1612
    DSI_HSA_WC  0x50  = 8        horizontal counts, BYTES ( /3 for RGB888 )
    DSI_HBP_WC  0x54  = 52
    DSI_HFP_WC  0x58  = 192

That is a **60 Hz** mode in an 808x3991 frame, not the 120 Hz the panel's name
advertises. Using those numbers is what turned a glitching screen into a sharp
console.

Two rules that cost a night:

- The panel driver must be a **module loaded from init**, never built-in. Built
  in, it probes before the SoC clock/power state settles and deadlocks: no USB,
  no preloader, only a stuck logo.
- **Never `rmmod` the panel driver to try another variant.** Unbinding disables
  the DSI, and because the LCM init table is disabled and the vendor board check
  takes the "not poweroff" branch, the panel is never re-initialised. It goes
  black and stays black. One boot per timing candidate.

If `fbdev` fails with `-12`, it is CMA twice over: `CONFIG_CMA` and
`CONFIG_DMA_CMA` must be on, and the `linux,cma` pool must sit inside the range
the display engine can address (`0xc0000000` here), not at the top of RAM.

## Layout

    devicetree/mt6789-itel-s666ln.dts   board dts, Q25's board layer replaced
    drivers/display/                    panel driver + extracted init tables
    tools/gen-from-q25.py               regenerate the board port from Q25
    tools/extract-lcm-init.py           rebuild a panel init table from a vendor .ko
    tools/check.py                      offline sanity checks
    tools/build-s666ln.sh               unpack, patch, build dtbs / image
    firmware-ref/                       vendor device trees decoded from the ROM

## Board facts taken from the vendor firmware

| Thing | Value |
| :-- | :-- |
| SoC | MT6789U, MT6366 PMIC (MT6358 compatible), UFS at 0x11270000 |
| Panel | FocalTech FT8057S, 720x1612, DSI video mode; alternate source TD4160 |
| Panel reset | GPIO 85, LCD bias ENP 55 / ENN 54, bias IC on I2C5 @0x3e |
| Touch | FocalTech FT8057S over SPI0, IRQ GPIO 9, reset GPIO 152 |
| Charger | SC8950/SGM41516D switch charger on I2C6 @0x6b, IRQ GPIO 4 |
| USB-C | RT1711 PD on I2C5 @0x4e, IRQ GPIO 69 |
| Fast charge | SC8548 divider on I2C9 @0x6a, HL7138 pump @0x5f, RFC adapter @0x1b |
| Audio | two FS15xx amps, I2C4 @0x34 and I2C7 @0x35 |
| Haptic | AWINIC on I2C0 @0x58, reset 155, IRQ 8 |
| NFC | PN544 on I2C3 @0x28, IRQ 1, enable 44, firmware 10 |
| Fingerprint | SPI1, IRQ 13, reset 6, power 65 (Transepos) |
| Keys | power through the PMIC, volume down through KPD (`hw-init-map[0] = 0x72`) |

Marked `disabled` in the dts because no mainline driver exists yet: touch,
charger, PD, both amps, haptic, NFC, gauge, keypad, fingerprint.

## Build

    xbps-install -Sy dtc cross-aarch64-linux-gnu
    git clone https://github.com/wolf109909/zinwa-q25-linux /tmp/q25
    Q25=/tmp/q25 ./tools/build-s666ln.sh dtbs     # -> mt6789-itel-s666ln.dtb
    Q25=/tmp/q25 ./tools/build-s666ln.sh image    # -> Image.gz + boot.img

`boot.img` goes to `boot_a` only.

## Next steps

1. Input: touch via the FT8057S on SPI0, or USB host mode for a keyboard.
2. Charger and USB-C, so the phone can survive a day.
3. CONNSYS WiFi/BT, out-of-tree forever
   (<https://github.com/mnnoee/mt6789-connectivity>).

## Credits

- Q25 mainline port by wolf109909, derived from ellyq's mtk_g99-mainline: the
  SoC patch series and the LK handoff trick are theirs.
- MediaTek DRM/DSI support in the upstream kernel.
- The pmOS wiki on MT6789 for the current limits of the platform.
