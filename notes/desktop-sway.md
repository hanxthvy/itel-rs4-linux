# Desktop: sway on the S666LN

Proven on the device: sway 1.12 renders on the panel through Panfrost, and an
alacritty 0.17 window opens inside it. Nothing exotic was needed - the hard
part was packaging, not the GPU.

## Packages

    xbps-install -Sy sway swaybg alacritty seatd mesa-dri
    xbps-install -Suy libstdc++        # see the libz3 trap below
    ln -sf /etc/sv/seatd /var/service/ # gives sway a seat via libseat

DejaVu Sans Mono ships with the base system and is enough for alacritty; the
default sway config's `$term foot` has to become `$term alacritty` unless foot
is installed too (`sed -i 's|^set $term .*|set $term alacritty|'`).

## Verify the GPU before blaming the compositor

    glmark2-es2-drm -b :duration=1

    GL_VENDOR:   Mesa
    GL_RENDERER: Mali-G57 MC2 (Panfrost)
    GL_VERSION:  OpenGL ES 3.1 Mesa 26.2.8

No Mali firmware blob is needed: Panfrost in this kernel drives the Valhall
G57 as-is. glmark2 needs a `/dev/dri/card0` to open, and this board names its
KMS device card2, so `mknod /dev/dri/card0 c 226 2` was required for the test.
Sway itself finds DSI-1 without that.

## Running it

    export XDG_RUNTIME_DIR=/run/user/0     # sway aborts without it
    WLR_RENDERER=gles2 sway

Started from a shell there is no session, so mkdir /run/user/0 with mode 700
first. Sway comes up at 360x806 on a 720x1612 panel (scale 2 is the default)
and reports the DSI-1 output over its IPC socket:

    SWAYSOCK=$(ls /run/user/0/sway-ipc.*) swaymsg -t get_outputs
    SWAYSOCK=$(...) swaymsg exec alacritty
    SWAYSOCK=$(...) swaymsg -t get_tree      # app_id "Alacritty"

The only startup error left is swaybar's tray ("Failed to connect to user
bus"), which needs a dbus user session - harmless without one.

## Traps

- **mesa-dri is not pulled in by libgbm.** Without it every EGL path fails
  with `MESA-LOADER: failed to open dri: .../dri_gbm.so: cannot open shared
  object file`, which reads like a missing GPU driver but is just packaging.
- **libstdc++ too old breaks GBM through libz3.** The loader error names
  `CXXABI_1.3.15 not found (required by .../libz3.so)`; upgrading libstdc++
  to 14.2.1 fixes it. A 13.2.0 rootfs is not enough.
- The local aarch64 mirror occasionally serves a package whose RSA signature
  fails. Retrying the same `xbps-install` fixed it both times; the archive is
  deleted after the failure, so nothing half-installed is left behind.
- `sv status seatd` prints "unable to open supervise/ok" for a few seconds
  after the symlink is created; runsvdir picks it up on its own, no `sv up`
  needed.

## Still missing for a daily driver

Hardware video decode, audio, rotation and sensors are all separate drivers.
Touch, display, GPU and keyboard-free input work.

## Autostart (runit)

`boot/sv-sway-run` is installed as /etc/sv/sway/run and symlinked into
/var/service. Two environment facts make it work, and both are silent
failures without them:

- `XDG_RUNTIME_DIR` must exist and be 0700, or sway aborts on startup.
- `HOME` is not set in the runit environment. Without it sway ignores
  `~/.config/sway/config` and reads `/etc/sway/config`, whose `$term` is
  `foot`, so `exec alacritty` in the user config never runs and no terminal
  appears. Setting HOME=/root is the fix; an absolute path to the binary is
  not enough.

Verified after a cold boot: sway supervised from pid start, DSI-1 at 360x806,
alacritty window present without anyone logging in.

## Swayfx, landscape, dan bar quickshell

Yang akhirnya dipakai di HP adalah **swayfx** (`xbps-install -Sy swayfx`,
menggantikan paket sway; binary-nya tetap `/usr/bin/sway`, `sway --version`
menjawab "swayfx version 0.6 (based on sway 1.12.0)"). Config-nya port utuh
dari laptop `omarchy-void`: kanagawa, gaps, border, animasi
`animation_duration_ms`, `blur`, `shadows`, `corner_radius`, `layer_effects`.
Yang dibuang hanya yang tidak ada di mesin ini (islet, mako, swayosd, amoeba,
chromium, code, yazi, hermes, portal pipewire) - dan `layer_effects` tinggal
untuk `mikobar` dan `fuzzel`.

Layar dipakai **landscape**:

    output DSI-1 {
        transform 90     # panelnya portrait 720x1612 -> logis 806x360 @ scale 2
        scale 2
        bg $bg solid_color
    }

`grim` mengonfirmasi hasilnya 1612x720 piksel. Kalau gambarnya terbalik, ganti
`transform 90` jadi `270`.

