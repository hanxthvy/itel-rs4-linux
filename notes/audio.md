# Audio: AFE -> I2S3 -> FS1599 -> speaker

Jalur suara di S666LN. Semua yang di bawah ini terukur di device; kalau speaker
bisu lagi, jalankan daftar "kalau bisu" di bagian paling bawah sebelum menyentuh
apa pun.

## Rantai

    app -> ALSA hw:0,0 (Playback_1) -> AFE DL1 -> I2S3 (GPIO50/51/52)
        -> amplifier FourSemi FS1599 di i2c4 0x34 (driver fs210x)
        -> speaker

Vendor memakai `mediatek,spk-i2s = <3 0>`, jadi bukan lewat jalur analog PMIC.

## Tiga hal yang harus benar supaya ada suara

1. **Routing ALSA** (dikerjakan `miko-audio-init` tiap boot):
   - `ADDA_DL_CH1 DL1_CH1`, `ADDA_DL_CH2 DL1_CH2`, `ADDA_DL_CH1 DL12_CH1`,
     `ADDA_DL_CH2 DL12_CH2` = on
   - `HPL Mux` / `HPR Mux` = `LoudSPK Playback`
   - `Lineout` on, `Lineout Volume` 12, `Headphone Volume` 18
   - DAPM: `I2S3_CH1 DL1_CH1` on, `Ext_Speaker_Amp` on
   - `ADDA_DL_GAIN` dari `/var/lib/miko-vol` (default 60)
   Jangan pakai `alsactl restore`: itu mengembalikan semua kontrol termasuk
   switch routing, dan speaker jadi hening.

2. **Pinmux I2S3**: GPIO50 = I2S3_DO, GPIO51 = I2S3_BCK, GPIO52 = I2S3_LRCK
   (mode 2, diambil dari DTBO vendor `aud_gpio_i2s3_on`).
   `pinctrl-mt6789` mainline tidak punya grup/fungsi audio, jadi `miko-audio-init`
   menulis register langsung:

       0x10005360  GPIO_MODE pin 48..55, 4 bit per pin (pin 50 bit 8, 51 bit 12, 52 bit 16)
                   nilai benar: 0x00022244

   PENTING: jangan taruh `pinctrl-names`/`pinctrl-0` untuk I2S3 di node
   `&afe_sound` (state "off" yang jadi default dipakai AFE saat runtime-suspend
   dan mengembalikan pin ke mode 0). Sudah dihapus dari dts.
   Masih ada yang me-reset `GPIO_MODE` ke `0x44` setelah boot (belum ketemu
   pelakunya), jadi `sv-audio-run` sekarang menjalankan
   `miko-audio-init watch` yang memasang ulang `amux()` tiap 30 detik.
   Jebakan yang bikin watchdog ini diam-diam tidak jalan: PATH runit tidak
   memuat `/usr/local/bin`, padahal `devmem` ada di situ. Skrip sekarang
   menambahkan PATH sendiri.

3. **Amplifier**: driver mainline `fs210x` + tiga patch lokal
   (`drivers/codecs/foursemi/fs210x.c`):
   - deteksi FS1599: DEVID mentah `0x0001` (chip hidup normal) dan `0x000D`
     diterima sebelum pengecekan `HI_U16` (FS2104/FS2105S pakai byte tinggi)
   - `cache_type = REGCACHE_NONE`: dengan cache, semua tulisan probe/playback
     hanya masuk memori (regmap debugfs `0x11 = 0x0300`, I2C asli `0x0000`)
     dan chip tidak pernah diprogram
   - `reset-gpios` GPIO151 **ACTIVE_LOW**. ACTIVE_HIGH menahan chip di reset:
     semua register terbaca 0x00 dan semua tulisan ditolak, padahal I2C masih
     menjawab (0x0f = 0x34) - gampang disalahartikan "chipnya lain"
   - dai_link: mainline tidak punya `Speaker Codec` milik vendor, jadi
     `mt6789-mt6366.c` menempelkan amp ke backend `Hostless_ADDA_DL_I2S_OUT`
     (`snd_soc_of_get_dai_link_codecs`, `-EPROBE_DEFER` diteruskan)
   - tanpa trigger DAI, probe menulis sendiri urutan start-up vendor:
     `0x1f = 0xCA91` (unlock), `0xc0 = 0x0010`, `0x10 = 0x0000`,
     volume `0x39`/`0x3a = 0x9E40`, `0x17 = 0x9000` (48 kHz),
     `0x11 = 0x00C0` (play), `0xc0 = 0x0000`. `0x1f` sengaja tidak dikunci
     kembali, kalau di-lock `amixer` tidak bisa mengubah volume.

   Firmware vendor `fs1599.fsm` (1896 B) ikut dikirim di image tapi ditolak
   `fs-amp-lib` (checksum, bukan format `fs_fwm`); probe lanjut tanpa scene dan
   suara tetap keluar. `snd-soc-fs15xx` (driver minimal lama) masih dibangun dan
   dimuat, tidak mengganggu karena node DT sudah `foursemi,fs2105s`.

## Volume

- Kontrol: `ADDA_DL_GAIN` (simple control, 0..65535 = 0..100%).
- `miko-vol up|down|mute` (dipanggil `miko-keys` yang membaca evdev keypad):
  5% per langkah, `flock` di `/run/miko-vol.lock`, baca gagal = tidak mengubah
  apa pun (dulu dianggap 0 sehingga volume lompat ke 0), `mute` ingat nilai
  sebelumnya di `/var/lib/miko-prev`.
- Persen ditulis ke `/run/miko-osd` untuk pill OSD quickshell.

## Kalau bisu lagi (urut)

    cat /proc/asound/cards                      # mt6789-mt6366 ada?
    sv status audio                             # run?
    devmem 0x10005360                           # harus 0x00022244 (kalau 0x44: amux)
    amixer -c 0 sget ADDA_DL_GAIN               # > 0%
    dmesg | grep fs210x                         # 'FS1599 detected', 'fs1599 start_up: 0'
    i2ctransfer -f -y 4 w1@0x34 0x11 r2         # 0x00 0xc0 (play) setelah probe
    gpio-151 harus out hi (ACTIVE LOW)
    saat diputar: head -1 .../dapm/I2S3 -> "I2S3: On in 1 out 1"

Amp di `i2c7 0x35` (node DT kedua) tidak ada chip di board ini; scan bus 7 kosong.

## Tes tanpa telinga

    tools/push-audio.sh                     # tone 60 Hz 10 s ke speaker
    tools/push-audio.sh file.wav            # atau berkas sendiri

Di device: `aplay -q /tmp/play.wav`. Frekuensi tes pakai 60-240 Hz, bukan 440.

## Jebakan alat ukur

`devmem <addr> [value]` - argumen kedua adalah NILAI yang ditulis, bukan lebar
akses. Baca selalu tanpa argumen kedua. `i2ctransfer` ke 0x34 saat driver
terikat butuh `-f`, kalau tidak: "Device or resource busy".
