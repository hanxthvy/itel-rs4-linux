# FT8057S SPI protocol (verified on device)

Framing (from vendor source `focaltech_spi.c`, confirmed by readback):

    tx: [addr, ctrl, len_hi, len_lo, 0, 0, 0, payload...]
    ctrl: 0x00 write, 0xA0 read (bit7 READ | bit5 DATA_CRC_EN)
    rx: 7 status bytes, payload at offset 7, then 2 CRC bytes

Rules that took hours to find:

- The chip ALWAYS runs with DATA_CRC_EN. Reading `len` bytes and not
  asking for the 2 CRC bytes makes every response look shifted by two
  bytes, which is why register reads appeared to be "a flat map with a
  one byte rotation". Always read `len + 2`.
- Success test: `(rx[3] & 0xA0) == 0`.
- CRC is CRC-CCITT/KERMIT: poly 0x8408 reversed, init 0xFFFF, stored
  little endian in the two bytes after the payload.
- Writes are framed the same way with ctrl 0x00; readback confirms they
  land (tested 0xa5).

Register use:

- boot ROM: reg 0x90 returns the chip id string "8057T"; every app
  register answers 0xEF until firmware is loaded into PRAM/DRAM.
- app: the 256 byte register window has a free running counter that
  shows up in reads 0x8c..0x93 (sliding view). Nothing else in the map
  changes on touch, with or without a finger held for 6 s.
- the touch report is a *command* read at addr 0x01, length 62 bytes
  (mode 2) or 15 bytes (mode 1), not a map read. Vendor parse:
  `n = buf[1] & 0x0f`, points from offset 2, 6 bytes each
  `[flag|xh, xl, id|yh, yl, pressure, area]`, flag 0/2 = down.
- our chip currently answers `90 ff ff ...` for that read no matter what,
  and the EINT (`mt-eint 9`, gpio199) never fires, so the report is never
  latched. Both are open issues.

Firmware file: `ft8057s_dpt_fw.bin` is 258048 bytes and contains several
images; the first (used) is header at 0x100 (pram 64396, dram 4196) and
images repeat at 0x15000 / 0x2a000.

## Breakthrough (last capture of the session)

With `rlen` at its default 32 and the poller on, the report read DOES answer
real data:

    90 00 41 98 03 91 00 00 ff ff ...

    buf[1] = 0x00        -> 0 points in the count nibble
    point at offset 2    -> flag 0x41>>6 = 1 (UP), x = 0x198 = 408,
                            y = 0x391 = 913

Earlier 62 byte reads always came back `90 ff ff ...`, so the length matters:
the chip evidently serves a different (15/32 byte) layout, not the 62 byte
"mode 2" one.

That read is an UP event with a count nibble of 0, which exposes a bug in my
parser: `ft_report()` gates every point on `i < n`, so a release point is
dropped and the input slots are never cleared. The vendor loop does not gate
on the count at all -- it walks the points, uses the id nibble to stop, and
lets the flag decide down/up. Fix that before anything else next session; it
is likely the whole remaining distance.

## Resolution (verified on device)

The whole thing came down to two things.

**Read the report 32 bytes long.** 62 bytes is the vendor's "mode 2" size and
the firmware answers `90 ff ff ...` for it. At 32 bytes the same command at
addr 0x01 returns a live point:

    90 01 81 98 04 36 2b 48 ...
      |  |  |  |  |  |  |  |__ pressure
      |  |  |  |  |  |  |_____ yl
      |  |  |  |  |  |________ id|yh
      |  |  |  |  |___________ xl
      |  |  |  |______________ flag|xh
      |  |  |_________________ (second point...)
      |  |____________________ count nibble
      |_______________________ status

**Do not gate the parse on the count.** A release is reported as a single
point with the count nibble at zero, so `i < n` drops every UP and the slots
stay down forever. Walk the points, stop on the id nibble, and let the flag
decide: 0 = down, 1 = up, 2 = contact.

Verified: three taps give tracking ids 0,1,2 with coordinates, pressure and
BTN_TOUCH cycling cleanly; a corner-to-corner drag on the 720x1612 panel gives
x 28..675, y 22..1579, so the firmware speaks panel pixels and the absolute
axes end at 719/1611 (the vendor's 5759x12895 display-coords only shrinks the
usable area).

The report arrives without any interrupt: the EINT (mt-eint 9) arms
intermittently and then stays silent, so the driver polls the report register
every 8 ms. `poll=0` restores the interrupt path.

Boot: the modules ship in the initramfs as `/ko/touch.ko` and /etc/rc.local
(nothing on this rootfs loads modules otherwise) insmods `spi-mt65xx` then
`touch` with no parameters at all - polling is the driver default now.
Verified after a cold boot: `ft8057s_spi` loaded, event1 present, backlight up,
three taps read as tracking ids 0/1/2 with coordinates and BTN_TOUCH cycling.

`/ko` on the rootfs wins over the copy inside the initramfs: boot/init merges
with `cp -an` on purpose, so a stale module packed into the image does not
come back to life after a rebuild. Drop a new .ko in /ko, reboot, done.

Flashing: boot_a can be written from the running system, no fastboot needed -
`dd if=boot.img of=/dev/disk/by-partlabel/boot_a bs=1M conv=fsync`. It is not
the mounted rootfs, so nothing in the live system is disturbed; the new image
takes effect at the next boot. Reaching fastboot from Linux does not work on
this unit: LK ignores a `boot-fastboot` command in /misc, and the TOPRGU
reboot-mode register (0x10007024, mask 0x0f) reads back unchanged after a
`devmem` write, so that path is write-protected. Keep a copy of the previous
boot_a before writing.
