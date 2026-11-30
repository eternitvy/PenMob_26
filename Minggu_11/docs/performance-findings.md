# Temuan Profiling dan Identifikasi Masalah

## Status pengumpulan metrik

Pengukuran Flame Chart/Memory pada perangkat belum dapat dijalankan secara
andal di repository ini karena belum tersedia emulator/perangkat Android atau
iOS. Tidak ada screenshot yang dibuat agar tidak ada klaim performa palsu.

Profiling yang dipakai sebagai baseline berikutnya adalah `flutter run --profile`
di salah satu target Android/iOS, lalu skenario daftar, scroll, detail,
kembali, dan refresh. Hasil visual disimpan sebagai
`screenshots/before-profile.png` dan `screenshots/after-profile.png`.

## Temuan dari inspeksi kode

1. **Rebuild scope terlalu luas**
   - `_HomePageState.build` pernah mengatur seluruh halaman debug dan daftar
     sebagai subtree tunggal.
   - Perubahan `_apiMessage` atau `_subscribed` dapat membangun ulang komponen
     yang tidak terkait.

2. **Daftar belum lazy**
   - Versi awal memakai `ListView(children: [...])` dengan daftar dibangun saat
     build.
   - Meskipun data awal hanya tiga item, pola ini tidak skalabel jika jumlah
     pengumuman bertambah.

3. **GET berulang tanpa cache**
   - Tombol "Tes API" dan endpoint pengumuman lain dapat memanggil GET yang
     sama berulang kali tanpa penyimpanan hasil sementara.
   - Ini menambah request jaringan dan waktu tunggu saat akses ulang.

## Masalah yang dicari saat profil berlanjut

- Frame merah/kuning saat scroll dan kembali navigasi.
- Pembuatan ulang kartu pada state FCM/debug.
- HTTP event berulang pada permintaan `/announcements`.
- Pertumbuhan heap saat navigasi bolak-balik.