Bar-nya quickshell (`boot/quickshell-mikobar.qml` -> `~/.config/quickshell/mikobar/shell.qml`,
dijalankan `quickshell -c mikobar -n -d`). Isinya disesuaikan: titik workspace
yang bisa disentuh (dibaca dari `swaymsg -t get_workspaces` tiap detik), jam,
`wlan up/down`, dan dua tombol: `>_` membuka alacritty, `kb` menyalakan atau
mematikan wvkbd. Baterai tidak ada karena sgm41542 belum mendaftarkan
power_supply.

Tidak ada alacritty maupun wvkbd di autostart: keduanya dibuka dari bar, jadi
layar bersih setelah boot (sudah dicek dengan grim + vision: kanagawa polos,
bar bawah, satu titik workspace biru, "wlan up 23:52").

### Jebakan

- `pkill -f wvkbd-mobintl` **membunuh dirinya sendiri**: pola `-f` cocok dengan
  command line `sh -c "pkill -f wvkbd-mobintl || ..."` yang menjalankannya,
  jadi fallback `||` tidak pernah jalan dan keyboard tidak pernah muncul.
  Pakai `pkill -x wvkbd-mobintl`. Ini juga menimpa sesi SSH yang menjalankan
  perintah itu, yang terlihat seperti "perintahnya tidak melakukan apa-apa".
- `wvkbd-mobintl` butuh `WAYLAND_DISPLAY` di environment. Dari dalam sway/bar
  itu otomatis; dari SSH harus di-export sendiri, kalau tidak keyboardnya
  gagal tanpa pesan.
- `sway --validate` tidak bisa dipakai memeriksa config di mesin ini: ia
  mencoba membuka seat dan kalah dari sway yang sedang jalan. Untuk validasi,
  jalankan sesi sementara dengan `WLR_BACKENDS=headless`.

## Drawer aplikasi (sama seperti laptop)

Kartu popover dari mikobar, ukurannya seperempat lebar dan setengah tinggi
layar seperti di laptop, grid 3 kolom x 2 baris, dan tanpa header (judul
"Aplikasi" dibuang atas permintaan). Permukaannya **tidak** pakai `visible:` -
window popover selalu ter-map dengan `mask: Region { item: popInput }` yang
jadi 0x0 saat tertutup, jadi sentuhan lewat ke bar saat drawer tutup, dan
animasi masuknya tetap jalan. Ini yang bikin drawer sempat tidak muncul sama
sekali waktu window-nya baru dibuat saat popover dibuka.

Ikon aplikasi butuh dua hal, dan keduanya absen di rootfs ini:

- **qt6-svg**, kalau tidak ikon .svg tidak bisa dimuat sama sekali.
- **`/usr/share/icons/hicolor/index.theme` tidak ada**, jadi `QIcon::fromTheme`
  tidak menemukan apa pun di hicolor dan semua ikon jadi kotak-kotak ungu.
  Isi dengan daftar `Directories=` (48/64/128/256/scalable apps) - setelah itu
  `Alacritty.png` di tiga ukuran langsung terbaca.

`quickshell ipc` juga perlu `-c mikobar`; tanpa itu ia mencari konfigurasi
"default" dan gagal dengan "Could not find default config directory".

## Baterai (tidak ada power_supply, jadi ambil dari PMIC)

Tidak ada `/sys/class/power_supply/battery` dan driver charger sgm41542
(i2c6 0x6b) tidak mendaftarkan power_supply, tetapi MT6358 tetap mengukur
BATADC. Yang dibaca adalah `in_resistance0_raw` (channel `bat_adc`, tipe
IIO_RESISTANCE - namanya menyesatkan), dan skalanya diekspor driver iio itu
sendiri:

    mV = raw * 5400 / 32768

`/usr/local/bin/batt` mengubahnya jadi `persen charging`, dengan kurva Li-ion
(3400 mV = 0%, 4450 mV = 100%) dan bit charging dari
`/sys/class/power_supply/tcpm-source-psy-5-004e/online`. Bar memanggilnya tiap
10 detik; di bawah 15% angkanya merah.

Ini tegangan open-circuit, jadi perkiraan: saat charger baru dicabut nilainya
masih tinggi (4.478 V -> 100%), dan saat beban berat bisa terbaca ~5% lebih
rendah. Kalau terasa meleset, ubah tabel mV:persen di skrip itu, jangan di QML.

Register charger bisa dibaca mentah kalau perlu: `i2cget -y 6 0x6b 0x0b`
(0xb4 di mesin ini - bit 7 = conversion start, datanya tidak dipakai karena
skalanya tidak jelas).

## Shell (zsh, setelan laptop)

`boot/zshrc` -> `/root/.zshrc` dan `boot/zprofile` -> `/root/.zprofile`, isinya
sama dengan laptop: kanagawa, history 50k, `setopt` yang sama, completion
dengan zcompdump cache harian, prompt dua baris (`%n@%m %~` lalu `❯`) plus
RPROMPT jam, `zsh-autosuggestions` + `zsh-syntax-highlighting`.

