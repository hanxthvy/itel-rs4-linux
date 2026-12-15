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

## Geser jendela dengan dua jari

Sway menggeser jendela lewat `floating_modifier` ($mod = Super) yang ditahan
sambil drag, dan layar sentuh tidak punya tombol Super. `bindgesture` juga tidak
menolong: itu hanya untuk touchpad, bukan touchscreen.

Jalan yang dipakai: `tools/touchmove.c` -> `/usr/local/bin/touchmove`, service
runit `touchmove`, membaca multi-touch langsung dari `/dev/input/event1`. Begitu
dua jari bergerak lebih dari 24 px, daemon menegakkan `KEY_LEFTMETA`, menekan
`BTN_LEFT`, lalu mengirim gerak relatif lewat uinput; satu jari tidak
diapa-apakan, jadi sentuhan biasa tetap milik aplikasi.

Jalur suntikannya sudah diverifikasi di perangkat: `touchmove --test` menggeser
jendela alacritty dari rect (1,-2) ke (119,57), persis perilaku mod+drag.
Kartu "Jendela" yang sempat dibuat lewat tombol bar dihapus lagi karena
gesture ini yang dipakai.

Dua koreksi penting yang muncul saat dicoba di perangkat:

- **Kursor virtual tidak ada di atas jendela.** Pointer uinput hanya bergerak
  relatif, jadi titik awalnya di tempat terakhir. Sekarang saat gesture mulai,
  kursor dipindah ke titik jari dengan `swaymsg seat - cursor set lx ly`
  (panel portrait 720x1612, transform 90, scale 2 -> `lx = py/2`, `ly = px/2`).
- **Sway tidak menggeser jendela tiling dengan mod+drag** - hanya jendela
  melayang. Jadi gesture ini menjalankan `swaymsg floating enable` pada jendela
  yang fokus dulu, baru menekan Super+klik kiri. Akibatnya jendela tetap
  melayang setelah digeser, sama seperti mod+drag di desktop.

Catatan: selama menggeser, panel tetap mengirim sentuhan ke aplikasi di bawah
jendela, jadi aplikasi bisa ikut menggulir. Kalau mengganggu, langkah
berikutnya adalah menelan event di driver touch saat dua jari aktif.
