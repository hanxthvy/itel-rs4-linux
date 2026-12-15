# Mainline Linux on the itel RS4 (S666LN)
 
Running a close-to-mainline Linux kernel on the itel RS4, MediaTek Helio G99
Ultimate (MT6789U / MT8781), 6.56" 720x1612 panel.

**Status: it boots into a text console on the phone's own display**, with the
full kernel log printed from the first second and an interactive shell over USB.
Not a daily driver yet: no input device inside Linux, no WiFi/BT, no charger
driver, no camera, no suspend.

## Verified on the device

    kernel        Linux 7.3.3 + the MT6789 SoC patch series (ported)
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

Two things about the packaging that look like nothing and then eat a whole
evening:

- The DTB reaches the kernel through `.incbin` in `arch/arm64/kernel/head.S`,
  so a devicetree edit only takes effect when `head.o` is rebuilt. A plain
  `make Image.gz` happily re-gzips the previous blob and the running tree stays
  the old one, which reads exactly like "the bootloader is passing its own DT".
  `tools/build-s666ln.sh` now declares that dependency, and
  `chosen/void,dtb` in the dts is a marker to check the result against
  `/proc/device-tree`. The stock boot image carries `dtb_size 0` because all of
  it is inside the kernel.
- `CONFIG_INITRAMFS_SOURCE` points at a directory, so the initramfs is compiled
  into the kernel as well: adding a module or editing `init` needs a kernel
  rebuild, not another `mkbootimg`.

Consequence for modules: a `.ko` and the kernel are a pair. A stale module on a
persistent root fails quietly, as `unknown parameter 'reports' ignored` or an
`unknown symbol`, never as a visible load error. `boot/init` merges the
initramfs `/ko` onto the rootfs on every boot so that cannot happen again.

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

    devicetree/mt6789-itel-s666ln.dts   board dts, board layer replaced
    drivers/display/                    panel driver + extracted init tables
    tools/gen-board-dts.py               regenerate the board port from the source tree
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
    git clone https://github.com/wolf109909/zinwa-q25-linux /tmp/kernel-src
    SRC=/tmp/kernel-src ./tools/build-s666ln.sh dtbs     # -> mt6789-itel-s666ln.dtb
    SRC=/tmp/kernel-src ./tools/build-s666ln.sh image    # -> Image.gz + boot.img

`boot.img` goes to `boot_a` only.

## Getting back out, without the key combo

A mainline image in `boot_a` breaks the Power + Volume Down path: LK wants a
boot image it recognises (ramdisk, AVB) to enter recovery, so the combo ends up
booting this kernel again. The way out has to come from inside Linux.

TOPRGU doubles as `syscon-reboot-mode` (offset 0x24, mask 0x0f), exactly like
the stock DT: `mode-bootloader = 0x03`, `mode-recovery = 0x02`. So the reboot
reason string becomes a register value LK reads on the next boot. `fboot` is a
static helper that calls the restart syscall with that reason:

    fboot            # fastboot
    fboot recovery   # recovery

Written to TOPRGU+0x24 by the kernel, so it is not affected by `/dev/mem`
refusing MMIO to TOPRGU.

## Charger

The board has an SC8950/SGM41516D switch charger on I2C6 @0x6b with its IRQ on
GPIO 4. It is register-compatible with the BQ2419x family, so the mainline
`sgm41542` driver drives it; the node keeps `monitored-battery = <&battery>`
against the OCV table already in the dts.

## Touch

FocalTech FT8057S on SPI0 (CS GPIO31, CLK GPIO30, MO GPIO32, MI GPIO33), IRQ
GPIO 9, reset GPIO 152, 8 MHz. The vendor module is a full driver, so the
protocol was recovered from its disassembly rather than guessed: every transfer
is a 7 byte header

    [0] reg   [1] 0   [2:4] length BE   [4:7] 0     then payload

and a read clocks the payload back in the same transfer, landing at offset 7 of
the rx buffer.

The all-zero reads had nothing to do with the protocol: the reset line is
`ACTIVE_LOW`, so `GPIOD_OUT_LOW` *released* it and the IC sat in reset through
every probe. With the polarity fixed the chip answers on **SPI mode 3 at
8 MHz** (modes 0-2 return zeros or garbage), and `reg 0x90` returns the chip
information, ASCII `8057T`. `reg 0x00`, the report register, still returns 0xEF
and the INT line stays high even while the screen is touched, which points at a
flashless part that has only its ROM: it answers the identity command and has
nothing to report until firmware is loaded.

