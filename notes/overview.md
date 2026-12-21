# Status, arsitektur, dan aturan main

Ringkasan kondisi S666LN per 17 Des 2026. Detail per subsistem ada di berkas
lain di direktori ini.

## Kondisi sekarang

| Bagian | Status | Berkas |
| :-- | :-- | :-- |
| Boot ke Void (runit, xbps) | jalan | `boot-display.md` |
| Layar + backlight + DCS (30/60/90/120 Hz) | jalan | `boot-display.md`, `desktop.md` |
| Touch FT8057S (SPI) | jalan | `touch-keys.md` |
| Keypad volume + OSD | jalan | `touch-keys.md` |
| Tombol power -> backlight | jalan | `touch-keys.md` |
| Audio speaker + mic internal (PulseAudio) | jalan | `audio.md`, `desktop.md` |
| Volume `ADDA_DL_GAIN` + `miko-vol` | jalan | `audio.md`, `touch-keys.md` |
| WiFi MT6631 (wlan0, NetworkManager) | jalan | `wifi-bt.md` |
| Bluetooth | belum (modul load, tidak ada hci0) | `wifi-bt.md` |
| Charger + baterai | jalan (`sgm41542`, bar mikobar) | `desktop.md` |
| Desktop GNOME 48 (gdm autologin `hanz`) | jalan | `desktop.md` (`## GNOME`) |
| Hermes Agent di HP | jalan (service `hermes`) | `desktop.md` |
| Kamera, NFC, haptic, fingerprint, sensor, video decode, suspend | belum | - |

## Alur build -> image -> HP

    tools/build-s666ln.sh boot     # /root/s666ln-work/boot-s666ln.img
    tools/flash.sh                 # dd ke boot_a, reboot, tunggu SSH

Yang masuk image dan tidak bisa hilang tanpa repo:
- `devicetree/mt6789-itel-s666ln.dts` (via `.incbin` di `head.S`)
- `drivers/audio/*`, `drivers/codecs/foursemi/*`, `drivers/input/*`,
  `drivers/display/*`, `drivers/drm/mtk_dsi.c` - disalin ke pohon kernel oleh
  `sync_board` di setiap build
- semua modul di initramfs: `/ko/panel.ko`, `/ko/touch.ko`, `/ko/spi-mt65xx.ko`,
  `/ko/audio/*.ko` (7 berkas), `/ko/firmware/foursemi/fs1599.fsm`
- `/init`, `/void-init`, `/bin/wifi-up`, `/bin/wmt-init`, `wpa_supplicant.conf`

Yang ada di rootfs (bertahan saat kernel di-flash ulang, sumbernya di repo):
- `boot/*` -> `/usr/local/bin/miko-*`, `smoke-test`, service runit, konfigurasi
- `desktop/*` + `boot/quickshell-mikobar.qml`, `sway-config` -> konfigurasi sway/bar
- `boot/connsys/*.ko` -> `/ko/connsys` (CONNSYS sengaja TIDAK di initramfs)

Aturan: jangan pernah menaruh modul CONNSYS di initramfs (probe wedge + panic=10
= reset loop tanpa konsol). Build script menolak kalau `$INITRD/ko/connsys`
tidak kosong.

## Jaringan dan urutan rute

`boot/init` memasang IP statis usb0 (10.15.19.82) dan default route lewat
laptop dengan **metric 10000** - hanya cadangan. `netaid` memasang default
route lewat wlan0 dengan **metric 100** (menang atas usb0) tiap 10 detik selama
wlan0 punya IPv4.

Jebakan yang pernah bikin internet mati saat kabel dicabut: rute usb0 yang
terpasang di awal tetap ada walau kabel dicabut (netdev tidak down, cuma
carrier hilang). Kalau metric usb0 lebih kecil dari rute dhcpcd wlan0 (3004),
semua trafik nyangkut ke usb0 yang mati. Jebakan kedua: `ip route show "dev
wlan0"` (satu argumen) tidak mengeluarkan apa-apa; harus dua argumen
`ip route show dev wlan0` - ini yang bikin kode rute di netaid diam-diam
tidak pernah jalan.

## Perintah yang paling sering dipakai

    tools/build-s666ln.sh boot
    tools/flash.sh
    tools/push-audio.sh              # tone 60 Hz ke speaker
    ssh root@10.15.19.82 smoke-test  # cek cepat semua fitur penting
    ssh root@10.15.19.82 'devmem 0x10005360'   # pinmux I2S3 -> 0x00022244

## Kalau ada yang rusak: urutan cek

1. `smoke-test` di HP - berhenti di baris `GAGAL` pertama.
2. `dmesg | grep -iE "fs210x|ft8057|panel|wlan|mt6366" | tail -20`
3. `sv status audio` / `sv status sway` / `ls /var/service`
4. `cat /var/log/dmesg-boot.txt` (dibuat di awal boot, sebelum ring buffer
   kebanjiran log wlan)
5. Masih bingung: baca bagian "jebakan" di catatan subsistemnya sebelum menebak.
