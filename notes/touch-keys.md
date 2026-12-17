# Touch, keypad, tombol power, volume

## Touch: FT8057S di SPI0

Hardware: CS GPIO31, CLK GPIO30, MO GPIO32, MI GPIO33, IRQ GPIO 9, reset GPIO152
(ACTIVE_LOW), 8 MHz, **SPI mode 3**.

Protokol (dari modul vendor `focaltech_spi.c`, terbukti di device):

    tx: [addr, ctrl, len_hi, len_lo, 0, 0, 0, payload...]
    ctrl: 0x00 write, 0xA0 read
    rx: 7 byte status, payload di offset 7, lalu 2 byte CRC

Jebakan:
- Chip SELALU memakai DATA_CRC_EN: baca `len + 2` byte. Kalau tidak, semua
  respons bergeser 2 byte ("peta register dengan rotasi satu byte").
- sukses: `(rx[3] & 0xA0) == 0`
- CRC-CCITT/KERMIT: poly 0x8408 (reversed), init 0xFFFF, little endian
- reset line ACTIVE_LOW: `GPIOD_OUT_LOW` justru menahan chip di reset (semua
  baca 0x00). Dengan polaritas benar, `reg 0x90` = "8057T".
- jangan `gpioset` GPIO152: driver gagal probe `-EBUSY` dan touch mati sampai
  `pkill gpioset; echo spi0.0 > /sys/bus/spi/drivers/ft8057s-spi/bind`.
  `smoke-test` memeriksa hal ini.

Laporan sentuh dibaca sebagai *command* di addr 0x01 (bukan map read), panjang
32 byte cukup: `buf[1] & 0x0f` = jumlah titik, titik mulai offset 2, tiap 6 byte
`[flag|xh, xl, id|yh, yl, pressure, area]`, flag 0/2 = turun. Parser tidak boleh
men-gate titik pada jumlah (event UP datang dengan count 0 tapi tetap membawa
koordinat rilis).

Driver: `drivers/input/ft8057s-spi.c` (dimodul `ko/touch.ko`). Touch muncul
sebagai 3 event device (touch + pointer hasil `touchresize`/`touchmove`).

## Keypad volume

`mt6779-keypad` (driver di `drivers/input/mt6779-keypad.c`), DT:

    linux,keymap = <0x00000072 0x00010073>;   # col0 = KEY_VOLUMEDOWN, col1 = KEY_VOLUMEUP

`miko-keys` (`boot/miko-keys.c`, service runit `miko-keys`) membaca
`/dev/input/event2` langsung (tombol tidak pernah sampai ke bindsym sway) dan
memanggil `/usr/local/bin/miko-vol up|down|mute`.

`miko-vol`: baca persen `ADDA_DL_GAIN`, +/- 5%, `flock`, tulis
`/var/lib/miko-vol` dan `/run/miko-osd` (OSD pill di mikobar). Baca `amixer`
yang gagal = diam (jangan dianggap 0), `mute` menyimpan nilai sebelumnya di
`/var/lib/miko-prev`.

## Tombol power dan backlight

Backlight lewat DCS `0x51` dari panel driver sendiri:
`/sys/class/backlight/ft8057s-backlight` (max 4095). `pwrkeyd` mendengar
`KEY_POWER` di `/dev/input/event0` dan toggle brightness 0 / max.

- `echo mem > /sys/power/state` HANG (jangan dicoba): suspend belum ada.
- `/sys/class/graphics/fb0/blank = 4` mematikan panel sampai reboot.
- PWM `disp_pwm` dan PWM AP tidak berpengaruh; backlight bukan ISINK PMIC.
- `mtk_dsi.c` dipatch: IRQ DSI MT6789 tidak pernah naik, jadi tiap DCS saat
  streaming gagal `-ETIME`. Sekarang kalau `VM_DONE` hilang, engine dipaksa cmd
  mode lalu reset, dan `CMD_DONE` dianggap sukses setelah 50 ms. Perintah tetap
  sampai ke panel (brightness 0 = mati, 4095 = terang).

## Gestur jendela

`touchresize` dan `touchmove` (runit) memakai 3 jari untuk resize/move jendela
floating. Detail lihat `desktop-sway.md`.
