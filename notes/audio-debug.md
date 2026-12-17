# Audio S666LN: jalur lengkap, dan jebakan yang sudah pernah kena

Dokumen ini ditulis supaya tidak mengulang debug dari nol. Setiap poin di bawah
pernah bikin speaker bisu, dan semuanya terukur di device ini.

## Urutan yang benar untuk menyalakan speaker

1. **Modul** (dimuat `/usr/local/bin/miko-audio-init`, dipanggil service `audio`):
   `snd-soc-mtk-common`, `snd-soc-mt6358`, `snd-soc-rt5512`, `snd-soc-mt6789-afe`,
   `mt6789-mt6366`. Tanpa mereka PCM menolak dibuka: *no backend DAIs enabled*.
2. **Routing ALSA** (masih di init yang sama): `ADDA_DL_CH1 DL1_CH1`,
   `ADDA_DL_CH2 DL1_CH2`, `ADDA_DL_CH1 DL12_CH1`, `ADDA_DL_CH2 DL12_CH2` = on;
   `HPL Mux`/`HPR Mux` = `Audio Playback`.
3. **Volume**: `ADDA_DL_GAIN` (jalur speaker) dan `Headphone Volume` /
   `Lineout Volume` (kontrol non-simple, wajib `cset name=...`).
4. **Amp eksternal**: sekarang dipegang driver `fs210x` (lihat bagian FS1599
   di bawah). Service `spk-amp` dan `gpioset` manual sudah TIDAK dipakai dan
   dihapus: menahan GPIO151 dari userspace justru bertabrakan dengan driver
   (`Device or resource busy`), dan pin yang dipegang `gpioset` akan dilepas
   begitu prosesnya mati.

Verifikasi cepat (register saat playback, hw:0,0):

    0x1121004c (AFE_DL1_CON0)      harus 0x0e313020 (48k) / 0x0c313020 (44,1k)
    0x11210108 (ADDA_DL_SRC2_CON0) harus 0x73001803

Kalau keduanya `0x20`, jalur ADDA tidak diprogram → dijamin bisu walau PCM
terlihat jalan (`hw_ptr` tetap maju).

## Jebakan yang sudah memakan waktu (jangan diulang)

- **Jangan mengganti isi `mt6789_general_rate_transform()` dengan "tabel
  hardware"** (0,1,2,4,5,6,8,9,10,...). Percobaan itu membuat AFE_DL1_CON0 dan
  ADDA_DL_SRC2_CON0 tetap 0x20 → speaker bisu total. Enum standar
  `MTK_AFE_RATE_*` yang benar untuk jalur ini.
  Kecepatan playback yang salah BUKAN dari fungsi itu: `audio_sel` hanya punya
  parent 26 MHz tetap, jadi DAC tidak pernah dapat 22,5792/24,576 MHz.
  Perbaikan kecepatan harus di sisi clock.

- **Jangan pakai `alsactl store`/`alsactl restore` untuk volume.** Restore
  memulihkan SEMUA kontrol, termasuk switch routing yang baru diset beberapa
  baris sebelumnya, jadi speaker balik hening. Simpan persen saja di
  `/var/lib/miko-vol` dan setel `ADDA_DL_GAIN` dari angka itu.

- **`amixer sset Headphone 18` tidak pernah berhasil.** Kontrolnya bernama
  `Headphone Volume` dan bertipe non-simple; `sset` gagal diam-diam, volumenya
  tetap 0, dan dmesg menampilkan `headset_volume_ramp(): from 18, to 0`.
  Pakai `amixer cset "name=Headphone Volume" 18` (numid=267).

- **Amp di DT salah alamat.** Vendor: `foursemi,fs15xx` di `i2c4 0x34`
  (`fs15xx_pa@34`) dan `i2c7 0x35`. DT mainline kita menaruh
  `richtek,rt5512` di `speaker_amp@5c`, yang tidak pernah bind:
  `rt5512_i2c_probe: chip id check fail`. Amp yang benar ada di 0x34/0x35 dan
  dikendalikan manual (lihat langkah 4).

- **Amp butuh GPIO enable, bukan cuma register.** Tanpa GPIO151 HIGH, chip
  mati: `i2cget` semua 0x00 dan tulisan 0x0e=0x0300 hilang lagi setelah
  playback berhenti. Ini gejala yang paling sering disalahartikan sebagai
  "routing ALSA salah".