Yang dibuang hanya yang tidak ada di HP: kipas ThinkPad, `niri-now`,
`sway-now`, `vlog`, alias llama.cpp, dan `sway-autostart.sh` di zprofile
(compositor di sini service runit). Ditambah `alias batt` untuk skrip baterai.

Pasang: `xbps-install -Sy zsh zsh-autosuggestions zsh-syntax-highlighting vim`
lalu `chsh -s /usr/bin/zsh root`. Alacritty mengambil `$SHELL` dari passwd, jadi
tidak perlu set apa pun di config terminalnya.

## Kartu Wi-Fi (modal, seperti laptop)

Ikon wifi di bar membuka kartu modal di kanan atas bar: SSID yang tersambung di
header, daftar AP dengan ikon kekuatan sinyal, gembok untuk yang profilnya belum
tersimpan, centang untuk yang aktif, dan kolom password kalau AP-nya baru.
Menyentuh baris yang sedang tersambung akan memutus koneksi, baris lain
menyambung (profil tersimpan) atau meminta password.

Backendnya `boot/mikowifi` -> `/usr/local/bin/mikowifi`, perintah dan keluaran
sama dengan versi laptop (`list` JSON, `current`, `connect`, `connect-psk`,
`disconnect`) tetapi ditulis ulang dengan awk: rootfs ini tidak punya python3
dan menambahkannya hanya untuk mem-parsing teks tab tidak sepadan. Interface-nya
`wlan0`, socket kontrol `/run/wpa_supplicant`, DHCP lewat `dhcpcd -n`.

Dua jebakan yang bikin kartunya kosong walau skripnya benar:

- **PATH runit tidak punya `/usr/local/bin`** (`/command:/usr/bin:/sbin:/bin`),
  jadi `Process` dengan `command: ["mikowifi", ...]` gagal start tanpa pesan
  apa pun di log. Dipakai path absolut di QML, dan `/etc/sv/sway/run` sekarang
  juga mengekspor PATH yang lengkap untuk shell dan aplikasi lain.
- SSID yang benar-benar tersambung dibaca dari `iw dev wlan0 link`, bukan
  `wpa_cli status`: kalau ada dua instance wpa_supplicant (runit + D-Bus),
  yang memegang socket bisa melaporkan SCANNING tanpa `ssid=` padahal link-nya
  hidup.

Password diketik dari keyboard layar (wvkbd) karena permukaan popover sudah
`Exclusive` keyboardFocus selama popover terbuka.

## Wallpaper

`/root/wallpapers/wall.jpg`, dipasang dengan `bg $wall fill` di blok
`output DSI-1`. `fill` = gambar berapa pun rasionya di-scale menutup layar
1612x720 tanpa distorsi, sisi yang lebih panjang dipotong. Ganti gambarnya cukup
timpa berkas itu lalu `swaymsg reload` (atau `pkill -x swaybg` dulu kalau
gambarnya tidak berubah karena di-cache).

## Pengelola jaringan

Footer "Kelola jaringan" di kartu wifi membuka kartu besar di tengah layar, bukan
terminal. Daftar AP-nya digeser dengan jari dan satu baris disentuh untuk
menyambung; tombol refresh dan X ada di header. Keyboard layar hanya dipakai
untuk kolom password: `pickNet` menyalakan `wvkbd` saat AP-nya belum punya
profil, dan mematikannya lagi setelah password dikirim atau kartunya ditutup.

Di laptop footer yang sama menjalankan `alacritty -e nmtui`. nmtui butuh
NetworkManager, mesin ini wpa_supplicant + dhcpcd, jadi versi TUI sempat dibuat
dan dibuang: daftar bernomor + prompt nomor memang tidak cocok untuk layar
sentuh. `mikowifi list-plain` yang tadinya melayani TUI itu ikut dihapus.

## Jam, tanggal, dan tombol power

Jam di bar keluar 2070 karena tidak ada RTC baterai yang dipercaya dan tidak ada
yang menyinkronkan waktu. Perbaikan: `ln -s /usr/share/zoneinfo/Asia/Jakarta
/etc/localtime` (sebelumnya berkas itu tidak ada sama sekali, jadi UTC) dan
`chrony` sebagai service runit. Setelah sinkron, `chronyc tracking` menunjukkan
selisih ~1,5 mikrodetik.

Tanggal sengaja **tidak** ditampilkan di bar, cukup jam. Kalau nanti perlu
format Indonesia, nama hari/bulan harus ditulis manual: Qt di mesin ini tanpa
terjemahan, jadi `Qt.formatDateTime(..., "d MMM")` keluar bahasa Inggris.

Tombol power sekarang dua gestur, diputuskan di edge release oleh
`tools/pwrkeyd.c`: klik pendek menyalakan/mematikan backlight seperti sebelumnya,
tahan >= 2,5 detik memanggil `quickshell -c mikobar ipc call power toggle` dan
memunculkan kartu Daya (Nyalakan ulang / Matikan / Batal). Daemon itu jalan
dari runit tanpa environment Wayland, jadi `XDG_RUNTIME_DIR`, `WAYLAND_DISPLAY`,
dan `HOME` di-set sendiri sebelum memanggil quickshell.

