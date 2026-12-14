# Tombol power dan backlight

## Yang sudah dicoba

- mtk-pmic-keys ter-bind (`/dev/input/event0`, nama `mtk-pmic-keys`), IRQ 48/50
  berdetak saat tombol ditekan. Tombolnya sendiri sehat.
- Pemicu suspend (`echo mem > /sys/power/state`, s2idle) **hang**: log berhenti
  setelah `suspend`, tidak pernah resume, lalu mesin mati. Jalur ini tidak dipakai.
- `/sys/class/graphics/fb0/blank` nilai 4 mematikan panel permanen sampai reboot
  ulang, dan tidak pulih walau ditulis 0. Jangan disentuh.
- Setelah resume suspend nilai blank juga tertinggal di 4 sehingga fbcon tidak
  menggambar ulang; kalau suatu saat suspend hidup, tulis 0 setelah resume.
- disp_pwm (`pwmchip1`, 1100e000.pwm, driver `pwm-mtk-disp`): menulis
  period/duty/enable tidak mengubah terang layar. Register terprogram
  (0x00=1 enable, 0x1c/0x2c pulsa ~0xe81) tapi bukan sumber cahaya.
- Tidak ada `/sys/class/backlight` maupun `/sys/class/leds/*backlight*`.

## Ke mana cahayanya

DT vendor: `mtk_leds` (`mediatek,disp-leds`) + `led@6` (`mediatek,lcd-backlight`,
`led_mode = 5`, `data = 1`) — keduanya driver vendor. Chip di I2C5
(`i2c_lcd_bias@3e`) hanya bias panel, bukan lampu. Kandidat berikutnya: ISINK di
PMIC MT6366, belum ada driver mainline.