- **Capture (hw:0,9) bisa "Invalid argument".** Kalau itu terjadi, catat
  saja: pengukuran akustik jadi tidak mungkin, dan debug harus lewat register.

## Kalau audio mati lagi, periksa berurutan

1. `cat /proc/asound/cards` → kartu `mt6789-mt6366` ada?
2. `sv status audio spk-amp` → dua-duanya `run`?
3. `i2cget -y 4 0x34 0x0e w` → `0x0300`? kalau `0x00`, amp mati (GPIO/reg).
4. Playback berjalan lalu baca `0x1121004c` dan `0x11210108` → bukan `0x20`.
5. `amixer cget numid=267` → `18,18`, dan `ADDA_DL_GAIN` > 0.

Catatan riwayat: audio sempat jalan dengan commit `cab18ec`. Semua regresi
setelahnya berasal dari (a) penggantian rate transform, (b) `alsactl restore`,
(c) amp tidak pernah di-enable.

## Akar sebenarnya speaker bisu: jalur LoudSPK PMIC + amplifier tanpa driver

Rantai yang benar di board ini bukan ADDA mode headphone, melainkan:

    DACL/DACR -> HPL/HPR Mux = "LoudSPK Playback" -> LINEOUT L/R HSSPK
              -> amplifier luar (GPIO151 enable) -> speaker

Bukti DAPM saat playback (yang harus semuanya `On`):

    DACL: On  in 1 out 3
    HPL Mux: On  in 1 out 3
    LINEOUT L HSSPK: On  in 1 out 1
    gpio-151 ... out hi

Tiga kesalahan yang membuat hening:

1. `HPL Mux`/`HPR Mux` diset `Audio Playback` (mode headphone). Di mode itu
   pin HP masih proteksi short-circuit, jadi amplifier tidak dapat sinyal.
   Harus `LoudSPK Playback`.
2. `gpio-151` (pin `enable` amplifier) LOW. Pin ini tidak pernah dipegang
   siapa pun setelah reboot, jadi amplifier mati - dan semua register I2C-nya
   terbaca 0x00, tulisan `0x0e=0x0300` hilang lagi.
3. `i2c4 0x34` tidak punya driver. Node DT `amp_main` masih `disabled` dan
   mainline tidak punya driver `foursemi,fs15xx`, sehingga chip tidak pernah
   di-unmute.

Perbaikan permanen: driver minimal `sound/soc/codecs/fs15xx.c`
(`foursemi,fs15xx`) yang mengambil `enable-gpios` dan menulis `0x0e = 0x0300`
saat probe, node DT `amp_main` di `i2c4 0x34` diaktifkan, dan
`miko-audio-init` memakai mux `LoudSPK Playback` + `Lineout on`.

Catatan: node `spk: speaker_amp@5c` (`richtek,rt5512`) warisan DTBO vendor
dimatikan - tidak ada chip yang ACK di 0x5c pada board ini.

## Cara memeriksa tanpa speaker (tanpa telinga)

`devmem <addr>` (TANPA argumen kedua) untuk baca register AFE. Keadaan sehat
saat playback 48k: `0x1121004c = 0a313020`, `0x11210108 = 73001803`.
DAPM: `/sys/kernel/debug/asoc/mt6789-mt6366/mt6358-sound/dapm/*` - cari baris
`DACL`, `HPL Mux`, `LINEOUT L HSSPK`; semuanya harus `On` selama playback.

## Jebakan alat ukur (ini yang paling mahal)

`devmem` di image ini sintaksnya **`devmem <addr> [value]`** — argumen kedua
adalah NILAI YANG DITULIS, bukan lebar akses. `devmem 0x1121004c 32` berarti
"tulis 0x20 ke 0x1121004c", bukan "baca 32-bit". Akibatnya register AFE
tertimpa 0x20 dan aku sempat menyimpulkan "jalur ADDA tidak diprogram" padahal
itu tulisan sendiri.

Baca selalu dengan: `devmem 0x1121004c` (tanpa argumen kedua).
Nilai sehat saat playback 48k: `0a313020`, dan `0x11210108` = `73001803`.