Catatan praktis: `scp` ke `/usr/local/bin/pwrkeyd` gagal dengan "Failure" kalau
daemon-nya masih jalan (ETXTBSY), jadi `sv down pwrkeyd` dulu, salin, lalu
`sv up pwrkeyd`.

## Keyboard layar (wvkbd)

Bisa dikustomisasi, tapi tidak lewat berkas konfigurasi: wvkbd cuma punya flag
command line. Semua setelan dikumpulkan di `boot/miko-kbd` ->
`/usr/local/bin/miko-kbd` (warna kanagawa, font CaskaydiaCove 11, tinggi
landscape 200, radius 6), dan tombol keyboard di bar memanggil skrip itu.
Ganti satu nilai di situ, keyboard-nya ikut.

Flag yang tersedia: `--bg --fg --fg-sp --press --press-sp --swipe --swipe-sp
--text --text-sp --alpha -R -H -L --fn`, plus `--list-layers` untuk melihat
lapisan yang ada (full, fullwide, special, specialpad, simple, dialer) dan `-l`
untuk memilihnya.

Nama key di bar kuubah jadi memanggil skrip ini; `pkill -x wvkbd-mobintl` tetap
dipakai untuk mematikan, dan itu juga jalan saat kolom password ditutup.

## pwrkeyd dan jebakan evdev

`tools/keytest.c` (diagnostik, tidak dipasang) membandingkan dua sumber status
tombol: event evdev dan `EVIOCGKEY`. Dua temuan yang mahal:

- **`evdev` di board ini tidak melaporkan tekan saat terjadi.** Tahan 3 detik
  datang sebagai press+release berjarak 1636 ms, kadang keduanya di
  milidetik yang sama. Jadi durasi harus diukur dari `EVIOCGKEY` (status
  tombol di kernel), bukan selisih timestamp event.
- **`read()` pada evdev memblokir kalau tidak ada event berikutnya**, jadi
  daemon yang membaca setelah `select` akan menggantung pada sentuhan pertama
  dan tombol power mati total. Wajib `O_NONBLOCK`, atau baca hanya sebanyak
  yang siap.

## Keyboard layar menutup sendiri

`boot/kbdhide` -> `/usr/local/bin/kbdhide`, service `kbdhide` di runit. wvkbd
adalah layer-shell surface, jadi dia tidak tahu ada sentuhan di luar dirinya;
yang dipantau adalah fokus window lewat `swaymsg -t subscribe -m '["window"]'`:

- terminal fokus (`alacritty`, `foot`, `kitty`) -> keyboard dibiarkan.
- fokus pindah ke aplikasi lain, atau ke workspace/root (app_id kosong) ->
  keyboard dimatikan.
- event `close`/`kill` -> tunggu 0.4 detik, kalau sudah tidak ada alacritty
  hidup berarti fokus jatuh ke root (sway tidak mengirim event fokus untuk
  root) lalu matikan.

Terbukti: keyboard hidup saat terminal fokus, mati saat terminal ditutup, dan
tidak ikut mati saat kartu popover bar dibuka (layer surface tidak memicu event
fokus window), jadi mengetik password wifi tetap aman.

Payload `["window::focus"]` ditolak swayfx dengan `success:false`; yang diterima
hanya `["window"]`. Jangan pakai `pkill -f kbdhide` dari sesi SSH - pola itu
cocok dengan command line SSH itu sendiri dan mematikan sesinya.

## Repo paket: HP mandiri

Awalnya HP memakai forwarder python di laptop (`/root/s666ln-work/voidproxy.py`,
10.15.19.1:8010) karena rootfs baru tidak punya CA bundle untuk https. Sekarang
`ca-certificates` sudah terpasang, jadi HP menembak repo langsung:

    /etc/xbps.d/00-repository-main.conf
    repository=https://repo-fastly.voidlinux.org/current/aarch64

Hasil ukur: `xbps-install -Sy` turun dari 23-95 detik (lewat forwarder, tanpa
cache) jadi ~2 detik. Mirror lain yang setara cepat: repo-default dan
mirrors.dotsrc.org. Forwarder di laptop sudah dimatikan; tidak ada lagi
ketergantungan ke laptop untuk urusan paket.

Catatan saat menghitung kecepatan: `xbps-install -Sy` tidak mengunduh apa pun
kalau `/var/db/xbps/aarch64-repodata` masih ada, jadi angka "0-2 detik" bisa
menyesatkan. Hapus dulu berkas itu kalau memang mau mengukur. Repodata yang
terpotong (unduhan putus) membuat xbps gagal dengan pesan menyesatkan
"failed to open repository ... Invalid argument" — hapus cache-nya lalu sync
ulang.

## Locale UTF-8

