# Boot, layar, akar masalahnya

## Rantai boot

- LK stok tidak disentuh. DTB di-`.incbin` ke `arch/arm64/kernel/head.S`
  (menggantikan DTB dari LK), initramfs dikompilasi masuk kernel
  (`CONFIG_INITRAMFS_SOURCE` = direktori). Hasilnya `boot_a` (Android boot image
  v4); `boot_b` dibiarkan stok sebagai jalan pulang.
- Karena DTB lewat `head.S`, edit dts baru berlaku setelah `head.o` di-rebuild.
  Marker `chosen/void,dtb` di dts bisa dicek lawan `/proc/device-tree`.
- `SRC` = pohon patch MT6789 (Q25 port, wolf109909), `KSRC` =
  `/root/s666ln-work/src/linux-7.3` (git, ada branch `pristine` untuk rollback).
  Tarball asli: `/root/s666ln-work/src/linux-7.3.3.tar.xz`.
- Module `.ko` dan kernel sepasang: vermagic wajib persis (`KERNELRELEASE=7.3.3-void`,
  in-tree build bisa menambah `+`). `boot/init` menyalin `/ko` dari initramfs ke
  rootfs dengan `cp -a` supaya modul basi di rootfs tidak pernah menang.

## Layar

Panel `ft8057s_hdp_dsi_vdo_dpt_ctc_120hz_s666ln`. Init table dari modul vendor,
timing dari register DSI yang ditinggalkan LK (60 Hz dalam frame 808x3991):

    DSI_VSA_NL 0x20 = 6      DSI_VBP_NL 0x24 = 28     DSI_VFP_NL 0x28 = 2345
    DSI_VACT_NL 0x2c = 1612  DSI_HSA_WC 0x50 = 8      DSI_HBP_WC 0x54 = 52
    DSI_HFP_WC 0x58 = 192

Aturan:
- driver panel harus MODULE dari init, jangan built-in (deadlock sebelum USB)
- jangan pernah `rmmod` driver panel: DSI mati, panel tidak di-init ulang, hitam
  sampai reboot. Satu boot per kandidat timing.
- `fbdev -12` = CMA: `CONFIG_CMA` + `CONFIG_DMA_CMA`, dan `linux,cma` harus di
  dalam rentang alamat display engine (`0xc0000000`), bukan di puncak RAM.
- IRQ DSI MT6789 tidak pernah naik; `mtk_dsi.c` dipatch supaya transfer DCS
  dianggap sukses setelah 50 ms (wait IRQ 2000 -> 50 ms, switch cmd 500 -> 50 ms).

Jeda layar hitam (handover simpledrm -> mediatek) turun 2,56 s -> 0,12 s.
Boot: `/etc/runit/1` jalan di uptime 1,02 s (kernel 0,58 s + initramfs 0,44 s),
sway ~6 s, quickshell + wpa_supplicant ~8 s. Audit lengkap angka lama ada di
riwayat git berkas ini (`notes/boot-perf.md` sebelum digabung).

## cmdline dan konsol

LK mengisi `/chosen/bootargs` sendiri; cmdline di dalam `boot.img` DIABAIKAN.
Satu-satunya cara menenangkan konsol: tulis ke `/proc/sys/kernel/printk` dari
`/bin/wifi-up` (jalan via rc.local). Log boot awal disimpan ke
`/var/log/dmesg-boot.txt` oleh `/etc/runit/1` sebelum banjir log wlan.

## Rootfs

Void Linux (glibc, runit, xbps) di `cache` (`/dev/sdc64`, ext4) - `userdata`
terenkripsi FBE sehingga tidak terbaca. `init` initramfs: mount, bind mount ke
dirinya sendiri (syarat `switch_root`), pindahkan /dev /proc /sys, lalu
`exec switch_root`. Tanpa bind mount: PID1 mati, kernel panic
(`Attempted to kill init`). Semua langkah dijaga; gagal = jatuh ke shell
initramfs, bukan gelap.

Rootfs dibangun dengan `tools/mk-rootfs.sh` + `tools/add-pkg.py`; paket
dipasang dari cache xbps di laptop kalau tidak ada internet (lihat riwayat git
`notes/void-rootfs.md`). USB gadget: ACM (shell) + NCM (`usb0` 10.15.19.82,
host `tools/usb-net-host.sh`). NCM harus di-link sebelum gadget di-bind ke UDC
(karena itu di init).

## Jalan pulang

Power+VolumeDown tidak lagi masuk recovery (LK minta boot image Android juga).
`fboot` menulis reboot mode lewat TOPRGU+0x24 (`syscon-reboot-mode`):
`fboot` = fastboot, `fboot recovery` = recovery.

## Cek integritas image di HP

    head -c 19673088 /dev/disk/by-partlabel/boot_a | md5sum   # lawan md5 file image
