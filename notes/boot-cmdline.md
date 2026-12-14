# cmdline: LK yang menang, bukan boot.img

Boot header di `boot.img` memang membawa `cmdline`, tapi MediaTek LK mengisi
`/chosen/bootargs` sendiri dan kernel memakai itu. Bukti: image di `boot_a` punya
`quiet loglevel=2`, sementara `/proc/cmdline` di mesin tetap
`console=tty0 loglevel=7 ...`.

Akibatnya:

- Mengubah cmdline di `tools/build-s666ln.sh` **tidak berpengaruh** apa pun.
  Satu-satunya cara menurunkan kebisingan konsol saat ini adalah
  `echo 2 > /proc/sys/kernel/printk` di `/bin/wifi-up` (jalan dari rc.local).
  Pesan sebelum rc.local tetap tampil di level 7.
- Kalau suatu saat perlu parameter boot tambahan, itu harus disetel dari LK
  (mis. `lk` env / `bootargs`), bukan dari image.

## Cek integritas image

`md5` partisi tidak sama dengan file image karena partisi lebih besar. Bandingkan
hanya sepanjang ukuran image:

```
head -c 19292160 /dev/disk/by-partlabel/boot_a | md5sum
```

Per 14 Des 2026: `boot_a` dan `boot_b` sudah disamakan (dd dari `boot_a`), dan
`logo_a`/`logo_b` juga disamakan. Cek cepat:

```
head -c 19292160 /dev/disk/by-partlabel/boot_a | md5sum
head -c 19292160 /dev/disk/by-partlabel/boot_b | md5sum   # harus sama
md5sum /dev/disk/by-partlabel/logo_a /dev/disk/by-partlabel/logo_b  # harus sama
```