Rootfs ini lahir tanpa locale apa pun, jadi semua proses jatuh ke "C" (ASCII)
dan Qt mengeluh `Detected locale "C" with character encoding ANSI_X3.4-1968`.
Yang dipasang:

    xbps-install glibc-locales
    localedef -i en_US -f UTF-8 en_US.UTF-8
    localedef -i id_ID -f UTF-8 id_ID.UTF-8
    /etc/locale.conf -> LANG=en_US.UTF-8

`/etc/locale.conf` saja tidak cukup: sway dan semua yang dijalankannya tidak
membaca berkas itu (itu urusan login shell), jadi `LANG=en_US.UTF-8` juga
diekspor di `/etc/sv/sway/run` dan `/etc/profile`. Setelah itu peringatan Qt
hilang dan karakter multibyte tampil benar (`locale` menunjukkan en_US.UTF-8).

## Title bar jendela melayang

Perilaku sekarang: jendela tiling **tanpa** kepala (`border pixel 2`), jendela
melayang **dengan** title bar sway (`border normal 2`) yang bisa diseret jari
untuk memindahkan. Title bar dipasang di `/usr/local/bin/miko-float`, bukan lewat
`for_window`, karena CSD (Alacritty, Firefox) hanya menanggapi drag mouse dan
tidak bisa dibatasi per-status-floating lewat aturan window.

`$mod+A` sekarang menjalankan `miko-float`, bukan `floating toggle` polos: saat
jadi melayang jendelanya dikecilkan ke 80%x70% layar lalu dipusatkan, karena
`floating toggle` menyisakan ukuran tiling sehingga jendelanya tetap selebar
layar. Dua jebakan yang ditemukan:

- `resize set W H` menganggap angka pertama sebagai lebar tiling; yang berlaku
  untuk jendela melayang adalah `resize set width W height H`.
- `resize`/`border` menyasar jendela terfokus, dan fokus bisa berpindah di
  tengah urutan perintah, jadi semuanya menunjuk `[con_id=N]` yang sama.

## DPI Firefox

Layout logis 806x360 dari panel 720x1612 (transform 90, scale 2) membuat Firefox
menganggap layarnya rapat dan menggambar semuanya dua kali lipat, serasa
di-zoom. Diperbaiki dengan `layout.css.devPixelsPerPx = "1.0"` di
`user.js` profil default dan di `/usr/lib/firefox/defaults/pref/miko.js` supaya
profil baru ikut.

## Title bar jendela melayang (catatan lama)

Sway sudah bisa menggambar title bar sendiri: `default_floating_border normal`.
Config ini sempat mematikannya dengan `pixel`, jadi jendela melayang tampak tanpa
kepala dan tidak bisa diseret. Selain itu ada `for_window [app_id="Alacritty"]
border pixel 2` yang menimpanya lagi per aplikasi, jadi aturan itu dihapus.

Alacritty dan Firefox sebenarnya memakai CSD (menggambar kepala sendiri), dan
kepala CSD itu hanya menanggapi drag mouse, bukan sentuhan - itu sebabnya jari
yang menahan dan menggeser kepala Firefox tidak memindahkan jendelanya.
Keduanya dipaksa `border normal 2` supaya memakai title bar sway yang seragam. Sekarang `default_floating_border normal 2` -
title bar muncul, bisa diseret untuk memindahkan jendela, dan tebal tepinya
tetap 2 px seperti semula. Jendela tiling tetap `default_border pixel 2`.

Percobaan sebelumnya membuat header sendiri lewat quickshell (tiga titik ala
macOS) - itu dibuang: sway sudah punya, dan overlay buatan sendiri menambah satu
permukaan per jendela plus polling `swaymsg -t get_tree` tiap 700 ms yang tidak
perlu. `default_border pixel 6` yang sempat dipakai untuk mempermudah resize
sentuh juga dikembalikan ke 2 atas permintaan.

## Keyboard layar tidak lagi menyusutkan jendela

wvkbd secara default meminta exclusive zone ke compositor, jadi setiap keyboard
muncul sway menyusutkan jendela (329 -> 129 px) dan mengembalikannya saat
keyboard ditutup. Diperbaiki dengan flag `--non-exclusive` di `miko-kbd`:
keyboard melayang di atas jendela, ukurannya tidak tersentuh.

Catatan: `-O` di wvkbd **bukan** overlay, itu opsi debug untuk mencetak tombol
yang tersentuh. Flag yang benar adalah `--non-exclusive`.

Diverifikasi dengan mengukur rect jendela sebelum/sesudah keyboard dibuka-tutup:
329 -> 329 -> 329 (dulu 329 -> 129 -> 329).

## Resize dengan tiga jari

Hitbox resize di sway persis selebar border, jadi memperbesar area pegang selalu
berarti menebalkan garisnya. Jalan keluarnya bukan border:

- `tools/touchresize.c` -> `/usr/local/bin/touchresize` (service runit
  `touchresize`) membaca multi-touch dan mengubah gerak tiga jari jadi selisih
  ukuran.
