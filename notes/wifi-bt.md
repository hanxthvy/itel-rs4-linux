# WiFi dan Bluetooth (MT6631 / CONNSYS)

## WiFi: jalan

Modul (di rootfs `/ko/connsys`, TIDAK di initramfs): `wmt_ccci_stub`,
`conninfra` + `conninfra_shim`, `btif_drv`, `connadp`, `connfem`, `wmt_drv`,
`wmt_chrdev_wifi`, `bt_drv_connac1x`, `wlan_drv_gen4m_6789`.

Urutan (skrip `boot/wifi-up`, jalan dari boot setelah shell siap):
1. `wmt_ccci_stub` -> `btif_drv` -> `connadp` -> `connfem` -> `wmt_drv`
   (core impor simbol dari btif_drv/connadp; kalau dibalik: wall `Unknown symbol`)
2. `wmt_chrdev_wifi`, `bt_drv_connac1x`
3. `wmt-init --no-wifi` (power on CONNSYS)
4. `wlan_drv_gen4m_6789` (harus SETELAH power-on, SEBELUM enable; udev autoload
   harus di-blacklist - `boot/etc/modprobe.d/blacklist-connsys.conf`)
5. `wmt-init --wifi-only` (NVRAM + enable)

`wmt-init` (`boot/wmt-init.c`, static, `/bin/wmt-init`) meniru wmt_loader +
wmt_launcher: ioctl `/dev/wmtdetect`, `/dev/stpwmt`, lalu `/dev/wmtWifi`.

Jebakan yang mahal:
- **`emi-addr = <0x7d000000>`** bukan `0x7e000000` (warisan mt8781). Dengan
  0x7e000000 semua tulis ROM patch mendarat 16 MB di luar window, terbaca nol,
  MCU tidak pernah idle. Nilai benar ada di tabel mblock `expdb`.
- `wpa_supplicant -Dnl80211` (wext scan jalan tapi "Not connected" selamanya).
- Blacklist udev untuk gen4m, kalau tidak probe gagal `BUS_SET_IRQ_FAIL` dan
  percobaan berikutnya `RAM_CODE_DOWNLOAD_FAIL`.
- FS warna: modul `connsys` jangan masuk initramfs (lihat `overview.md`).
- `boot/wmt_ccci_stub.c`: simbol memori modem (ECCCI tidak di-port), lapor
  "tidak ada memori".

Cek cepat: `iw dev wlan0 link`, `smoke-test` baris `wlan0 ada` / `scan AP`.
AP yang dipakai sekarang: SSID Hanzu. Tools: `mikowifi` (modal WiFi di bar),
`void-net` (menu status/scan/connect/dhcp/ping).

## Bluetooth: belum

Modul load (`bt_drv_connac1x`, `btif_drv`) tapi **tidak ada `hci0`**. Firmware
BT gagal download karena domain `conn_infra_off` (0x18001000 / 0x18011000) tidak
diberi clock+power: `wmt_drv` hanya menyalakan sisi WiFi.

- `btmtkbtif_unify.ko` bisa dibangun dan bind, `bluetoothd` + `dbus` jalan.
- `conninfra_shim.ko` menyediakan 7 simbol `conninfra_*`; `conninfra_pwr_on(BT)`
  diteruskan ke `mtk_wcn_wmt_func_on(WMTDRV_TYPE_BT)`.
- `conninfra.ko` asli tidak bisa hidup bersama `wmt_drv` (rebutan node
  `mediatek,mt6789-consys`, `bt_open()` menggantung).
- Gejala di log: `bgfsys_check_conninfra_ready()` ->
  `cfg version last=0x00000000 want=0x02050100`.

Kalau mau lanjut: port `conninfra` sebagai satu pemilik node consys, atau
tambahkan power-on domain BT di `wmt_drv`.