That is where it stands. The driver keeps the register probe, the work-mode
write and a raw frame dumper (`reg= len= mode= speed= poll= reports= rreg=
rlen=`), so the report format can be read off the hardware instead of guessed.
Module parameters exist precisely so this does not need a rebuild each time.

## Wi-Fi (MT6631 / CONNSYS)

Ported from the out-of-tree MediaTek modules, built in-tree against
this kernel: `wmt_drv`, `wmt_chrdev_wifi`, `connfem`, `connadp`, `btif_drv`,
`bt_drv_connac1x`, `wlan_drv_gen4m_6789`. The build needs `_HIF_AXI` (not SDIO),
`CONFIG_MTK_COMBO_WIFI_HIF=axi`, and the vendor headers' own include order;
`boot/wifi-up` loads them in dependency order.

The stack expects the modem driver (ECCCI) to own the shared-memory window it
uses for firmware download. Modem support is not ported, so `wmt_ccci_stub.c`
provides that one symbol and reports no memory rather than dragging the whole
modem stack in. Wi-Fi bring-up therefore needs checking on hardware: if the
firmware download fails, that stub is the first place to look.

`void-net` (menu: status, scan, connect, dhcp, ping) drives it with
wpa_supplicant over wext, since gen4m is a full-MAC driver with no cfg80211.

Load order is not the obvious one and is scripted in `boot/wifi-up` and
`tools/wifi-reload.sh`: `wmt_ccci_stub`, `btif_drv`, `connadp`, `connfem`, and
only then `wmt_drv` — the "core" imports symbols from `btif_drv` and `connadp`,
so loading it first produces a wall of `Unknown symbol` on the console and
nothing else. After `wmt_drv` come `wmt_chrdev_wifi`, `bt_drv_connac1x` and
`wlan_drv_gen4m_6789`. The driver probes, maps the CSR block
at 0x18000000, picks up `wifi@bf000000` and registers its WMT callback — but
powering the chip on with a bare `echo 1 > /dev/wmtWifi` fails with
`Queue is NULL, name: wmtd_worker_thread`: CONNSYS is not a device you poke with
one write, it needs the userspace sequence Android runs as wmt_loader +
wmt_launcher. `boot/wmt-init.c` (ported, built static into
`/bin/wmt-init`) does it in three stages: `/dev/wmtdetect` ioctls for hardware
init and module probe, `/dev/stpwmt` for the chip config and the power-on, then
`/dev/wmtWifi` for the NVRAM blob and the final enable.

Where the modules live matters as much as the order: they belong on the rootfs
(`/ko/connsys`), never inside the initramfs. `void-init` starts `/bin/wifi-up` in
the background, so a `wmt_drv.ko` packed into the image without
`btif_drv`/`connadp`/`connfem` beside it wedges the CONNSYS probe before the
console is up, and `panic=10` on the cmdline turns that into an endless reset at
the vendor splash — indistinguishable from a dead boot image, on a bootloader
that is perfectly fine. `tools/build-s666ln.sh` refuses to build if
`rootfs/initramfs/ko/connsys` is not empty.

With that, the bring-up gets much further than before: the A-die answers
(`0x6631`), the ROM patch downloads (`soc2_2_ram_mcu_1d_1_hdr.bin`), and the
CONNSYS MCU is visibly running (its PC moves in `consys_poll_cpupcr_dump`).

The reason it then stalled was the EMI window address, not the sequence. The DT
carried `emi-addr = <0x7e000000>`, which is mt8781 (Q25) heritage. This board's
window is `0x7d000000`: the Android `mblock` table still readable in the `expdb`
partition says `mblock-R[32].start: 0x7d000000, size: 0x500000, name:
consys_emi_reserved`. Every write meant for the ROM patch was landing 16 MB
outside the window and being dropped, which is why the patches read back zero and
the MCU never reached idle. With `emi-addr = <0x7d000000>` all three images read
back what was written, `HW version id 0x6789` is reported, and `SW Rst` succeeds.

Two more things had to be true, and both are cheap once seen:

- `wlan_drv_gen4m_6789` must be loaded **after** CONNSYS power-on and **before**
  the WiFi enable. It probes the CONNSYS registers on insmod, so udev autoloading
  it from the `18000000.wifi` platform device fails with `wlanProbe reason:3`
  (`BUS_SET_IRQ_FAIL`) because the chip is still off, and a probe that fails
  leaves the HAL in a state where the next `wlanAdapterStart` dies at
  `RAM_CODE_DOWNLOAD_FAIL`. `boot/etc/modprobe.d/blacklist-connsys.conf` keeps
  udev out of it; `/bin/wmt-init --no-wifi` then powers the chip, `gen4m` goes
  in, and `/bin/wmt-init --wifi-only` does NVRAM + enable.
- Association needs `wpa_supplicant -Dnl80211`. wext scans happily and then sits
  at "Not connected" forever.

With both, the chip reports `wlanProbe: probe success, feature set: 0x8488141a`,
`Enabled Wi-Fi (/dev/wmtWifi '1'): 1`, `wlan0` comes up with its real MAC, joins
the AP and gets a DHCP lease. `boot/stpbt-test.c` sends a single HCI_Reset over
`/dev/stpbt` and is what proved the shared WMT core, MCU, A-die and DCXO were
fine all along — the fault was only ever in the WiFi path.

## Persistent root, and where it lives

Android's `userdata` is FBE-encrypted on this device: the f2fs superblock is not
readable, so the obvious place to keep a rootfs is not available. The `cache`
partition (`/dev/sdc64`, ext4, 250 MB) is public, so that is where the rootfs
goes:

    apk add --root /mnt/void --initdb --allow-untrusted \
        --repository http://dl-cdn.alpinelinux.org/alpine/v3.25/main \
        --repository http://dl-cdn.alpinelinux.org/alpine/v3.25/community \
        alpine-base

then copy `/ko`, the helper scripts and `void-init` to `/sbin/init`. Init in the
initramfs mounts the partition and hands over:

    mount --bind /mnt/void /mnt/void     # switch_root needs a mountpoint
    mount --move /dev /mnt/void/dev
    mount --move /proc /mnt/void/proc
    mount --move /sys /mnt/void/sys
    exec switch_root /mnt/void /sbin/init

**`switch_root` without the bind mount kills init.** It refuses a directory that
is not itself a mountpoint, `exec` replaces PID 1 anyway, PID 1 exits and the
kernel panics with `Attempted to kill init! exitcode=0x00000100`. Every step is
guarded: if the mount or the handover fails, init falls through to the initramfs
shell instead of leaving no console.

Verified across a reboot: `df /` shows `/dev/sdc64`, `apk add nano` survives.

## Networking

The USB port carries NCM as well as ACM, so the phone has real internet over the
cable: `usb0` is `10.15.19.82`, the host runs `tools/usb-net-host.sh` (address
plus masquerade) and serves 10.15.19.1. NCM must be linked **before** the gadget
is bound to a UDC, so it belongs in init, not in a shell command: doing it by
hand takes down the console that issued it.

With that up, `apk` works with 28k packages directly from Alpine's CDN, and
`tools/push2.py` can move files over the console when there is no network.

## Next steps

1. Decode the FT8057S report frames into real ABS_X/ABS_Y input events.
2. USB-C role switch (RT1711 PD), so the port can do more than gadget mode.
3. CONNSYS WiFi/BT, out-of-tree forever
   (<https://github.com/mnnoee/mt6789-connectivity>).

## Credits

- Q25 mainline port by wolf109909, derived from ellyq's mtk_g99-mainline: the
  SoC patch series and the LK handoff trick are theirs.
- MediaTek DRM/DSI support in the upstream kernel.
- The pmOS wiki on MT6789 for the current limits of the platform.

## Status

Boots Void Linux natively from the internal UFS (no Android, no container):
8 cores, 6.6 GB RAM, WiFi, Bluetooth bring-up, DSI panel with backlight, power
key, and the FT8057S touchscreen (polled, no interrupt). Panfrost drives the
Mali-G57 MC2, so `swayfx` renders the laptop rice on the panel in landscape, with a
quickshell bar, an on-demand on-screen keyboard and `alacritty` - see
`notes/desktop-sway.md`.

What is still missing: hardware video decode, audio, rotation, sensors.
