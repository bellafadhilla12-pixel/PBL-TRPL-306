# TRIM — Trash Recycling Information and Management

## Aturan operasional terkini

- Pengajuan pencairan hanya pada tanggal pelaksanaan (hari H), minimum Rp1.000. Aturan H-2 tidak berlaku lagi. Warga mengajukan dari kartu jadwal di Beranda; Dompet menampilkan saldo dan riwayat.
- Pengurus baru bisa membayar mulai hari H. API menolak pengajuan atau pembayaran di luar aturan, meski dipanggil langsung.
- Backend lokal standar memakai port `3000`. Cek `GET /api/health`; jika memakai `3333`, jalankan server pada port itu dan samakan `API_BASE_URL` di Flutter.
- PHP runtime memakai `trim_app`; migrasi dan seed demo memakai `trim_admin`. Jangan seed atau reset database berisi data nyata.

Aplikasi pengelolaan bank sampah untuk warga, pengurus, dan UBS (pengepul mitra).
Project terdiri dari dua bagian yang terpisah:

| Folder | Teknologi | Fungsi |
|---|---|---|
| `C:\laragon\www\PBL-TRPL-306\trim-frontend` | Flutter | Aplikasi warga, pengurus, dan UBS |
| `C:\laragon\www\PBL-TRPL-306\trim-backend` | Laravel 13 + MySQL 8 | REST API, autentikasi, aturan bisnis |

Database final: **`trimset`** dari `trim-backend\trimset_final.sql` (import sekali).

---

## Fitur Utama

1. **Autentikasi & registrasi warga** — login 3 role, registrasi warga baru, verifikasi pengurus.
2. **Pengumuman & jadwal** — pengumuman teks, jadwal penimbangan, jadwal pencairan.
3. **Antrean timbang** — satu antrean per jadwal penimbangan, nomor antrean otomatis, kuota.
4. **Katalog harga** — harga per kategori sampah (Plastik, Logam, Kertas/Kardus, Limbah, Lainnya).
5. **Transaksi penimbangan** — input berat, harga & subtotal dihitung trigger database, saldo otomatis.
6. **Dompet & pencairan** — saldo, saldo tersedia, riwayat, pengajuan dan persetujuan pencairan.
7. **Rekap** — rekap sampah per kategori, rekap kas, dan rekap gabungan + top warga.

Role yang didukung: **warga**, **pengurus**, **ubs**.

---

## Menjalankan Backend

```bash
cd C:\laragon\www\PBL-TRPL-306\trim-backend
composer install
copy .env.example .env
php artisan key:generate
```

Import skema final (sekali saja, sebagai root):

```powershell
$mysql = 'C:\laragon\bin\mysql\mysql-8.4.6-winx64\bin\mysql.exe'
& $mysql -u root -e "source C:/laragon/www/PBL-TRPL-306/trim-backend/trimset_final.sql"
```

Isi `trim-backend/.env` (paling sederhana untuk lokal):

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=trimset
DB_USERNAME=trim_app
DB_PASSWORD=<password-akun-trim_app>
```

Lalu:

```bash
powershell -File .\scripts\migrate.ps1 --force
powershell -File .\scripts\seed.ps1
php artisan serve --host=0.0.0.0 --port=3000
```

> **Jangan memakai `php artisan migrate:fresh`.** Perintah itu menghapus seluruh
> tabel domain `trimset`. Untuk reset data demo gunakan `php artisan db:seed --force`.

Detail konfigurasi, endpoint, trigger, dan rumus saldo ada di
`trim-backend\README.md`.

---

## Menjalankan Flutter

```bash
cd C:\laragon\www\PBL-TRPL-306\trim-frontend
flutter pub get
flutter run -d chrome
```

Alamat API diatur lewat `--dart-define=API_BASE_URL=...` (dibaca oleh
`lib/core/config/api_config.dart`). Tanpa dart-define, alamat default:

| Target | URL |
|---|---|
| Web / Windows / iOS | `http://127.0.0.1:3000/api` |
| Emulator Android | `http://10.0.2.2:3000/api` |
| HP fisik | isi lewat dart-define, mis. `http://192.168.1.10:3000/api` |

Contoh menjalankan di HP fisik:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api
```

Port default `3000`; port alternatif harus sama antara Laravel dan `API_BASE_URL`. Gunakan bind LAN hanya untuk pengujian HP pada jaringan tepercaya.

---

## Build APK

APK tidak disimpan di repo (folder `build/` diabaikan Git), jadi setiap device
harus build sendiri. Hasil build ada di
`build\app\outputs\flutter-apk\app-release.apk`.

```bash
cd C:\laragon\www\PBL-TRPL-306\trim-frontend
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=http://IP-LAN-komputer:3000/api
```

Install ke HP yang terhubung USB:

```bash
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

