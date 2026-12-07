# PINTAS — Sistem Helpdesk Diskominfo Provinsi Kalimantan Barat

Aplikasi helpdesk terpadu berbasis **Laravel 13** dan **MySQL** yang dipakai oleh pegawai untuk mengelola aduan masuk dari WhatsApp, dilengkapi aplikasi **Flutter** untuk pegawai di lapangan. Sistem ini menyatukan website, basis data, dan API mobile dalam satu direktori proyek sehingga keduanya membaca dan menulis data yang sama secara langsung.

---

## 📌 Fitur Utama

- **Autentikasi & Hak Akses Berbasis Peran (RBAC)**:
  - **Admin**: Akses penuh dashboard, laporan, dan manajemen master (pengguna, bidang, layanan).
  - **Front Desk**: Menerima, mengambil, mendistribusikan, mengubah layanan, memantau, menarik tiket, dan membalas chat tiket.
  - **Staf Bidang**: Mengambil tiket, membuat disposisi, menyelesaikan tiket, melihat tiket sendiri, dan membalas chat tiket.
  - Login mobile menerima **username atau email** dalam satu kolom; token disimpan aman di perangkat dan dipakai melalui guard `api`.
- **Penerimaan Aduan dari WhatsApp**:
  - Webhook `POST /webhook/whatsapp` menerima pesan Foonte (JSON maupun *form-urlencoded*), lalu membuat tiket otomatis.
  - Penomoran tiket otomatis: **`TIK-00001`**, `TIK-00002`, dan seterusnya (berdasarkan ID tiket).
  - Validasi format aduan: jika belum sesuai, pemohon dikirimi katalog layanan dan template format pengaduan.
  - Konfirmasi pembuatan tiket dikirim kembali ke nomor WhatsApp pemohon.
- **Alur Penanganan Tiket**:
  - Status tiket: **Menunggu** (`open`) → **Diproses** (`progress`) → **Selesai** (`selesai`).
  - Aksi: ambil tiket, distribusi ke bidang, ubah layanan, disposisi, tarik manual ke antrean, dan tandai selesai.
  - Riwayat setiap aksi tersimpan di tabel `riwayat_tiket`.
  - *Auto release* tiket yang terlalu lama diproses (>2 jam kerja, Senin–Jumat 07.30–15.45 WIB) melalui perintah `tickets:auto-release` yang dijadwalkan tiap menit.
- **Percakapan & Lampiran Dua Arah**:
  - Percakapan antara pemohon (WhatsApp), pegawai web, dan pegawai mobile tersimpan di `wa_logs` dan tampil di semua sisi.
  - Pegawai dapat mengirim file/foto dari web maupun mobile; lampiran disimpan di `storage/app/public/lampiran_tiket` dan tautannya ikut terkirim ke WhatsApp.
  - Flash foto pada pesan WhatsApp dikenali dan ditampilkan sebagai lampiran, bukan teks mentah.
- **Notifikasi & Log Aktivitas**:
  - Notifikasi internal untuk tiket baru, pesan masuk, dan pembaruan tiket; dapat ditandai dibaca satu per satu atau semua.
  - Halaman Notifikasi mobile menampilkan pesan baru; badge menu Aduan diperbarui tiap 30 detik.
  - Log aktivitas tersedia untuk admin, lengkap dengan ekspor.
- **Dashboard, Statistik & Laporan**:
  - Web: dashboard admin, front desk, dan staf; laporan dengan filter, ekspor, dan cetak PDF.
  - Mobile: 4 menu utama — **Beranda, Aduan, Arsip, Profil**; tidak ada lagi toggle Beranda Utama/Bidang.
  - Beranda mobile menyesuaikan bidang pengguna: staf melihat dashboard bidangnya sendiri, admin melihat ringkasan seluruh bidang.
  - Statistik aduan berada di **paling bawah halaman Arsip** (bukan menu tersendiri).
- **Manajemen Master**:
  - Kelola pengguna, bidang staf, dan layanan/kategori baik dari web (admin) maupun API mobile.
  - Satu bidang diperlakukan sebagai satu "tim", sehingga anggota, status tim, dan performa tim tampil konsisten di mobile.

---

## 🏗️ Struktur Proyek

