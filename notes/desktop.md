# Desktop: swayfx + quickshell di S666LN

Referensi kondisi sekarang. Semua yang disebut di sini terpasang di HP dan
sumbernya ada di repo (`boot/`, `desktop/`, `tools/`).

## Paket utama

    swayfx (binary tetap /usr/bin/sway, -> "swayfx 0.6, based on sway 1.12")
    quickshell, seatd, mesa-dri, swaybg, grim, alacritty, firefox
    wvkbd, fuzzel, zsh, chrony, glibc-locales, python3-gobject + gtk+3
    qt6-svg (ikon SVG drawer), zsh-autosuggestions, zsh-syntax-highlighting

## Autostart (runit)

Service di `/var/service`: `sway` (`boot/sv-sway-run`), `audio`, `miko-keys`,
`miko-input`, `kbdhide`, `touchresize`, `pwrkeyd`, `seatd`, `udevd`, `dbus`,
`wpa_supplicant`, `dhcpcd`, `netaid`, `sshd`, `gadget-shell`, `bluetoothd`,
`chronyd`, plus agetty.

Bar dijalankan lewat `/usr/local/bin/miko-bar` (dulu `exec quickshell ...`
langsung di config sway). Di mesin ini `exec` sway tidak mewariskan `SWAYSOCK`,
jadi `swaymsg` dari dalam bar (pindah workspace, Super, Melayang, Penuh, Tutup,
Rotasi) gagal "Unable to retrieve socket path" - kartu Pintasan diam saja.
`miko-bar` mencari `$XDG_RUNTIME_DIR/sway-ipc.*.sock` sendiri lalu exec
quickshell.

Sway run script wajib:
- buat `/run/user/0` mode 0700 dan `export XDG_RUNTIME_DIR` (sway abort tanpa itu)
- `export HOME=/root`; tanpa HOME sway membaca `/etc/sway/config` ($term=foot)
- `export PATH=/usr/local/bin:...` minimal PATH runit tidak memuat /usr/local/bin
- `LANG=en_US.UTF-8`, `DBUS_SESSION_BUS_ADDRESS` (dbus-launch kalau kosong)

## Layar, output, wallpaper

    output DSI-1 {
        transform 90     # landscape: panel 720x1612 -> logis 806x360 @ scale 2
        scale 2
        bg /root/wallpapers/wall.jpg fill
    }

`miko-rotate` menukar transform 90 <-> 0 (portret 360x806). Ganti wallpaper:
timpa berkasnya lalu `swaymsg reload` (atau `pkill -x swaybg` bila ter-cache).

## Bar: quickshell mikobar

`boot/quickshell-mikobar.qml` -> `/root/.config/quickshell/mikobar/shell.qml`,
dijalankan `quickshell -c mikobar -n -d`. Isi: titik workspace (sentuh, dari
`swaymsg -t get_workspaces`), jam, status wlan, tombol `>_` (alacritty), `kb`
(wvkbd), baterai (persen dari `batt`, merah di bawah 15%), tombol `⚡`
(Pintasan), drawer aplikasi, kartu WiFi, kartu Daya, dan pill OSD volume dari
`/run/miko-osd`.

- Bar `WlrLayer.Overlay` supaya tetap tampak saat ada jendela fullscreen.
- Latar transparan + selubung `Qt.rgba(0.12,0.12,0.16,0.55)`, teks tetap terbaca.
- Popover memakai window yang selalu ter-map dengan `mask: Region { item: ... }`
  yang mengecil ke 0x0 saat tertutup (tidak pakai `visible:`) - animasi masuk
  tetap jalan dan sentuhan saat tertutup lewat ke bar.
- Ikon drawer butuh `qt6-svg` dan `/usr/share/icons/hicolor/index.theme`
  (kalau tidak ada: semua ikon jadi kotak ungu).