- `/usr/local/bin/miko-resize-by DX DY` menyasar jendela terfokus lewat IPC
  (`resize set width W height H`) dan mengunci ukuran minimum 200x150.

Percobaan pertama menyuntikkan pointer virtual (Super + klik kanan). Itu gagal
di perangkat: kursor hasil suntikan tidak berada di atas jendela sehingga tidak
ada yang tertarik, dan sumbu geraknya terbalik. Sekarang pointer tidak dipakai
sama sekali - tidak ada `seat - cursor set` di biner.

Pemetaan sumbu (panel 720x1612, transform 90, scale 2):
`dx_logis = -dy_panel / 2`, `dy_logis = dx_panel / 2`.

Diverifikasi di perangkat: `touchresize --test` mengubah rect alacritty
644x240 -> 724x288 dengan border tetap 2 px.

Catatan lama: percobaan menebalkan border (6 px, warna gelap, transparan, hanya
saat fokus) semuanya buruk dan sudah dibatalkan.

## Tinggi title bar

Title bar 25 px terasa terlalu tebal di layar 360 px logis. Tingginya mengikuti
font sway, jadi diturunkan setengahnya: `font pango:CaskaydiaCove Nerd Font 6`
plus `titlebar_padding 5 1` dan `titlebar_border_thickness 1` -> deko 12 px.

Catatan saat menyetel: satu-satunya angka yang benar-benar mengubah tinggi deko
adalah ukuran font; `titlebar_padding` yang terlalu kecil (mis. `2 1`) tidak
mengecilkan deko melainkan membuat teksnya terpotong. Perubahan juga baru
terbaca setelah `swaymsg reload` selesai - kalau config ditulis setengah jadi,
sway menampilkan nag error dan deko sempat terbaca 0.

## Bar di atas wallpaper

Bar dulu berlatar solid `#1f1f28`, jadi wallpaper tertimbun di bagian bawah
layar. Sekarang latarnya transparan dengan selubung gelap
`Qt.rgba(0.12, 0.12, 0.16, 0.55)`: wallpaper tembus, tapi teks bar yang berwarna
terang tetap terbaca (tanpa selubung, teks `#dcd7ba` hilang di atas wallpaper
terang - wallpaper Hu Tao di sini didominasi krem).

Catatan: `exclusionMode: Normal` + `exclusiveZone: barH` tetap dipertahankan
supaya jendela tidak menutupi bar, hanya warnanya yang dibuat tembus pandang.

## Bar tetap terlihat saat fullscreen

Bar dulu `WlrLayer.Top`, dan jendela fullscreen digambar di atas layer itu -
akibatnya bar hilang seluruhnya dan tidak ada jalan keluar tanpa keyboard. Bar
sekarang `WlrLayer.Overlay`, jadi tetap ada saat ada jendela penuh layar.
Diverifikasi di perangkat dengan membandingkan tangkapan strip bawah: dengan
quickshell hidup, strip bar berubah (199 ribu piksel berbeda) dibanding saat
quickshell dimatikan.

## Modal pintasan (bar)

Keyboard layar dipakai sesekali, jadi aksi yang biasanya butuh `$mod+...`
dipindah ke kartu "Pintasan" (tombol petir di bar, popover `shrt`):

- lima tombol workspace -> `swaymsg workspace number N`
- Melayang -> `miko-float`, Penuh -> `fullscreen toggle`, Tutup -> `kill`

Ada tombol **Super** di kartu itu, dan sifatnya state: sekali tekan menyala
(latar putih), sekali lagi mati. Selama menyala, tombol nomor workspace
menjalankan `move container to workspace number N` - memindahkan jendela yang
fokus ke workspace itu, bukan berpindah ke sana. Setelah dipakai, state-nya
mati sendiri. Padanan `$mod+angka` di keyboard.

Tombol fokus (kiri/atas/bawah/kanan) dan split (`split h`/`split v`) sempat ada
lalu dibuang karena tidak terpakai - di layar sekecil ini jendela hampir selalu
satu per workspace, jadi tidak ada yang perlu difokus atau dibelah.

Title bar sway tidak punya tombol: dekorasi itu digambar sway sendiri dan tidak
ada API untuk menaruh tombol di dalamnya. Karena itu tombol tutup/melayang/penuh
ditaruh di kartu Pintasan, bukan di kepala jendela.

## Setup Hermes di HP (tanpa riwayat)

Yang disalin dari laptop hanya setelan dan kepribadian, bukan riwayat sesi:

- `config.yaml` (13 baris): blok `model` apa adanya - `frontend_dev`, provider
  `custom`, `base_url https://9r.hanxthvy.my.id/v1`, api_key 9router, context
  330k - plus `agent` (max_turns, reasoning_effort, image_input_mode) dan
  `display.interface: cli`.
- `.env` (14 kunci, mode 600) dan `SOUL.md` (16 KB).
- `skills/` (20 entri, 12 MB) dan `memories/{MEMORY,USER}.md`.

