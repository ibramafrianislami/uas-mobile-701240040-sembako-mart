# Struktur Proyek SEMBAKO MART

## 1. Gambaran Umum

SEMBAKO MART merupakan aplikasi belanja kebutuhan sembako berbasis Android yang dikembangkan menggunakan Flutter dan bahasa pemrograman Dart. Aplikasi ini menggunakan SQLite sebagai penyimpanan data lokal.

Struktur proyek disusun dengan memisahkan bagian konfigurasi aplikasi, database, model data, repository, halaman aplikasi, dan layanan pendukung. Pemisahan tersebut bertujuan agar kode lebih terorganisasi dan mudah dipelihara.

## 2. Struktur Folder

Struktur folder utama aplikasi SEMBAKO MART adalah sebagai berikut:

sembako_mart/
|
|-- assets/
|   |-- images/
|
|-- docs/
|   |-- PENGUJIAN.md
|   |-- STRUKTUR_PROYEK.md
|
|-- screenshots/
|-- test/
|
|-- lib/
|   |-- core/
|   |   |-- constants/
|   |   |   |-- app_colors.dart
|   |   |-- database/
|   |   |   |-- database_helper.dart
|   |   |-- theme/
|   |   |   |-- app_theme.dart
|   |   |-- utils/
|   |       |-- currency_formatter.dart
|   |
|   |-- models/
|   |-- providers/
|   |-- repositories/
|   |-- routes/
|   |-- screens/
|   |   |-- admin/
|   |   |-- auth/
|   |   |-- cart/
|   |   |-- checkout/
|   |   |-- home/
|   |   |-- orders/
|   |   |-- products/
|   |   |-- profile/
|   |   |-- splash/
|   |
|   |-- services/
|   |-- widgets/
|   |-- app.dart
|   |-- main.dart
|
|-- pubspec.yaml
|-- pubspec.lock
|-- README.md

## 3. Penjelasan Folder dan File

### 3.1 Folder core

Folder `core` berisi komponen dasar yang digunakan oleh aplikasi.

- `constants/app_colors.dart`: menyimpan konstanta warna aplikasi.
- `database/database_helper.dart`: mengatur koneksi, pembuatan, dan pengelolaan database SQLite.
- `theme/app_theme.dart`: mengatur tema dan tampilan aplikasi.
- `utils/currency_formatter.dart`: membantu memformat nilai mata uang.

### 3.2 Folder models

Folder `models` berisi class yang merepresentasikan data aplikasi, seperti pengguna, produk, kategori, keranjang, alamat, pesanan, dan detail pesanan.

Model membantu mengatur bentuk data agar dapat digunakan secara konsisten oleh bagian aplikasi lainnya.

### 3.3 Folder repositories

Folder `repositories` berisi pengelolaan akses data untuk berbagai kebutuhan aplikasi.

Repository yang tersedia meliputi pengelolaan autentikasi, alamat, keranjang, kategori, produk, pesanan, dashboard administrator, dan laporan penjualan.

### 3.4 Folder routes

Folder `routes` berisi konfigurasi navigasi aplikasi. File `app_routes.dart` digunakan untuk mengatur nama dan tujuan halaman yang dapat dibuka melalui navigasi aplikasi.

### 3.5 Folder screens

Folder `screens` berisi halaman antarmuka aplikasi yang dikelompokkan berdasarkan fungsinya.

- `admin`: halaman dashboard dan pengelolaan data oleh administrator.
- `auth`: halaman login dan registrasi.
- `cart`: halaman keranjang belanja.
- `checkout`: halaman proses pemesanan.
- `home`: halaman utama pelanggan.
- `orders`: halaman riwayat dan detail pesanan.
- `products`: halaman daftar dan detail produk.
- `profile`: halaman profil, alamat, dan pengaturan akun.
- `splash`: halaman pembuka aplikasi.

### 3.6 Folder services

Folder `services` berisi layanan pendukung aplikasi, antara lain autentikasi, pengelolaan kata sandi, sesi pengguna, pembuatan invoice PDF, dan pembuatan laporan penjualan PDF.

### 3.7 Folder providers dan widgets

Folder `providers` disediakan untuk kemungkinan pengembangan pengelolaan state menggunakan Provider. Pada struktur saat ini belum terdapat file implementasi Provider.

Folder `widgets` disediakan untuk komponen antarmuka yang dapat digunakan kembali. Pada struktur saat ini belum terdapat file Dart di dalam folder tersebut.

### 3.8 File app.dart dan main.dart

File `main.dart` merupakan titik awal aplikasi. File ini menjalankan inisialisasi yang diperlukan sebelum aplikasi ditampilkan.

File `app.dart` berisi konfigurasi utama aplikasi SEMBAKO MART, termasuk penggunaan tema dan pengaturan navigasi.

## 4. Kesimpulan

Struktur proyek SEMBAKO MART dibagi menjadi beberapa bagian agar pengembangan aplikasi lebih terorganisasi. Setiap folder memiliki tanggung jawab yang berbeda, mulai dari pengelolaan database dan data, navigasi, antarmuka pengguna, hingga layanan pendukung.

Dengan struktur tersebut, proses pemeliharaan, pemeriksaan, dan pengembangan fitur aplikasi dapat dilakukan secara lebih terarah.