- `quickshell ipc` wajib `-c mikobar`; tanpa itu ia mencari config "default".
- `qml` memanggil skrip dengan PATH absolut (`/usr/local/bin/mikowifi`), karena
  PATH runit tidak memuat /usr/local/bin.

Kartu: WiFi (`mikowifi list/current/connect/connect-psk/disconnect`, modal
password lewat wvkbd), "Kelola jaringan" (daftar AP geser), Pintasan (workspace
1-5, Super state, Melayang `miko-float`, Penuh `fullscreen toggle`, Tutup
`kill`, Rotasi layar `miko-rotate`), Daya (reboot/poweroff + konfirmasi), Drawer
aplikasi 3x2.

Kartu WiFi, tiga hal yang harus sinkron (dulu tidak):
- Kekuatan sinyal AP yang tersambung di kartu = `root.wifiStrength` (dari `iw
  link`, segar tiap 3 s), sama dengan ikon di bar; nilai hasil scan hanya untuk
  AP lain. Dulu baris kartu memakai angka `mikowifi list` (BSSID/waktu beda)
  sehingga bar setengah, kartu penuh.
- Nama di header = `connected` dari `mikowifi list` (snapshot yang sama dengan
  baris), fallback poll `mikowifi current` 10 s. Dulu header cuma poll 10 s ->
  telat dibanding baris yang sudah update.
- Saat menyambung: `pendingSsid` diisi, baris AP menampilkan spinner Nerd Font
  (0xF110) memutar dan header "menyambung ke X..."; spinner lepas dan centang
  muncul saat `list` melaporkan AP itu `connected`. Batas 15 s, kalau lewat
  jadi "gagal menyambung" (5 s) - juga kalau keluaran `mikowifi` diawali
  "error". `mikowifi list` tetap di-scan tiap 30 s walau kartu tertutup supaya
  ikon bar dan nama di header tidak basi.

## Window behaviour

- Tiling: `border pixel 2`. Floating: `border normal 2` (title bar sway), font
  `pango:CaskaydiaCove Nerd Font 6`, `titlebar_padding 5 1`,
  `titlebar_border_thickness 1` -> deko ~12 px.
- `miko-float`: toggle floating + kecilkan ke 80%x70% layar lalu pusatkan
  (`resize set width W height H`; angka pertama `resize set W H` dimaknai lebar
  tiling). Semua aksi pakai `[con_id=N]` karena fokus bisa pindah.
- CSD Alacritty/Firefox tidak menanggapi sentuhan, makanya border normal.

## Keyboard layar (wvkbd)

`boot/miko-kbd` -> `/usr/local/bin/miko-kbd`: warna kanagawa, font
CaskaydiaCove 11, tinggi landscape 200, radius 6, `--non-exclusive` (tanpa itu
jendela disusutkan 329 -> 129 px saat keyboard muncul). Mematikan:
`pkill -x wvkbd-mobintl` (jangan `-f`: pola itu cocok dengan command line
pemanggilnya sendiri, termasuk sesi SSH). Butuh `WAYLAND_DISPLAY`; dari SSH
export dulu.

`kbdhide` memantau `swaymsg -t subscribe -m '["window"]'` (payload
`["window::focus"]` ditolak swayfx) dan mematikan keyboard kalau fokus pindah
dari terminal ke aplikasi lain/root; popover bar tidak memicu event fokus
sehingga mengetik password wifi aman.

## Gestur: resize 3 jari

`touchresize` (runit) membaca multi-touch dan memanggil `miko-resize-by DX DY`
(resize jendela terfokus, min 200x150). Mapping sumbu potret: `dx/2`, `dy/2`;
landscape: `dx = -dy/2`, `dy = dx/2`.

## Baterai, charger, jam

- Tidak ada `/sys/class/power_supply/battery`; level dibaca dari BATADC PMIC:
  `in_resistance0_raw` (channel `bat_adc`), `mV = raw*5400/32768`, kurva li-ion
  3400 mV = 0% .. 4450 mV = 100%. Skrip: `/usr/local/bin/batt` (dipanggil bar
  tiap 10 detik). Status charging dari
  `/sys/class/power_supply/tcpm-source-psy-5-004e/online`.
