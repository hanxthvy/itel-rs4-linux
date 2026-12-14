# Tombol power dan backlight

Status: **jalan.** Backlight dikendalikan DCS `0x51` oleh panel driver sendiri
(`/sys/class/backlight/ft8057s-backlight`), dan `pwrkeyd` memetakan KEY_POWER
jadi brightness 0 / max.

## Yang sudah dicoba dan hasilnya

- `mtk-pmic-keys` ter-bind (`/dev/input/event0`), IRQ 48/50 berdetak saat tombol
  ditekan. Hardware tombolnya sehat; yang tidak ada adalah cara mematikan lampu.
- suspend s2idle (`echo mem > /sys/power/state`) **hang**: log berhenti di
  `suspend`, tidak pernah resume, mesin mati sendiri. Jangan diulang.
- `/sys/class/graphics/fb0/blank = 4` mematikan panel sampai reboot dan tidak
  pulih walau ditulis 0. `blank = 1` hanya menghilangkan teks; backlight tetap
  nyala (panel IPS tetap terlihat).
- `disp_pwm` (pwmchip1, 1100e000.pwm): register terprogram (0x00=1 enable,
  0x1c/0x2c pulsa ~0xe81) tapi terang layar tidak berubah.
- PWM AP (pwmchip0, 10048000.pwm) kanal 0..3, period 100 us, duty 0 dan 50%:
  tidak ada pengaruh sama sekali.
- ISINK PMIC: modul `kmod/isink` membaca `PMIC_BASE+0x1f10` = 0x0000 (CH0/CH1
  sudah mati) sementara layar terang. Jadi backlight bukan ISINK.
- Tidak ada `/sys/class/backlight`, tidak ada LED backlight, dan tidak ada chip
  ekstra yang menjawab di i2c-3/4/5/6/7/9 (hanya 0x34, 0x6b, 0x35, 0x6a).

## Kesimpulan

Backlight di mesin ini dipegang driver vendor (`mediatek,disp-leds` /
`mediatek,lcd-backlight`, `led_mode` 4/5) yang belum ada padanan mainline-nya,
dan jalur register yang bisa ditebak dari map PMIC ternyata bukan sumber lampu.
Untuk benar-benar mematikan layar perlu port driver `mtk_leds` vendor atau
pembacaan skema hardware.

## Perkakas yang ditinggalkan

- `tools/pwrkeyd.c` — daemon KEY_POWER (suspend/blank), tidak dipasang di mesin.
- `tools/devmem.c`, `tools/i2cscan.c` — peek register dan scan bus I2C.
- `kmod/isink/` — baca/tulis bit ISINK lewat regmap PMIC.

## Solusi yang dipakai

1. `drivers/display/panel-s666ln-ft8057s.c` mendaftarkan `backlight_device`
   sendiri (max 4095) dan mengirim DCS `0x51` dua byte; `0x11`/`0x29` ganda
   dihapus dari tabel init supaya `prepare()` yang mengurus dengan jeda.
2. `drivers/gpu/drm/mediatek/mtk_dsi.c`: IRQ DSI di MT6789 tidak pernah
   berbunyi (`/proc/interrupts` tetap 0), jadi setiap DCS saat streaming gagal
   `-ETIME`. Sekarang, kalau `VM_DONE` hilang, engine dipaksa ke cmd mode lalu
   direset, dan kalau IRQ `CMD_DONE` juga hilang transfer dianggap sukses
   setelah jeda 1 ms. Perintahnya memang sampai ke panel (terbukti: brightness
   0 mematikan lampu, 4095 terang penuh).
3. `tools/pwrkeyd.c` mendengarkan `KEY_POWER` di `/dev/input/event0`, toggle
   pada edge release (press dan release dua-duanya wakeup source), menulis
   `brightness` 0 / `max_brightness`. Tidak menyentuh `fb0/blank` maupun
   `/sys/power/state`.