## Kecepatan playback: angka yang benar

Diukur dengan file raw 5 detik (960000 byte, S16_LE 48k stereo) lewat `aplay`:

    enum MTK_AFE_RATE_* (upstream)  -> 1,30 s  (3,8x terlalu cepat)
    tabel hardware (0,1,2,4,5,6,8,9,10,...) -> 5,18 s  (benar)

Jadi tabel hardware itu WAJIB. Jangan dikembalikan ke enum.

## Sisa yang belum beres

- Chip amp `foursemi,fs15xx` di `i2c4 0x34` / `i2c7 0x35` belum punya driver
  mainline. Yang kita punya hanya `richtek,rt5512` (alamat salah, tidak bind).
  Upstream punya `sound/soc/codecs/fs210x.c` + `fs-amp-lib.h`, dan ada patch
  foursemi yang menambah dukungan fs15xx; itu jalur berikutnya kalau suara
  masih tidak keluar walau GPIO enable dan routing sudah benar.

## Pin reset touch (GPIO152) dan proses gpioset liar

Percobaan menyalakan amplifier dengan `gpioset` bisa meninggalkan proses yang
menahan pin. Di board ini yang paling berbahaya GPIO152: itu `reset-gpios` touch
(active low). Kalau ditahan LOW, driver touch gagal probe dengan

    ft8057s-spi spi0.0: error -EBUSY: no reset gpio
    ft8057s-spi spi0.0: probe with driver ft8057s-spi failed with error -16

dan IC touch tidak pernah keluar dari reset, sehingga sentuhan mati total
padahal `/proc/bus/input/devices` masih memperlihatkan `ft8057s-touch`.

Obatnya: `pkill -x gpioset`, lalu bind ulang perangkat SPI

    echo spi0.0 > /sys/bus/spi/drivers/ft8057s-spi/bind

(`smoke-test` sekarang memeriksa dua hal ini: tidak ada proses gpioset liar,
dan `spi0.0` punya driver.)

Aturan: jangan memakai `gpioset` untuk pin yang dipakai driver lain. Untuk
amplifier, pin enable sudah diambil driver fs15xx lewat `enable-gpios`.

## Amplifier board ini menerima I2S3, bukan analog

Vendor memakai `mediatek,spk-i2s = <3 0>`; amplifier (foursemi fs15xx,
i2c4 0x34) mengambil data dari I2S3, bukan dari pin HP/Lineout PMIC. Konsekuensi:
routing LoudSPK + DACL On hanya membuat DAC PMIC berbunyi di pin HP - tidak
sampai ke speaker.

Supaya backend I2S3 benar-benar jalan perlu DUA hal:

1. Route DPCM di machine card: `{"I2S3", NULL, "DL1"}`. Tanpa ini widget I2S3
   tetap `Off` walau DL1 sedang main; dengan route ini DAPM melaporkan
   `I2S3: On in 1 out 1` selama playback.
2. Pinmux pin I2S3. **Ini yang masih kurang di mainline**: driver
   `drivers/pinctrl/mediatek/pinctrl-mt6789.c` tidak punya satu pun pin audio,
   dan `pinmux-pins` untuk GPIO50-53 masih `MUX UNCLAIMED`. Jadi I2S3 berjalan
   di level controller tetapi belum tentu keluar ke pin.

Selama pinmux belum ada, menulis register amplifier tidak akan menolong:
chip sudah hidup (`i2c4 0x34` menjawab, `0x02 = 0x24`), pin enable HIGH, tetapi
tidak ada clock/data yang datang.

Catatan driver: chip ini register 8-bit (`reg_bits=8, val_bits=8`). Percobaan
menulis "unmute 0x0300" dengan `val_bits=16` menimpa dua register sekaligus,
jadi driver sengaja tidak menulis register apa pun - cukup pin enable.

## Pinmux I2S3: driver pinctrl mainline tidak punya pin audio

`pinmux-functions` untuk `pinctrl-paris` MT6789 tidak memuat satu pun fungsi
I2S3, jadi grup pin dari DT tidak pernah dipakai (walaupun `pinctrl-names`
sudah benar dan `pinmux-pins` tetap `MUX UNCLAIMED`).

