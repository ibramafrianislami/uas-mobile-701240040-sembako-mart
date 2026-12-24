
# DOKUMENTASI PENGUJIAN SEMBAKO MART

## 1. Tujuan Pengujian

Pengujian dilakukan untuk memeriksa kondisi kode program, memastikan pengujian otomatis dapat dijalankan, serta mengetahui apakah fitur aplikasi SEMBAKO MART berjalan sesuai fungsinya.

## 2. Informasi Proyek

- Nama aplikasi: SEMBAKO MART
- Platform: Android
- Framework: Flutter
- Bahasa pemrograman: Dart
- Database: SQLite
- Tanggal pengujian otomatis: 23 Desember 2026
- Tanggal pengujian manual: 24 Desember 2026

## 3. Pengujian Analisis Kode

Perintah:

    flutter analyze

Hasil:

    No issues found!

Keterangan: Pemeriksaan kode berhasil dijalankan dan tidak ditemukan masalah oleh Flutter Analyzer.

## 4. Pengujian Otomatis

Perintah:

    flutter test

Hasil:

    All tests passed!

Keterangan: Seluruh pengujian otomatis yang tersedia berhasil dijalankan.

## 5. Pengujian Manual

Pengujian manual dilakukan secara langsung melalui Android Emulator pada 24 Desember 2026.

| No. | Skenario | Status |
|---|---|---|
| 1 | Login pelanggan | Berhasil |
| 2 | Registrasi pelanggan | Belum diuji |
| 3 | Menampilkan produk | Berhasil |
| 4 | Menambahkan produk ke keranjang | Berhasil |
| 5 | Mengubah jumlah produk | Berhasil |
| 6 | Melakukan checkout | Berhasil |
| 7 | Melihat riwayat pesanan | Berhasil |
| 8 | Login administrator | Belum diuji |
| 9 | Mengelola produk | Belum diuji |
| 10 | Mengelola pesanan | Belum diuji |

## 6. Kesimpulan

Berdasarkan hasil pengujian, Flutter Analyzer tidak menemukan masalah pada kode program dan seluruh pengujian otomatis yang tersedia berhasil dijalankan.

Pengujian manual menunjukkan bahwa fitur utama pelanggan, mulai dari login, menampilkan produk, pengelolaan keranjang, hingga checkout dan riwayat pesanan, telah berhasil dijalankan pada Android Emulator.

Pengujian registrasi pelanggan dan fitur administrator masih perlu dilengkapi.