- Charger `sgm41542` di i2c6 0x6b (kompatibel BQ2419x); register mentah:
  `i2cget -y 6 0x6b 0x0b`.
- Jam: `/etc/localtime` -> Asia/Jakarta, `chrony` service (RTC tidak dipercaya).

## Tombol power

`tools/pwrkeyd.c` (service `pwrkeyd`): klik singkat = backlight 0/max, tahan
>= 2,5 s = buka kartu Daya (`quickshell -c mikobar ipc call power toggle`).
Jebakan evdev: durasi harus diukur dari `EVIOCGKEY` (bukan selisih timestamp,
tekanan 3 s bisa datang sebagai press+release 1636 ms), `read()` wajib
`O_NONBLOCK`, dan `XDG_RUNTIME_DIR`/`WAYLAND_DISPLAY`/`HOME` di-set di daemon.

## App setelan (miko-settings)

`tools/miko-settings.py` -> `/usr/local/bin/miko-settings` (GTK3,
`/usr/share/applications/miko-settings.desktop`). Empat halaman: Tampilan
(rotate, slider backlight), Jaringan (mikowifi), Daya (batt, reboot/poweroff),
Sistem (model, kernel, memori, uptime, repo).

## WiFi di desktop

- `wpa_supplicant` dan `dhcpcd` service runit; `wpa_supplicant` Void mencari
  `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` (symlink ke
  `wpa_supplicant.conf`), driver gen4m tidak punya cfg80211 - asosiasi lewat
  wpa_supplicant nl80211.
- `mikowifi` (awk, tanpa python): `list` (JSON), `current`, `connect`,
  `connect-psk`, `disconnect`. SSID aktif dibaca dari `iw dev wlan0 link`
  (bukan `wpa_cli status`: dua instance bisa melapor SCANNING padahal tersambung).
- `netaid` (runit, tiap 10 s): wlan0 COMPLETED tanpa IPv4 -> DHCP lagi, 3x gagal
  -> restart dhcpcd. Terukur pulih ~16 s setelah `ip addr flush`. Juga: kalau
  `wpa_cli list_networks` menunjukkan semua network `[DISABLED]`,
  `enable_network all` dijalankan. Jebakan nyata: wpa_supplicant menulis
  `disabled=1` ke `wpa_supplicant.conf` saat auth gagal, dan sesudah itu wifi
  tidak pernah tersambung sendiri - internet diam-diam hanya lewat kabel USB.
- `dhcpcd.conf` wajib punya `interface wlan0` + `noarp`
  (`boot/dhcpcd-wlan0.conf`): driver memicu carrier lost/acquired saat asosiasi
  dan ARP probe dhcpcd dibatalkan terus sampai lease tidak pernah dipasang.
  Ganti AP: 33 s -> 0,7-3,4 s.
- Repo xbps langsung (bukan forwarder): `ca-certificates` sudah ada,
  `/etc/xbps.d/00-repository-main.conf` -> repo-fastly.voidlinux.org, sync ~2 s.

## Hermes Agent di HP

Disalin dari laptop hanya setelan dan kepribadian: `config.yaml`
(model `frontend_dev`, provider custom, `https://9r.hanxthvy.my.id/v1`,
context 330k), `.env` (600), `SOUL.md`, `skills/`, `memories/`. Tidak disalin:
`state.db`, `sessions/`, riwayat. Service `hermes` menyalakannya saat boot.

Jebakan: gateway sesi memegang WAL `state.db`; menghapus `state.db` saat gateway
hidup -> `storage_unavailable`. Matikan gateway, hapus `state.db.*.lock`, jalankan
lagi (state.db dibangun ulang).

## Locale

