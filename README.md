
# SEMBAKO MART

**Aplikasi Belanja Kebutuhan Sembako Online Berbasis Flutter dan SQLite**

## Deskripsi Aplikasi

SEMBAKO MART merupakan aplikasi mobile berbasis Android yang dikembangkan untuk membantu masyarakat membeli kebutuhan sembako secara praktis. Aplikasi ini menyediakan layanan belanja bagi pelanggan serta fasilitas pengelolaan produk dan pesanan bagi administrator.

## Tujuan Aplikasi

- Mempermudah pelanggan mencari dan membeli kebutuhan sembako.
- Membantu pengelolaan produk dan stok barang.
- Mempermudah pencatatan pesanan dan transaksi.
- Mendukung administrator dalam memantau penjualan.

## Fitur Aplikasi

### 1. Fitur Pelanggan

- Registrasi dan login.
- Melihat kategori dan daftar produk.
- Mencari dan melihat detail produk.
- Menambahkan produk ke keranjang.
- Mengatur jumlah barang.
- Melakukan checkout dan membuat pesanan.
- Memilih metode pembayaran yang tersedia.
- Melihat riwayat dan detail pesanan.
- Mengelola profil dan alamat.

### 2. Fitur Administrator

- Login administrator.
- Melihat dashboard admin.
- Mengelola kategori produk.
- Menambah, mengubah, dan menghapus produk.
- Mengelola stok barang.
- Melihat pesanan pelanggan.
- Memperbarui status pesanan.
- Melihat laporan penjualan.
- Membuat laporan PDF.

## Teknologi yang Digunakan

- Flutter
- Dart
- Material Design 3
- SQLite
- SQFlite
- Provider
- Shared Preferences

## Struktur Proyek

```text
sembako_mart/
├── android/
├── assets/
│   └── images/
├── lib/
│   ├── core/
│   ├── models/
│   ├── repositories/
│   ├── routes/
│   ├── screens/
│   ├── services/
│   └── main.dart
├── screenshots/
├── test/
├── pubspec.yaml
└── README.md
```

## Screenshot Aplikasi

Berikut merupakan dokumentasi tampilan aplikasi SEMBAKO MART.

### Halaman Pelanggan

| Login | Registrasi |
|---|---|
| ![Login](screenshots/01_login.png) | ![Registrasi](screenshots/02_register.png) |

| Beranda | Kategori |
|---|---|
| ![Beranda](screenshots/03_home.png) | ![Kategori](screenshots/04_kategori.png) |

| Daftar Produk | Keranjang |
|---|---|
| ![Produk](screenshots/05_produk.png) | ![Keranjang](screenshots/06_keranjang.png) |

| Checkout | Riwayat Pesanan |
|---|---|
| ![Checkout](screenshots/07_checkout.png) | ![Riwayat Pesanan](screenshots/08_riwayat_pesanan.png) |

### Halaman Administrator

| Dashboard Admin | Pengelolaan Produk |
|---|---|
| ![Dashboard Admin](screenshots/09_admin_dashboard.png) | ![Produk Admin](screenshots/10_admin_produk.png) |

## Persyaratan Sistem

- Flutter SDK yang sesuai dengan versi proyek.
- Dart SDK yang sesuai dengan versi Flutter.
- Visual Studio Code.
- Android SDK.
- Perangkat Android atau Android Emulator.

## Cara Menjalankan Aplikasi

1. Clone repository:

   ```bash
   git clone https://github.com/ibramafrianislami/uas-mobile-701240040-sembako-mart.git
   ```

2. Masuk ke direktori proyek:

   ```bash
   cd sembako_mart
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Jalankan aplikasi:

   ```bash
   flutter run
   ```

## Pengujian Aplikasi

Pemeriksaan kode menggunakan perintah:

```bash
flutter analyze
```

Pengujian aplikasi menggunakan perintah:

```bash
flutter test
```

Hasil pemeriksaan terakhir menunjukkan tidak terdapat masalah pada proses analisis kode dan seluruh pengujian yang tersedia berhasil dijalankan.

## Identitas Pengembang

- **Nama:** Ibram Afrian Islami
- **NIM:** 701240040
- **Kelas:** 5 B
- **Program Studi:** Sistem Informasi
- **Fakultas:** Sains dan Teknologi
- **Universitas:** UIN Sulthan Thaha Saifuddin Jambi
- **Mata Kuliah:** Pemrograman Mobile
- **Tahun:** 2026

## Download APK

File APK versi release akan disediakan melalui GitHub Releases setelah proses publikasi aplikasi selesai.

## Video Demonstrasi

Tautan video demonstrasi aplikasi akan ditambahkan setelah proses perekaman dan publikasi selesai.

## Lisensi

Proyek SEMBAKO MART dikembangkan untuk memenuhi tugas Ujian Akhir Semester mata kuliah Pemrograman Mobile.