Yang bekerja: tulis register `GPIO_MODE` langsung. Pin 48..55 berada di
`0x10005360`, 4 bit per pin (pin 48 = bit 0, 50 = bit 8, 51 = bit 12,
52 = bit 16). Nilai sehat di board ini: `0x00022244`
(pin 48/49 mode 4 dari bootloader, pin 50/51/52 mode 2 = I2S3).

Untuk pin-pin lain, tabel rentangnya ada di
`drivers/pinctrl/mediatek/pinctrl-mt6789.c` (`mt6789_pin_mode_range`):
rentang 8 pin per register, jarak antar register 0x10.

Sekarang `miko-audio-init` mengerjakan mux ini setiap boot, dan
`smoke-test` memeriksa bit-nya (`pinmux I2S3`).

## Supaya tidak hilang lagi: semua di git dan di image

- Sumber driver audio di repo: `drivers/audio/*.c` (AFE/machine) dan
  `drivers/codecs/foursemi/fs15xx.c`, `drivers/codecs/richtek/rt5512.c`.
  `tools/build-s666ln.sh` menyalinnya ke pohon kernel setiap build dan
  menambahkan entri Kconfig/Makefile yang diperlukan.
- Modul audio dibangun dan dimasukkan ke initramfs: `/ko/audio/*.ko`
  (mtk-common, mt6358, fs15xx, afe, mt6366). `miko-audio-init` memuat dari
  `/ko/audio` lebih dulu, `/lib/modules` hanya cadangan.
- `boot/init` sekarang menyalin `/ko` ke rootfs dengan `cp -a`, bukan `cp -an`.
  Dengan `-n` modul baru tidak pernah menggantikan yang usang, dan dulu itu
  sebabnya fitur yang sudah jalan bisa "hilang" tanpa jejak di git.

## FS1599: kenapa audio akhirnya bisa keluar (17 Des 2026)

Chip di `i2c4 0x34` melaporkan dirinya FS1599 (FS2104-compatible), jadi driver
mainline `fs210x` dipakai, bukan driver buatan sendiri. Tiga bug berlapis yang
bikin speaker bisu walau semuanya "terlihat benar":

1. **Tidak ada dai_link amplifier.** Mainline tidak punya link `Speaker Codec`
   milik vendor, jadi DAI amp tidak pernah `hw_params`/`trigger`. Perbaikan:
   amp ditempelkan ke backend `Hostless_ADDA_DL_I2S_OUT`
   (`snd_soc_of_get_dai_link_codecs` dari subnode `mediatek,speaker-codec`,
   balikan `-EPROBE_DEFER` diteruskan supaya kartu coba lagi).
2. **Polaritas reset terbalik.** `reset-gpios` GPIO151 harus `GPIO_ACTIVE_LOW`.
   Dengan ACTIVE_HIGH, `gpiod_set_value(0)` justru menahan chip di reset:
   semua register baca 0x00 dan semua tulisan ditolak, tapi chip tetap
   menjawab I2C (0x0f = 0x34), jadi mudah disalahartikan sebagai "chipnya beda".
3. **Regmap cache.** `REGCACHE_MAPLE` membuat tulisan probe/playback hanya
   masuk memori: regmap debugfs menunjukkan `0x11 = 0x0300` padahal I2C asli
   `0x0000`. Dengan `REGCACHE_NONE` tulisan langsung sampai ke chip.

Urutan start-up yang dipakai (vendor, ditulis di probe selama chip belum
di-lock): `0x1f = 0xCA91` (unlock) -> `0xc0 = 0x0010` -> `0x10 = 0x0000` ->
volume `0x39`/`0x3a = 0x9E40` -> `0x17 = 0x9000` (48k) -> `0x11 = 0x00C0`
(play) -> `0xc0 = 0x0000`. `0x1f` sengaja TIDAK dikunci kembali: kalau
di-lock, `amixer` tidak bisa mengubah volume dan gagal diam-diam.

Catatan diagnostik: `0x03` (DEVID) terbaca `0x0001` saat chip hidup normal dan
`0x000D` pada keadaan lain; deteksi menerima keduanya. Firmware vendor
`fs1599.fsm` ditolak `fs-amp-lib` (checksum, bukan format `fs_fwm`) - probe
tetap lanjut tanpa scene, dan suara keluar normal.