`glibc-locales`, `localedef en_US.UTF-8` + `id_ID.UTF-8`, `/etc/locale.conf`
`LANG=en_US.UTF-8`, dan LANG diekspor juga di `/etc/sv/sway/run` + `/etc/profile`.

## Firefox

`layout.css.devPixelsPerPx = "1.0"` di `user.js` profil default dan
`/usr/lib/firefox/defaults/pref/miko.js` (layar rapat 806x360 @ scale 2 membuat
Firefox menggambar 2x).

## Catatan lama yang masih berlaku

- `mesa-dri` tidak ditarik libgbm; tanpa itu EGL gagal (`dri_gbm.so`).
- libstdc++ lama -> `CXXABI_1.3.15 not found (libz3.so)`; upgrade ke 14.x.
- `sway --validate` kalah seat dengan sway yang jalan; validasi pakai
  `WLR_BACKENDS=headless`.
- `scp` ke binary daemon yang sedang jalan gagal (ETXTBSY): `sv down` dulu.


## GNOME (21 Des 2026, gantiin sway/quickshell)

Stack lama (swayfx, quickshell, wvkbd, alacritty, fuzzel, SwayOSD, swaybg,
scenefx, wlroots0.20, seatd) sudah dihapus dari rootfs HP: paket xbps, symlink
/var/service, /etc/sv/{sway,kbdhide,miko-keys,pwrkeyd,touchresize}, binary
/usr/local/bin/{miko-bar,miko-bright,miko-env,miko-float,miko-kbd,miko-keys,miko-resize-by,miko-rotate,miko-settings,miko-vol,mikowifi,pwrkeyd,touchresize},
dan config /root/.config/{sway,quickshell,swayosd,alacritty}. Yang TETAP:
miko-input (insmod mt6779-keypad), audio (miko-audio-init), netaid,
wpa_supplicant, dhcpcd, smoke-test.

Yang terpasang: gnome 48 (gnome-shell 48.7, mutter 48.7, gdm 48.0, elogind
252.39, gnome-console, xdg-desktop-portal-gnome). User sesi: hanz (uid 1000,
grup wheel/audio/video/input).

Setting yang menyalakan GNOME:

- /var/service/elogind -> /etc/sv/elogind (wajib ada; kalau cuma dbus
  activation, sv status flap "unable to change to service directory").
- /etc/gdm/custom.conf: AutomaticLoginEnable=true, AutomaticLogin=hanz,
  WaylandEnable=true. hanz tanpa password.
- /etc/pam.d/gdm-*: file lama 0 byte; paket gdm 48 menaruh versi baru sebagai
  *.new-48.0_2. Tanpa menyalin .new-* ke nama aslinya, gdm duduk diam tanpa
  greeter/sesi (gdm-session-worker tidak pernah muncul).
- /var/service/gdm -> /etc/sv/gdm; /var/service/sway dihapus.
- gnome-shell jalan di DRM mediatek via mutter/panfrost; sesi hanz di seat0.
  Screenshot lewat org.gnome.Shell.Screenshot ditolak (AccessDenied), portal
  Screenshot butuh klik izin di layar. gnome-screenshot 41 tidak menghasilkan
  file di Wayland GNOME 48.

Catatan boot: softlockup_panic=0 di /etc/sysctl.conf (cmdline bawa
softlockup_panic=1 panic=10), kernel.printk = 3 4 1 3 supaya spam wlan tidak
membanjiri console. Sesi GNOME tidak memperparah reset; reset yang tersisa
terjadi saat tulis disk berat (lihat bawah).

### Reset mendadak (belum tuntas)

Gejala: HP reset sendiri tanpa jejak panic di console serial maupun
pstore/ramoops (kosong). Tidak ada proses yang membuka /dev/watchdog walaupun
mtk-wdt start dengan timeout=31. Saat dd besar (dirty page + fsync) sistem
beku ~16 s lalu reset; dd 2 GB kadang selesai dengan jeda ping 4-6 s. Bukan
OOM (6,6 GB RAM), bukan baterai (BATADC stabil 4,17-4,19 V saat beban,
charger PG=1), bukan thermal. UFS sysfs auto_hibern8=0 + clkgate_enable=0
tidak mengubah apa-apa. Hipotesis: hang di jalur tulis UFS/jbd2 lalu hardware
watchdog (31 s, reset ~16 s setelah beku) yang me-reset.

