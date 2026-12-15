// DPI Firefox di HP ini.
//
// Panelnya 720x1612 fisik, tapi layout logisnya cuma 806x360 karena
// `transform 90` + `scale 2`. Firefox membaca DPI dari itu dan menganggap
// layarnya rapat, jadi semua teks dan tombol digambar dua kali lipat dan
// serasa di-zoom. devPixelsPerPx 1 memaksa skala 1:1 dengan piksel logis.
//
// Berkas ini dibaca saat start, jadi Firefox perlu ditutup dulu.
pref("layout.css.devPixelsPerPx", "1.0");