> Release masih memakai debug keystore (lihat `android/app/build.gradle.kts`),
> jadi cocok untuk demo, bukan untuk Play Store.

---

## Akses API dari luar jaringan (ngrok)

Cocok saat HP dan komputer tidak berada di WiFi yang sama.

1. Install ngrok dan hubungkan akun:

   ```bash
   winget install ngrok.ngrok
   ngrok config add-authtoken <TOKEN>
   ```

2. Jalankan backend (terminal 1):

   ```bash
   cd C:\laragon\www\PBL-TRPL-306\trim-backend
   php artisan serve --host=0.0.0.0 --port=3000
   ```

3. Jalankan tunnel (terminal 2):

   ```bash
   ngrok http 3000
   ```

   Catat URL HTTPS yang muncul, mis. `https://nama-kamu.ngrok-free.dev`.

4. Sesuaikan `trim-backend/.env`, lalu jalankan `php artisan config:clear`:

   ```env
   APP_URL=https://nama-kamu.ngrok-free.dev
   WA_RESET_LINK_BASE_URL=https://nama-kamu.ngrok-free.dev
   ```

5. Jalankan atau build aplikasi dengan URL ngrok:

   ```bash
   flutter run --dart-define=API_BASE_URL=https://nama-kamu.ngrok-free.dev/api
   ```

   ```bash
   flutter build apk --release --dart-define=API_BASE_URL=https://nama-kamu.ngrok-free.dev/api
   ```

Catatan:

- Domain gratis ngrok tetap per akun, jadi APK cukup di-build sekali selama
  akun dan domainnya tidak berubah.
- Kuota gratis ±1 GB dan 20.000 request per bulan; laptop dan agent ngrok
  harus tetap hidup selama aplikasi dipakai.
- URL API menjadi publik. Akun demo di README bisa dipakai siapa pun yang tahu
  URL tersebut, jadi hentikan ngrok setelah demo.
- Halaman peringatan ngrok hanya muncul untuk GET dari browser; aplikasi
  Flutter tidak terpengaruh.

---

## Akun Demo

| Role | Nomor WhatsApp | Password | Keterangan |
|---|---|---|---|
| Warga | `081234567890` | `rahasia123` | Terverifikasi, punya saldo & riwayat |
| Warga | `081234567891` | `rahasia123` | Menunggu verifikasi pengurus |
| Pengurus | `081111111111` | `123456` | Verifikasi, jadwal, katalog, transaksi, rekap |
| UBS | `082222222222` | `123456` | Melihat transaksi dan rekap |

---

## Pemeriksaan Kualitas

Backend:

```bash
cd C:\laragon\www\PBL-TRPL-306\trim-backend
php artisan test
php artisan route:list --path=api
```

Flutter:

```bash
cd C:\laragon\www\PBL-TRPL-306\trim-frontend
flutter analyze lib
flutter test
flutter build web --release
```

---

## Struktur Singkat

```text
PBL-TRPL-306/
+- trim-frontend/
|  +- lib/
|  |  +- app/                  # MyApp, routes.dart, theme/, widgets/
|  |  +- core/
|  |  |  +- config/            # ApiConfig (base URL)
|  |  |  +- models/            # SampahItem, KategoriSampah, SetoranSampah
|  |  |  +- network/           # ApiClient, ApiResponse
|  |  |  +- services/          # LaporanExportService
|  |  |  +- session/           # SessionStore
|  |  |  +- stores/            # ProfileStore, AnnouncementStore
|  |  |  +- utils/             # Formatters, Validators, KategoriSampahStyle
|  |  |  +- widgets/           # SampahCard, RoleBottomNav, OtpWhatsappDialog, TombolEkspor...
|  |  +- features/
|  |  |  +- auth/presentation/     # login, registrasi, lupa sandi, whatsapp gate
|  |  |  +- warga/presentation/    # beranda, dompet, antrean, katalog, edukasi, profil
|  |  |  +- pengurus/presentation/ # verifikasi, kelola, antrian, rekap, katalog, profil
|  |  |  +- ubs/presentation/      # profil & rekap UBS
|  |  +- main.dart
|  +- android/ ios/ web/ ...
|  +- test/
+- trim-backend/
   +- app/Http/Controllers/Api/
   +- app/Models/
   +- app/Services/SaldoService.php
   +- database/migrations/     # hanya personal_access_tokens
   +- database/migrations-legacy/
   +- database/seeders/
   +- trimset_final.sql
```

---
## Anggota

1. Maisha Adila Zahra — 4342501045
2. Marsya Zainur Aminarti — 4342501042
3. Bintang Dwi Imam Dermawan — 4342501052
4. Muhammad Zadeq — 4342501046
5. Bella Fadhilla Khairunnisyah Effendi — 4342501053
6. Syera Mardhatillah Deaz — 4342501041