### Aplikasi harian

- LibreOffice 26.8 (writer, calc, impress, i18n-id) terpasang; 73 paket ikut.
  `lowriter`, `localc`, `loimpress`, .desktop ada semua. Instalasi sempat
  kepotong beberapa kali oleh reset; skrip retry di laptop yang jalanin
  `xbps-install` lagi sampai exit=0.
- Sudah ada dari paket gnome/firefox: firefox, evince, gnome-calculator,
  gnome-console (kgx), totem, text editor, maps, weather, music, calendar.

### WiFi/BT di GNOME

- WiFi kelihatan di GNOME karena sekarang dipegang NetworkManager (lihat
  notes/wifi-bt.md).
- polkitd harus jalan (`/var/service/polkitd`), kalau tidak panel network
  gnome-control-center tidak bisa minta izin.
- Bluetooth belum: hci0 ada setelah conninfra_shim+btmtkbtif_unify, tapi
  power-on BT gagal (bt_open cif_open failed).

### Belum beres / catatan

- Audio GNOME: pakai **PulseAudio** (pipewire/wireplumber dicopot; wireplumber
  Void tidak punya libwireplumber-module-logind dan ALSA monitor-nya tidak
  pernah melihat card). `pulseaudio.desktop` (Exec diganti jadi
  `pulseaudio --start --exit-idle-time=-1`) autostart di sesi gdm.
  - udev: card `platform-sound` didaftarkan sebelum udevd hidup, jadi
    `/run/udev/data` tidak punya `+sound:card0` dan PA tidak melihat kartu.
    `miko-audio-init` sekarang menjalankan
    `udevadm trigger --subsystem-match=sound --action=change` sesudah udevd up.
  - Mic internal: `Capture_1` (hw:0,9) tidak punya path UCM/mixer PA.
    Routing capture diset `miko-audio-init`: Mic Type Mux=ACC, PGA L/R Mux=AIN0,
    ADC L/R Mux=Left/Right Preamplifier, MTKAIF_DMIC=Off, ADDA_UL_Mux=MTKAIF,
    UL1_CH1/CH2 ADDA_UL_CHx=on. Lalu `boot/pulse-mic.pa` (di-include dari
    `/etc/pulse/default.pa`) memuat
    `module-alsa-source device=hw:0,9 source_name=internal_mic` +
    `set-default-source internal_mic`. Source volume 100% (default 0% = hening).
- Refresh rate: panel driver sekarang mengiklankan 4 mode 720x1612
  (30/60/90/120 Hz). Clock semua mode = 193483 kHz (sama dengan link LK), fps
  diatur lewat VFP (vtotal = pclk/(fps*htotal)): 30 -> vfp 6336 (0x18c0),
  60 -> 2345 (0x929), 90 -> 1015 (0x3f7), 120 -> 349 (0x15d) di
  DSI_VFP_NL 0x14013028. Ganti mode = DRM modeset penuh, DSI poweroff/on
  (path normal `clk_set_rate(hs_clk)`), bukan handoff. Semua mode sudah
  dites lewat org.gnome.Mutter.DisplayConfig + register cocok; GNOME Settings
  -> Displays -> Refresh Rate menampilkan pilihan (30/60/90/120).
- Layar kunci GNOME: "swipe to unlock" tapi swipe tidak ngefek (touch jalan
  di luar lock screen; gesturnya belum ditelusuri).
- Hati-hati watchdog: python `echo V` ke /dev/watchdog0 men-cleared WDT_MODE_EN
  sehingga hang jadi tidak auto-reset.
