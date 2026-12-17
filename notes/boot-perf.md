# Boot & performance audit (2026-12-17)

Semua angka di bawah hasil pengukuran di device, bukan perkiraan.
Cara mengukur: `/etc/runit/1` menulis `dmesg > /var/log/dmesg-boot.txt` dan
`cat /proc/uptime > /var/log/uptime-boot.txt` paling awal, supaya timeline
tidak tertimpa spam driver wlan vendor (ring buffer cuma 1023 baris).

## Jeda layar hitam antara logo dan boot log

Timeline sebelum perbaikan (dari `/var/log/dmesg-boot.txt`):

    0.20 s  simpledrm ambil framebuffer peninggalan bootloader, console
            pindah ke fbcon 90x100  -> layar hitam? tidak, teks mulai tampil
    0.60 s  /init (initramfs) jalan, mediatek-drm bind komponen
    0.63 s  mediatek-drm aktif -> "Console: switching to colour dummy device"
            artinya fbcon dilepas dari simpledrm => LAYAR HITAM
    1.15 s  Wait DSI IRQ(0x08) Timeout, "failed to switch cmd mode"  (500 ms)
    3.16 s  Wait DSI IRQ(0x02) Timeout                              (2000 ms)
    3.17 s  Console kembali ke fbcon di mediatekdrmfb => log muncul lagi

Jadi jeda hitam = 0.63 -> 3.17 s = **2,56 detik**, dan penyebabnya dua:
handover framebuffer simpledrm -> mediatek (tak terhindarkan, cuma 0,1 s),
ditambah dua timeout DSI yang menunggu IRQ yang di MT6789 memang tidak pernah
naik (lihat `/proc/interrupts`: 14013000.dsi tetap 0).

Perbaikan: `mtk_dsi_wait_for_irq_done()` di jalur kirim perintah DCS dipotong
2000 -> 50 ms, dan `switch_to_cmd_mode()` 500 -> 50 ms. Keduanya sudah punya
fallback "anggap perintah terkirim", jadi menunggu lama hanya membuang waktu.

Hasil: handover 0.603 -> 0.725 s = **0,12 detik**, dan tidak ada lagi
`*ERROR* failed to switch cmd mode` yang menakutkan di log.

## Waktu boot

    sebelum : /etc/runit/1 jalan di uptime 5,44 s
    sesudah : /etc/runit/1 jalan di uptime 1,02 s

Rinciannya: kernel 0,58 s + initramfs 0,44 s.
Yang dipangkas: `sleep 1` setelah insmod panel dan `sleep 1` setelah bind
gadget USB diganti polling (maks 1,5 s, biasanya < 100 ms), plus 2,4 s dari
timeout DSI di atas.

Sesudah itu: sway hidup di uptime 6 s, quickshell + wpa_supplicant di 8 s.
Artinya masih ada ~5 s antara stage 1 dan sway — itu layanan runit (udev
coldplug, seatd, netaid, miko-input), bukan kernel.

## Perbaikan lain yang ikut

- `/` dan `/mnt` di-mount `noatime` (sebelumnya `relatime`).
- `dmesg -n 4` di `rc.local`: driver wlan vendor mencetak ratusan baris INFO
  per detik. Console tetap 7 saat boot supaya log bring-up terlihat.
- agetty dikurangi 6 -> 2 (tty3..tty6 tidak ada gunanya di ponsel).
- bootargs DT `loglevel=8` disamakan dengan build script (`loglevel=7`).

## Kandidat yang belum dikerjakan

- zram0 ada tapi tidak dipakai sebagai swap (`Swap: 0`). RAM 6,6 GB jadi belum
  perlu; aktifkan kalau Firefox mulai kehabisan memori.
- Vendor wlan tidak punya module param untuk level log, jadi spam printk hanya
  bisa diredam di sisi console, bukan di sumbernya. Ini juga beban CPU kecil
  tapi nyata saat WiFi sibuk.
- 5 detik antara stage 1 dan sway: kandidat berikutnya, perlu urutan layanan
  runit diperiksa satu per satu.

## Sisa biaya: coldplug udev (diukur 2026-12-17)

Stempel per core-service (dipasang di /etc/runit/1, hasil di
/var/log/boot-stamps.txt) menunjukkan siapa yang menahan stage 1:

    00-pseudofs.sh        1.00 -> 1.17
    02-udev.sh            1.21 -> 5.86   <-- 4,6 s
    03-filesystems.sh     5.87 -> 6.56   <-- 0,7 s
    sisanya               < 0,1 s total

Di dalam 02-udev.sh, `msg` = 0,00 s, trigger subsystems = 0,04 s,
trigger devices = 0,04 s, settle = 0,20 s. Jadi seluruh biayanya ada di
`udevd --daemon`: eudev memproses backlog uevent kernel yang menumpuk sejak
boot. Angkanya bervariasi 2,5-4,6 s antar boot.

Yang sudah dicoba dan hasilnya:

- `udevadm settle --timeout=1` (dari tanpa batas): settle memang cuma 0,2 s,
  jadi ini tidak menolong, tapi juga tidak merugikan.
- `children_max=256` di /etc/udev/udev.conf: tidak mengubah waktu.
- Menutupi `/usr/lib/udev/rules.d/80-drivers.rules` dengan berkas kosong di
  /etc (maksudnya mematikan lookup modalias): MALAH lebih lambat (4,6 s),
  sudah dicabut.
- Melewati udevd sepenuhnya: stage 1 turun ke 1,96 s, TAPI wlroots butuh
  libudev untuk enumerate DRM, jadi sway crash-loop dan /dev/dri kehilangan
  penomoran card0. Dicabut.

Kesimpulan: 3-4 s terakhir itu harga coldplug eudev, dan papan ini butuh udev
karena compositor-nya wlroots. Kalau mau dikejar, caranya start udevd dari
initramfs sebelum banyak device muncul (bukan di stage 1), supaya backlog-nya
tidak pernah menumpuk. Belum dikerjakan: invasive, dan hasil akhirnya cuma
beberapa detik.
