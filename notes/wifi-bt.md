# WiFi dan Bluetooth (MT6631 / CONNSYS)

## WiFi: jalan (sekarang lewat NetworkManager)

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

Update 21 Des: gen4m ternyata benar-benar bikin cfg80211 phy (`iw dev` nunjukin
phy#0), jadi **nl80211 jalan** dan GNOME bisa pakai WiFi:

- `/var/service/NetworkManager` -> `/etc/sv/NetworkManager`; `wpa_supplicant`,
  `dhcpcd`, dan `netaid` sudah DILEPAS dari /var/service (dua supplicant bikin
  link dianggap putus).
- `/etc/NetworkManager/NetworkManager.conf`: `[device]
  wifi.scan-rand-mac-address=no`, `[keyfile] unmanaged-devices=interface-name:usb0;
  interface-name:wlan1;interface-name:ap0;interface-name:p2p0` (usb0 = jalur
  selamat kalau wifi mati).
- Profil dibuat dari /etc/wpa_supplicant/wpa_supplicant.conf pakai nmcli
  (`kasir`, `Hanzu`, `Rivan Maulana`, `han xi suki`; semua autoconnect). PSK di
  file lama itu 64-hex = PSK mentah, nmcli terima langsung.
- wifi-up jangan lagi menjalankan wpa_supplicant/dhcpcd. Initramfs yang
  ter-flash masih punya versi lama dan init menimpa `/bin/wifi-up` tiap boot,
  jadi rootfs live pakai `/usr/local/bin/wifi-up-nm` (potongan sebelum blok itu)
  dan `/etc/rc.local` memanggil itu.
- Cek: `nmcli device status`, `iw dev wlan0 link`.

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

## Bluetooth: status 21 Des (hci0 ada, chip belum mau nyala)

`insmod /ko/connsys/conninfra_shim.ko` lalu `insmod /ko/connsys/btmtkbtif_unify.ko`
SETELAH CONNSYS hidup membuat `hci0` + `rfkill1` muncul
(`insmod` sukses, `main_driver_init: Done`), tapi:

- `conninfra_shim: wmt_func_on(BT) ok=1` lalu
  `[btmtk_err] ***BT hardware and MCU on failed!***` / `bt_open, cif_open failed`
  (bgfsys cfg version masih 0) — domain conn_infra_off BT tetap tidak dipower.
- `bluetoothctl list` kosong, `btmgmt info` 0 item, `/sys/class/bluetooth/hci0`
  tidak punya `address`/`type` (hci_dev-nya bukan PRIMARY), jadi GNOME tetap
  bilang Bluetooth mati.
- JANGAN dimuat otomatis: catatan lama bilang memuat btmtkbtif saat boot bisa
  mematikan boot; di wifi-up repo sudah dibalut flag `/etc/wifi-bt`.
- HATI-HATI: eksperimen watchdog (magic close ke `/dev/watchdog0` dari python
  `wdtping.py`) bisa MEMATIKAN re-arm watchdog mtk (WDT_MODE_EN dinolkan).
  Setelah itu hang = beku permanen tanpa reset otomatis sampai power key ditahan.
  Jangan ulangi trik magic-close itu.
