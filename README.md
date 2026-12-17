# Mainline Linux on the itel RS4 (S666LN)

Close-to-mainline Linux on the itel RS4, MediaTek Helio G99 Ultimate
(MT6789U / MT8781), 6.56" 720x1612 panel. No Android, no container: Void
Linux boots natively from UFS and draws a sway desktop.

**Status: daily driver.** Display, touch, audio, WiFi, keys, volume + OSD,
battery/charger, on-screen keyboard and Hermes Agent all work on the device.
Bluetooth is not working yet (modules load, no hci0).

## Verified on the device

    kernel        Linux 7.3.3 + MT6789 SoC patch series (ported)
    boot chain    stock LK untouched; DTB linked into Image.gz, boot_a
                  flashed, boot_b left stock (way home)
    display       mediatek-drm -> DSI0 -> FT8057S, 720x1612
    gpu           Panfrost (Mali-G57 MC2), swayfx renders the desktop
    touch         FT8057S over SPI0, 3 evdev devices (ft8057s-touch + mouse)
    audio         AFE -> I2S3 -> FourSemi FS1599 amp (driver fs210x) -> speaker
    volume        miko-vol -> ADDA_DL_GAIN + OSD pill in mikobar
    keys          mt6779 keypad (vol up/down), PMIC power key via pwrkeyd
    wifi          CONNSYS MT6631, wlan0 + wpa_supplicant, DHCP
    battery       sgm41542 charger + PMIC fuel gauge, shown in the bar
    console       USB ACM gadget + NCM (usb0 10.15.x), SSH
    agent         Hermes Agent runs on the phone (service hermes)

Not ported: Bluetooth (CONN_INFRA domain never powered for BT), camera, NFC,
haptic, fingerprint, hardware video decode, suspend (screen off = backlight
off only), sensors.

## Layout

    devicetree/mt6789-itel-s666ln.dts   board dts (board layer replaced)
    drivers/audio/                      MT6789 AFE + machine driver (mt6789-mt6366)
    drivers/codecs/foursemi/            fs210x + fs-amp-lib + fs15xx (amp drivers)
    drivers/input/                      ft8057s-spi, mt6779-keypad
    drivers/display/                    panel driver + init tables
    drivers/drm/mtk_dsi.c               DSI patch
    drivers/connsys-mt6789-fixes.c      CONNSYS glue
    boot/                               rootfs files: init, wifi-up, miko-*,
                                        services, smoke-test, wmt-init
    desktop/                            sway config + quickshell bar
    firmware/foursemi/fs1599.fsm        amp firmware shipped with the image
    firmware-ref/                       vendor device trees decoded from the ROM
    tools/build-s666ln.sh               build dtbs / image / boot image
    tools/flash.sh                      flash boot_a + reboot + wait for ssh
    tools/push-audio.sh                 send a tone/file and play it on the phone
    notes/                              detail and traps, per subsystem

## Build and flash

    cd /root/projects/s666ln
    tools/build-s666ln.sh boot      # -> /root/s666ln-work/boot-s666ln.img
    tools/flash.sh                  # dd boot_a, reboot, wait for SSH

`boot` is the only target that produces something flashable: the DTB is
`.incbin`'d into `arch/arm64/kernel/head.S` and the initramfs is compiled into
the kernel (`CONFIG_INITRAMFS_SOURCE` is a directory). A bare `make Image.gz`
happily re-gzips the previous blob, and an edit to `init` or to the module
list only lands after `head.o`/`vmlinux` are rebuilt. `chosen/void,dtb` in the
dts is a marker to check the running tree against `/proc/device-tree`.

## Why an update cannot silently lose a driver

`tools/build-s666ln.sh` runs `sync_board` on every build: it copies every
board-owned driver from this repo into the kernel tree and re-adds the needed
Kconfig/Makefile entries (`ensure_audio_kconfig`). Nothing lives only on the
phone. Then `boot` packs the modules into the initramfs:

    /ko/panel.ko  /ko/touch.ko  /ko/spi-mt65xx.ko
    /ko/audio/      snd-soc-mtk-common, snd-soc-mt6358, snd-soc-fs15xx,
                    snd-soc-fs-amp-lib, snd-soc-fs210x, snd-soc-mt6789-afe,
                    mt6789-mt6366
    /ko/firmware/foursemi/fs1599.fsm
    /init  /void-init  /bin/wifi-up  /bin/wmt-init  /wpa_supplicant.conf

`boot/init` copies `/ko` onto the rootfs with `cp -a` (not `-an`), so the
image's modules always win over a stale copy on the rootfs.

CONNSYS modules are the one deliberate exception: they stay on the rootfs
(`/ko/connsys`) and are loaded by `/bin/wifi-up` after the shell is up. Packed
into the initramfs they wedge the CONNSYS probe and, with `panic=10`, turn the
board into a reset loop with no console. The build refuses to run when
`$INITRD/ko/connsys` is not empty.

Rootfs-side files (scripts in `/usr/local/bin`, `/etc/sv/*`, quickshell and
sway configs) live in this repo under `boot/` and `desktop/`. They survive a
kernel reflash; if the rootfs is rebuilt they are reinstalled from there.
`boot/smoke-test` runs on the phone and checks the essential stack (pinmux,
DAPM switch, playback node, WiFi, battery, sway, mikobar, services, agent).

## Audio (the path that took the longest)