| Lokasi | Isi |
| :--- | :--- |
| `app/Http/Controllers/` | Controller website (admin, front desk, staf, notifikasi, autentikasi web) |
| `app/Http/Controllers/Api/` | Controller REST API yang dipakai aplikasi mobile + webhook WhatsApp |
| `app/Services/` | `FoonteService`, `SlaService`, `CatalogResolver`, `ComplaintFormatParser` |
| `app/Support/ApiPresenter.php` | Penerjemah data web ↔ mobile (role, status, tiket, pesan, notifikasi) |
| `routes/web.php` | Rute website berbasis sesi |
| `routes/api.php` | Rute API mobile ( login, dashboard, tiket, chat, master data, notifikasi, unggah ) |
| `database/migrations/` | Skema `users`, `bidang_staf`, `layanan`, `tickets`, `wa_logs`, `riwayat_tiket`, `lampiran_tiket`, `notifikasi_internal`, `api_token` |
| `resources/views/` | Tampilan Blade untuk admin, front desk, staf, chat, dan login |
| `mobile/` | Proyek Flutter (Riverpod + GoRouter + Dio), terpisah tapi memakai API dan database yang sama |

---

## 🛠️ Prasyarat Sistem

- **PHP**: 8.3 atau lebih baru dengan ekstensi `pdo_mysql`, `fileinfo`, `mbstring`, `openssl`.
- **Composer**: Versi 2.x.
- **Basis Data**: MySQL / MariaDB (misalnya MySQL bawaan XAMPP), database bernama `pintas`.
- **Node.js & npm**: Node.js 20+ dan npm 10+ (hanya diperlukan jika membangun aset Vite untuk halaman `welcome`).
- **Flutter**: SDK Flutter 3.x dengan Dart 3.13+ (telah diuji dengan Flutter 3.47.0).
- **Android SDK**: Diperlukan untuk menjalankan emulator atau membangun APK.
- **Android Studio / emulator** atau perangkat fisik untuk menguji aplikasi mobile.

---

## 🚀 Panduan Instalasi & Menjalankan Website

### 1. Masuk ke Direktori Proyek
```bash
cd "D:\kuliah\Semester 5\MAGANG\PINTAS-main"
```

### 2. Instal Dependensi Composer
```bash
composer install
```

### 3. Konfigurasi Lingkungan (`.env`)
Proyek ini belum menyediakan `.env.example`, jadi buat file `.env` di root proyek dengan isi minimal berikut:

```env
APP_NAME=PINTAS
APP_ENV=local
APP_KEY=
APP_DEBUG=true
APP_URL=http://localhost:8001
APP_LOCALE=id

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=pintas
DB_USERNAME=root
DB_PASSWORD=

SESSION_DRIVER=database
BROADCAST_CONNECTION=reverb
MAIL_MAILER=log

FONNTE_TOKEN=
FONNTE_URL=https://api.fonnte.com/send
```

> Pastikan database `pintas` sudah dibuat di MySQL, misalnya:
> ```sql
> CREATE DATABASE pintas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
> ```
> Jika `FONNTE_TOKEN` dikosongkan, pengiriman WhatsApp berjalan dalam **mode simulasi** (pesan hanya dicatat di log, tidak dikirim sungguhan). Isi token Foonte di `.env` saat gateway sudah siap dipakai.

### 4. Buat Application Encryption Key
```bash
php artisan key:generate
```

### 5. Jalankan Migration & Seeder
Membuat seluruh tabel dan data awal akun, bidang, serta layanan:
```bash
php artisan migrate:fresh --seed
```

> ⚠️ `migrate:fresh` akan menghapus seluruh data lama di database `pintas`. Gunakan `php artisan migrate` jika ingin mempertahankan data.

### 6. Hubungkan Storage Link untuk Lampiran Publik
```bash
php artisan storage:link
```

### 7. Instal Dependensi Frontend & Kompilasi Aset (opsional)
```bash
npm install
npm run build
```

### 8. Jalankan Server Pengembangan
```bash
php artisan serve --host=0.0.0.0 --port=8001
```

Website dapat diakses di **`http://localhost:8001`**. Port 8001 sengaja dipakai agar tidak bentrok dengan instalasi lama di port 8000.

### 9. Aktifkan Penjadwalan Auto Release (opsional, untuk lingkungan lokal)
```bash
php artisan schedule:work
```

---

## 📱 Panduan Menjalankan Aplikasi Mobile

Masuk ke direktori `mobile`, lalu:

```bash
cd mobile
flutter pub get
flutter analyze
flutter run
```

Alamat API default sudah diatur di `lib/core/api/api_config.dart`:

```dart
http://10.0.2.2:8001/api   // emulator Android → localhost komputer host
```

Untuk **perangkat fisik**, ganti `10.0.2.2` dengan IP LAN komputer yang menjalankan server, lalu build dengan:

```bash
flutter build apk --debug \
  --dart-define=API_BASE_URL=http://192.168.1.10:8001/api
```

Build APK debug:

```bash
flutter build apk --debug
```

Hasil: `mobile\build\app\outputs\flutter-apk\app-debug.apk`

Pasang ke emulator/perangkat:

```bash
adb install -r "D:\kuliah\Semester 5\MAGANG\PINTAS-main\mobile\build\app\outputs\flutter-apk\app-debug.apk"
```

> Reverb/websocket **tidak diaktifkan** di mobile (`realtimeEnabled = false`). Pembaruan data dilakukan dengan tarik-untuk-muat-ulang dan timer badge 30 detik, mengikuti perilaku halaman web.

---

## 🔑 Akun Bawaan (Default Seeded Users)

Semua akun menggunakan kata sandi default: **`password123`**. Login bisa memakai **username** atau **email**.

| Peran (Role) | Username | Email | Deskripsi Hak Akses |
| :--- | :--- | :--- | :--- |
| **Admin** | `admin` | `admin@pintas.com` | Akses penuh: dashboard, laporan, pengguna, bidang, layanan |
| **Front Desk** | `frontdesk` | `frontdesk@pintas.com` | Antrean aduan, distribusi, monitoring, chat tiket |
| **Staf Bidang Jaringan** | `staf` | `staf@pintas.com` | Tiket Bidang Jaringan, disposisi, chat, selesai |
| **Staf Bidang Aplikasi** | `staf2` | `staf2@pintas.com` | Tiket Bidang Aplikasi, disposisi, chat, selesai |

> Akun demo `staf2` sengaja dibuat agar perbedaan dashboard antar bidang dapat diverifikasi langsung di aplikasi mobile.

---

## 🧪 Menjalankan Pengujian Otomatis

Pengujian fitur mencakup autentikasi, matriks hak akses, CRUD admin, alur tiket front desk/staf, chat, webhook WhatsApp, notifikasi, dan SLA:

```bash
php artisan test
```

Saat README ini dibuat, seluruh **106 pengujian dengan 573 assertion lolos 100%** (menggunakan SQLite in-memory sesuai `phpunit.xml`, sehingga tidak mengubah database `pintas`).

Untuk aplikasi mobile:

```bash
cd mobile
flutter analyze   # 0 error, 0 warning (hanya catatan gaya/)
```

---

## 🔄 Pemetaan Data Web ↔ Mobile

Karena website dan mobile punya konvensi nama yang berbeda, `ApiPresenter` melakukan penerjemahan berikut:

| Web (DB) | Mobile (API) |
| :--- | :--- |
| `admin` | `super_admin` |
| `front_desk` | `pegawai` |
| `staf_bidang` | `anggota_tim` |
| `open` / `belum_dikategorikan` | `menunggu` |
| `progress` | `diproses` |
| `selesai` | `selesai` |
| `bidang_staf` / `bidang_id` | `tims` / `current_tim` |
| `layanan` | kategori/label layanan |
| `id` tiket | `TIK-{id 5 digit}` (contoh: `TIK-00001`) |

---

## 📐 Asumsi & Keputusan Teknis

1. **Basis Data Tunggal**: Website dan mobile memakai database MySQL `pintas` yang sama. API mobile memakai guard `api` dengan driver `token` (`hash => false`) dan kolom `api_token` pada tabel `users`; token dibuat ulang setiap login.
2. **Struktur Tabel Utama**:
   - `users`: `id`, `name`, `username` (unique), `email`, `password`, `role`, `bidang_id`, `api_token`.
   - `bidang_staf`: `id`, `nama_bidang` — satu bidang = satu tim.
   - `layanan`: `id`, `nama_layanan`, `status_aktif`.
   - `tickets`: `id`, `user_id`, `nomor_wa`, `nama_pemohon`, `keluhan`, `id_layanan`, `status`, `assigned_at`.
   - `wa_logs`: percakapan dengan `sender_type` `pemohon` atau `pegawai`.
   - `riwayat_tiket`, `lampiran_tiket`, `notifikasi_internal`: audit trail, berkas, dan notifikasi.
3. **Lampiran**: Diunggah lewat `POST /api/upload` maksimal 10 MB ke `storage/app/public/lampiran_tiket`; diakses publik melalui `storage:link`.
4. **WhatsApp**: Webhook Foonte berada di `/webhook/whatsapp` (juga `/api/webhook/whatsapp`). Token dan URL gateway dibaca dari `.env` (`FONNTE_TOKEN`, `FONNTE_URL`); tanpa token sistem tetap berjalan dengan pesan simulasi.
5. **Realtime**: Tidak memakai Reverb/websocket pada mobile. Web memakai polling ringan (`check-updates`, `live-messages`), mobile memakai pull-to-refresh dan timer badge.
6. **Navigasi Mobile**: Hanya empat tab (Beranda, Aduan, Arsip, Profil). Statistik merupakan bagian bawah Arsip. Beranda otomatis menampilkan dashboard bidang bagi staf, dan ringkasan seluruh bidang bagi admin.