Tidak disalin: `state.db`, `sessions/`, `.hermes_history`, cache. Sesi percobaan
setelah verifikasi dihapus supaya HP mulai bersih.

Verifikasi: `hermes chat -q` di HP menjawab lewat 9router (model frontend_dev),
`hermes config get model.default` = frontend_dev, dan `USER.md` termuat.

Jebakan: `hermes chat` menyalakan gateway sesi (`--sessions-only --idle-exit`)
yang memegang WAL `state.db`. Menghapus `state.db` selagi gateway itu hidup
membuat pesan berikutnya gagal dengan `storage_unavailable` (doctor menyebut
"retired WAL generation held by PID ..."). Perbaikannya: matikan gateway
(`kill <pid>`, atau `hermes gateway stop`), hapus sisa lock `state.db.*.lock`,
lalu jalankan `hermes` lagi - `state.db` dibangun ulang otomatis. Jangan hapus
`state.db` selagi gateway jalan.


## Potret

Dulu `output DSI-1 { transform 90; scale 2 }` untuk landscape 806x360. Sekarang
`transform 0` dengan scale 2 -> area logis 360x806 (potret), tanpa mengubah
apa pun di hardware: panelnya memang 720x1612 asli potret.

Efek samping yang ikut disetel:

- Kartu popover yang dulu dihitung dari lebar landscape jadi sempit, jadi
  `potret` (width < height dari `Quickshell.screens[0]`) memilih pembagi lain:
  drawer 0.62 lebar, kartu wifi 0.92, kartu Pintasan 336 px.
- `touchresize` memetakan sumbu 1:1 sekarang (`dx/2`, `dy/2`); untuk landscape
  rumusnya dulu `dx = -dy/2`, `dy = dx/2`.
- `miko-float` tetap persen dari output, jadi jendela melayang sekarang
  288x552 di tengah.

## WiFi tidak ikut hidup setelah reboot

Gejalanya: bar menunjukkan wifi tersambung tapi ping gagal. Penyebabnya
`wpa_supplicant` dan `dhcpcd` cuma jalan manual - tidak ada di `/var/service` -
jadi setelah reboot tidak ada asosiasi/IP/route/DNS.

Yang dipasang supaya ikut boot:

    ln -sf /etc/wpa_supplicant/wpa_supplicant.conf \
           /etc/wpa_supplicant/wpa_supplicant-wlan0.conf
    ln -sf /etc/sv/wpa_supplicant /var/service/wpa_supplicant
    ln -sf /etc/sv/dhcpcd        /var/service/dhcpcd

Skrip run wpa_supplicant Void mencari berkas bernama
`wpa_supplicant-<iface>.conf`; karena yang ada cuma `wpa_supplicant.conf`,
namanya perlu di-symlink dulu. Setelah kedua service naik: wlan0 dapat
192.168.1.6, default route lewat 192.168.1.1, resolv.conf dari dhcpcd, dan
`ping -I wlan0 google.com` jalan.

Catatan: setelah service dinyalakan, wpa_supplicant memilih AP terkuat di antara
yang tersimpan, jadi sekarang tersambung ke "Hanzu", bukan "kasir".

## WiFi putus setelah ganti AP (unreachable)

Gejala: setelah ganti jaringan lewat kartu wifi, wlan0 tetap tersambung
(`wpa_state=COMPLETED`) tapi tanpa IPv4, jadi ping/ssh putus.

Dua perbaikan:

1. `mikowifi` sekarang punya `dhcp_up`: menunggu `wpa_state=COMPLETED` (maks
   12 detik), lalu `dhcpcd -n wlan0` sampai 3 kali, lalu `sv restart dhcpcd`
   dan menunggu 8 detik lagi. Sebelumnya `dhcpcd -n` dipanggil tepat setelah
   `select_network`, saat wpa masih SCANNING - lease diminta ke AP lama/tidak
   ada, dan tidak pernah diulang.
2. Service runit baru `netaid` (`/usr/local/bin/netaid`): tiap 10 detik, kalau
   wlan0 COMPLETED tapi tanpa inet, minta DHCP; tiga kali gagal -> restart
   `dhcpcd`. Ini jaring pengaman terlepas dari jalur mana jaringan diganti.

Diuji: `mikowifi connect kasir` -> 17s dapat IP, ping 0% loss; lanjut ke
Hanzu -> 14s dapat IP, ping 0% loss. `ip addr flush dev wlan0` -> pulih dalam
16 detik oleh netaid.

## Audio: belum bisa (driver belum ada)

`/proc/asound/cards` kosong dan `/dev/snd` cuma berisi timer. Yang ditemukan:

- Kernel 7.3.3 hasil build sendiri punya `CONFIG_SND_SOC_MT6358=y` (codec di
  PMIC), tapi semua driver platform MediaTek (AFE) mati dan `SND_SIMPLE_CARD`
  juga mati.
- Pohon 7.3.3 tidak punya driver AFE untuk MT6789 sama sekali: `sound/soc/mediatek/`
  hanya mt2701..mt8365, tidak ada mt6789; bindings sound juga tidak menyebut
  mt6789. `mt6789.dtsi` cuma punya `afe: syscon@11210000` (syscon jam), bukan
  node audio.