Data path: AFE DL1 -> I2S3 -> amplifier `i2c4 0x34` (FourSemi FS1599, reports
DEVID 0x0001/0x000D) -> speaker. Vendor uses `mediatek,spk-i2s = <3 0>`.

Four independent things had to be right, each one alone kept it silent:

1. Route DPCM `{"I2S3", NULL, "DL1"}` and switch `I2S3_CH1 DL1_CH1` on, else
   I2S3 stays Off.
2. Pinmux: mainline pinctrl-mt6789 has no audio pin groups, so GPIO50/51/52 are
   written to `0x10005360` (value `0x00022244`) by `miko-audio-init`'s `amux()`.
   The DT `pinctrl-0` "off" state must NOT exist: AFE runtime-suspend applies
   it and drops the pins back to mode 0 a few minutes after boot.
3. The amplifier needs a dai_link: mainline has no `Speaker Codec` link, so the
   machine driver attaches the amp to `Hostless_ADDA_DL_I2S_OUT`, and fs210x is
   patched to start the chip itself (vendor start-up sequence).
4. fs210x fixes: detect FS1599, `REGCACHE_NONE` (with a cache all writes stay
   in memory and the chip is never programmed), `reset-gpios` ACTIVE_LOW on
   GPIO151 (ACTIVE_HIGH holds the chip in reset while I2C still answers).

Volume is the kcontrol `ADDA_DL_GAIN`. `miko-vol` changes it in 5% steps
(`flock`-locked, ignores failed reads), and writes the percentage to
`/run/miko-osd` for the OSD pill. `tools/push-audio.sh` sends a 60/240 Hz tone
to the phone and plays it, which is how the speaker was verified without ears
on the device.

Full detail: `notes/audio.md`.

## Display

The panel is `ft8057s_hdp_dsi_vdo_dpt_ctc_120hz_s666ln`. Its vendor module
carries the init sequence but not the timings; the real numbers are what LK
left in the DSI controller (60 Hz in an 808x3991 frame):

    DSI_VSA_NL 0x20 = 6     DSI_VBP_NL 0x24 = 28    DSI_VFP_NL 0x28 = 2345
    DSI_VACT_NL 0x2c = 1612 DSI_HSA_WC 0x50 = 8     DSI_HBP_WC 0x54 = 52
    DSI_HFP_WC 0x58 = 192

Two rules: the panel driver must be a module loaded from init (built-in it
deadlocks before USB), and never `rmmod` it (unbinding disables DSI and the
panel stays black until reboot). If `fbdev` fails with `-12`, it is CMA: the
`linux,cma` pool must sit inside the range the display engine can address
(`0xc0000000`), not at the top of RAM.

## Touch

FocalTech FT8057S on SPI0 (CS 31, CLK 30, MO 32, MI 33), IRQ GPIO 9, reset
GPIO 152 (ACTIVE_LOW), SPI mode 3 at 8 MHz. Protocol recovered from the vendor
module: 7-byte header `[reg][0][len BE 2 bytes][0 0 0]` then payload, read
data lands at offset 7 of the rx buffer. `drivers/input/ft8057s-spi.c` decodes
the report frames; `smoke-test` checks the device is not held in reset and no
stray `gpioset` process holds the pin.

## Wi-Fi (MT6631 / CONNSYS)

Out-of-tree MediaTek modules, built in-tree: `wmt_drv`, `wmt_chrdev_wifi`,
`connfem`, `connadp`, `btif_drv`, `bt_drv_connac1x`, `wlan_drv_gen4m_6789`,
plus `wmt_ccci_stub` (stand-in for the modem ECCCI memory window) and
`conninfra`.

Load order is scripted in `boot/wifi-up`: `wmt_ccci_stub`, `btif_drv`,
`connadp`, `connfem`, then `wmt_drv` (the core imports symbols from those),
then `wmt_chrdev_wifi`, `bt_drv_connac1x`; `wmt-init --no-wifi` powers the chip,
`wlan_drv_gen4m_6789` is loaded after power-on (udev autoload must be
blacklisted), then `wmt-init --wifi-only` does NVRAM + enable. Association
needs `wpa_supplicant -Dnl80211` (wext scans but never connects).

The one value that cost a day: `emi-addr = <0x7d000000>` (this board), not
`0x7e000000` (mt8781 heritage) - the ROM patch was being written 16 MB outside
the shared window.

## Recovery without the key combo

A mainline image in `boot_a` breaks Power+VolumeDown recovery (LK needs an
Android boot image to enter it). `fboot` writes the reboot mode through
TOPRGU+0x24 (`syscon-reboot-mode`):

    fboot            # fastboot
    fboot recovery   # recovery

## Rootfs, cmdline, networking

- Rootfs lives on `cache` (`/dev/sdc64`), Void Linux (glibc, runit, xbps);
  `userdata` is FBE-encrypted and unreadable. `switch_root` needs a bind mount
  on the target or PID 1 dies: see `boot/init`.
- LK sets `/chosen/bootargs` itself, so the cmdline inside `boot.img` is
  ignored; quiet console is set from `/bin/wifi-up` instead.
- USB carries ACM (shell) and NCM (`usb0`), host side `tools/usb-net-host.sh`.

## Credits

- Q25 mainline port by wolf109909, derived from ellyq's mtk_g99-mainline: the
  SoC patch series and the LK handoff trick are theirs.
- MediaTek DRM/DSI support upstream; pmOS wiki on MT6789 for platform limits.
