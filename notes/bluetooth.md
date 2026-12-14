# Bluetooth di Void native (MT6631 / S666LN)

Status: **belum fungsional**. `hci0` terdaftar, bluez jalan, tapi download
firmware BT gagal karena blok CONN_INFRA di chip tidak menyala.

## Yang sudah jalan

- `btmtkbtif_unify.ko` berhasil dibangun dari
  `drivers/mediatek/connectivity/bt/mt66xx` untuk kernel `7.3.3-void`.
- `hci0` muncul di `/sys/class/bluetooth/`, `rfkill` unblocked,
  `bluetoothd` + `dbus` aktif di runit.
- `conninfra_shim.ko` menyediakan 7 simbol `conninfra_*` yang dipakai modul BT,
  dengan `conninfra_pwr_on(BT)` diteruskan ke `mtk_wcn_wmt_func_on(WMTDRV_TYPE_BT)`
  milik `wmt_drv` (bukan menyalakan register sendiri).

## Blocker

Di dalam `bt_open()` -> `bgfsys_check_conninfra_ready()`:

```
cfg version last=0x00000000 want=0x02050100
cfg0=0x00000000 rgu=0x42424242 bgf=0x42424242
```

Artinya domain `conn_infra_off` (0x18001000 / 0x18011000) belum diberi clock +
power, jadi ROM patch BT tidak bisa di-download. `wmt_drv` hanya menyalakan
sisi yang dibutuhkan WiFi.

## Kenapa tidak pakai conninfra.ko asli

`conninfra.ko` (hasil build dari `connectivity/conninfra`) tidak bisa hidup
berdampingan dengan `wmt_drv`: keduanya mengklaim node
`mediatek,mt6789-consys`, dan yang kalah tidak pernah melakukan init hardware.
Gejalanya `conninfra_core_pre_cal_blocking` berputar terus (ret=1) dan
`bt_open()` menggantung.

## Langkah berikutnya

Pilih salah satu:

1. Pindahkan `wmt_drv` supaya memakai `conninfra.ko` sebagai pemilik chip
   (sesuai desain Android), lalu buang salinan init CONNSYS yang ada di
   `connectivity/common`. Ini yang "benar", tapi menyentuh jalur WiFi yang
   sekarang sudah stabil.
2. Tambahkan urutan power-on BT (vcn18/vcn33 + BT paldo + conn_infra_off wake)
   ke shim, memakai `mtk_wcn_consys_hw_bt_paldo_ctrl` dan register RGU/BGF yang
   sudah dipetakan di `platform_mt6879.h`. Catatan: percobaan memanggil
   `mtk_wcn_consys_hw_bt_paldo_ctrl(1)` lewat shim pernah membuat perangkat
   reboot, jadi urutannya harus benar (butuh `pwr_on` dulu, bukan paldo
   sendirian).

## Jangan dimuat saat boot

`insmod btmtkbtif_unify` dari `/bin/wifi-up` membuat mesin reboot sendiri
(panic=10) kira-kira semenit setelah boot. Karena itu modul BT tidak dimuat
otomatis; pakai `touch /etc/wifi-bt` kalau memang sedang didebug.

## Cara uji cepat

```sh
insmod /ko/connsys/conninfra_shim.ko
insmod /ko/connsys/btmtkbtif_unify.ko
ls /sys/class/bluetooth/          # harus ada hci0
btmgmt --index 0 power on
dmesg | grep -E "cfg version|load_rom_patch"
```