- DT board kita tidak punya node sound.

Jadi speaker bisa bunyi kalau ada driver AFE MT6789 + mesin kartu (mt6366 codec
sudah ada). Itu port driver baru, bukan perbaikan setelan. Catatan: tombol
volume di `mtk-pmic-keys` saat ini terlaporkan sebagai KEY_COMMA/KEY_DOT (51/52),
bukan KEY_VOLUMEUP/DOWN - perlu dibetulkan di DT kalau audionya sudah ada.

## Dua mode: desktop dan ponsel

`miko-mode desktop|phone` (`/usr/local/bin/miko-mode`):

- menulis `output DSI-1 transform 90` (desktop, 806x360) atau `transform 0`
  (ponsel, 360x806) ke `/root/.config/sway/mode.conf`, lalu `swaymsg reload`
- mematikan quickshell dan menjalankannya lagi dengan config yang cocok:
  `mikobar` (desktop) atau `miko-phone` (ponsel)
- sumber lingkungan sesi (`WAYLAND_DISPLAY`, `SWAYSOCK`,
  `DBUS_SESSION_BUS_ADDRESS`) dari `/usr/local/bin/miko-env`, jadi tetap jalan
  walau dipanggil dari shell bersih atau dari QML

Masuk ke ponsel: tombol "Mode ponsel" di kartu Pintasan (mikobar) atau tile
"Desktop" di quick settings (miko-phone).

### Mode ponsel (`/root/.config/quickshell/miko-phone/shell.qml`)

- Bar atas 28 px: jam, ikon wifi, baterai persen. Ketuk bar -> quick settings.
- Layar utama bersih (wallpaper + pegangan "Laci aplikasi"), ketuk di mana saja
  untuk buka laci.
- Laci aplikasi ala Android: grid 4 kolom dari `DesktopEntries.applications`,
  scroll, ketuk = jalankan lalu laci tertutup.
- Quick settings: tile WiFi (ip link set wlan0 up/down + dhcpcd -n), Desktop,
  Terang -/+ (tulis `/sys/class/backlight/ft8057s-backlight/brightness`),
  dan daftar notifikasi.
- Navigation bar bawah 44 px: back (tutup laci/QS, else swaymsg kill), home
  (layar utama), recents (`swaymsg workspace back_and_forth`).
- Notifikasi: `NotificationServer` (Quickshell.Services.Notifications). Di
  quickshell 0.3.2 `trackedNotifications` tetap kosong walau sinyal
  `notification` datang, jadi daftar disimpan sendiri (`root.notifView`, objek
  polos buat Repeater + ref untuk `dismiss()`).
- IPC buat uji: `quickshell -c miko-phone ipc call phone qs|close|drawer|home|notifCount|lastNotif`.

### D-Bus sesi

Sway dijalankan tanpa DBUS_SESSION_BUS_ADDRESS sehingga server notifikasi
quickshell tidak bisa mendaftar. `sv-sway-run` sekarang `eval $(dbus-launch
--sh-syntax)` kalau variabel itu kosong. Tanpa ini notify-send gagal dan
notifikasi tidak masuk. `libnotify` dipasang untuk notify-send (uji saja).

Catatan lapisan layer-shell: urutan pemanggilan di file QML menentukan
tumpukan di layer yang sama. Laci (drawer) dan quick settings dua-duanya
WlrLayer.Overlay, jadi blok drawer harus ditulis SEBELUM blok QS; kalau
terbalik, laci menutupi lembar quick settings.

### Workspace ponsel: hp dan app

`miko-mode phone` menulis ke mode.conf:

    output DSI-1 transform 0
    for_window [app_id=".*"] move container to workspace app, workspace app
    for_window [class=".*"] move container to workspace app, workspace app
    workspace app layout tabbed

Kerjanya: layar utama = workspace "hp" (selalu kosong), aplikasi = workspace
"app" (tabbed). Jendela baru langsung pindah ke app dan fokus ikut pindah,
jadi layar utama tidak pernah tertutup jendela. `miko-mode desktop` kembali ke
workspace 1 + transform 90.

Navigation bar (44 px, tombol 92x44):

- back  : tutup laci/QS dulu kalau terbuka; kalau tidak, `swaymsg kill` tutup
          jendela terfokus; di layar utama diam saja
- home  : `swaymsg workspace hp` (aplikasi tetap hidup di app)
- recents: `swaymsg workspace back_and_forth` (hp <-> app)

Shell memantau workspace fokus (poll `swaymsg -t get_workspaces` tiap 700 ms)
lewat IPC `quickshell -c miko-phone ipc call phone ws`; layar utama cuma
tampil kalau workspace fokus = "hp".

Catatan: `assign [app_id=".*"] app` cuma memindahkan jendela tanpa memindah
fokus, jadi pakai `for_window ... move container to workspace app, workspace app`.
