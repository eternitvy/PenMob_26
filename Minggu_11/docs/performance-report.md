# Laporan Optimasi Performa

## Ringkasan

Project: Campus Notify
Branch: Minggu 11 Performance Optimization

## Baseline

Karena profil perangkat belum tersedia, baseline Flutter DevTools yang jujur
adalah **belum terukur**, bukan angka perkiraan. Angka yang disiapkan untuk
pengukuran manual adalah:

| Metrik | Baseline | Sesudah |
|---|---:|---:|
| Rata-rata frame time | belum diukur | belum diukur |
| Jumlah frame jank | belum diukur | belum diukur |
| Heap memory | belum diukur | belum diukur |
| Request GET berulang untuk `/announcements` | 2 panggilan adapter pada dua akses berulang (baseline logika) | 1 panggilan adapter setelah cache |

Baseline code review ditemukan pada `docs/performance-findings.md`.

## Temuan Flame Chart

- `before-profile.png`: belum tersedia; akan dibuat lewat Performance tab saat
  skenario baseline dijalankan pada mode `flutter run --profile`.
- `after-profile.png`: belum tersedia; akan dibuat ulang dari skenario yang
  sama setelah optimasi.

## Optimasi yang diterapkan

### 1. `ListView.builder`

Daftar pengumuman di [home_page.dart](/Users/regitaabelia/PenMob_26/Minggu_11/lib/features/announcements/presentation/pages/home_page.dart)
dipindah dari `ListView(children: ...)` ke `ListView.builder`.

Alasan: pola builder hanya membangun item yang diperlukan oleh viewport dan
lebih aman saat jumlah pengumuman bertambah.

### 2. Pemisahan dan `const`

`AnnouncementCard` diekstrak menjadi `StatelessWidget`, sedangkan ikon, debug
judul, dan separator memakai konstanta.

Alasan: perubahan API message atau langganan tidak perlu membangun ulang kartu
pengumuman yang stateless.

### 3. Cache GET pada Dio

Cache memory ditambahkan di [get_cache.dart](/Users/regitaabelia/PenMob_26/Minggu_11/lib/shared/network/get_cache.dart)
dan dipasang pada Dio di [api_client.dart](/Users/regitaabelia/PenMob_26/Minggu_11/lib/features/auth/data/datasources/api_client.dart).

Alasan: request GET berulang mengurangi pekerjaan jaringan dan menyediakan
fallback hasil terakhir saat gangguan jaringan.

## Hasil verifikasi

### Verifikasi kode

`flutter analyze` tidak menemukan issue.

`flutter test` lulus, termasuk test cache baru:

- dua panggilan `GET /announcements`;
- dua respons sukses;
- HTTP adapter hanya dipanggil satu kali.

### Verifikasi performa

Pengurangan request membuktikan bahwa cache mengurangi event HTTP duplikat
pada kondisi yang sama. Pengukuran frame dan memory harus tetap memakai
DevTools sebelum dan sesudah, karena test unit tidak mengukur frame jank atau
heap.

## Refleksi

### Optimasi berdampak terbesar

Untuk kasus aplikasi ini, cache GET diperkirakan berdampak paling langsung
karena menghilangkan traffic jaringan berulang. Dampak builder baru terukur
paling besar saat daftar pengumuman tumbuh besar. Kesimpulan ini akan dipastikan
melalui Flame Chart dan Metrics tab.

### Verifikasi kerja

Optimasi diverifikasi dengan dua lapis:

1. Test cache membuktikan hanya satu pemanggilan adapter untuk dua GET berulang.
2. Perbandingan DevTools before/after diperlukan untuk membuktikan perubahan
   frame time dan heap.

### Trade-off

- Cache menambah penggunaan memory dan memerlukan TTL serta invalidasi.
- Ekstraksi widget menambah jumlah class tetapi membatasi scope rebuild.
- Builder tidak memberi manfaat besar pada tiga item saat ini, tetapi mencegah
  biaya linear saat data bertambah.

### Kapan optimasi premature dihindari

Optimasi premature sebaiknya dihindari sebelum ada baseline dan bukti
bottleneck. Builder dan cache tetap relevan karena pola skalanya jelas,
sedangkan micro-optimization paint atau kompleksitas cache per-field tidak
perlu ditambah tanpa hasil profil.
