# Analisis Alur Aplikasi TRIM (Flutter + Laravel API)

- **Tanggal:** 14 Desember 2026
- **Lingkup:** alur login, gate grup WhatsApp, jadwal & antrean, input timbang, dompet & pencairan, rekap, penanganan error.
- **Status:** analisis saja. **Belum ada perubahan kode** untuk perbaikan.
- **Metode:** uji API langsung ke backend lokal (semua role), uji alur tulis yang reversibel lalu dibersihkan, review kode statis, `flutter analyze`, `flutter test`, `flutter build web --release`, dan `flutter run -d chrome` (boot saja).

> Semua temuan di bawah ditandai sumbernya: **[UJI]** = dibuktikan lewat API/runtime, **[KODE]** = dibuktikan dari isi source, **[GAP]** = belum terverifikasi penuh (perlu uji UI manual atau lingkungan lain).

---

## 1. Ringkasan eksekutif

Aplikasi secara fungsional berjalan: seluruh endpoint utama merespons benar, guard role/verifikasi/join bekerja, dan transaksi timbang mengubah saldo serta status antrean sesuai aturan database. Masalah yang paling berdampak bukan pada endpoint, tetapi pada **ketahanan sesi**, **penanganan error jaringan/401**, dan **data jadwal yang sudah basi** sehingga layar warga bisa kosong tanpa penjelasan.

| Prioritas | Jumlah | Inti |
|---|---|---|
| **P0** | 3 | Sesi hilang saat refresh/restart; error jaringan/401 tidak ditangani terpusat; jadwal basi + antrean menggantung memblokir alur warga. |
| **P1** | 6 | Dua jalur pencairan berbeda aturan; label "setujui" tidak sesuai aksi bayar; slot/jenis sampah diabaikan backend; efek samping auto-close; jadwal pencairan dari aplikasi tidak lengkap; filter bulan rekap kas menyesatkan. |
| **P2** | 7 | Konsistensi port/dokumentasi, fallback katalog kosong, keyboard login, hardcode RT/RW, navigasi belum terpusat, penamaan field, kendala build APK. |

Hasil build & kualitas kode: `flutter analyze` 0 error, 0 warning, 35 info (deprecation `material.dart`); `flutter test` 6/6 lulus; `flutter build web --release` berhasil. `flutter build apk` **terblokir lingkungan** (Java 26.0.2 vs Gradle 9.3.1), bukan karena kode.

---

## 2. Lingkungan dan data uji

| Komponen | Nilai saat pengujian |
|---|---|
| Backend | Laravel via `php artisan serve --host=127.0.0.1 --port=3000` |
| Database | MySQL `trimset` (akun runtime `trim_app`, uji tulis dibersihkan) |
| Frontend | Flutter web (`flutter run -d chrome --web-port=5555`), `API_BASE_URL` default `http://127.0.0.1:3000/api` |
| Akun uji | `pengurus`, `ubs`, `081234567890` (warga terverifikasi), `081234567891` (warga belum verifikasi) |
| Sumber password demo | `trim-backend/storage/security/demo-users.local.json` (gitignored, tidak ditampilkan) |

Skrip uji (di `C:\Users\USER\AppData\Local\Temp\opencode\`): `api-flow-test.ps1`, `api-shape-test.ps1`, `warga-flow-test.ps1`, `jadwal-antrean-test.ps1`, `transaksi-test.ps1`, `pencairan-test.ps1`, `misc-test.ps1`.

**Catatan operasional:** login dibatasi `throttle:5,1`; setelah beberapa percobaan muncul HTTP 429 "Too Many Attempts." dan perlu `php artisan cache:clear` sebelum uji berikutnya. Ini perilaku benar, bukan bug.

**Kondisi data akhir (setelah cleanup):** users 4, warga 2, transaksi 2, detail 3, antrean 3, pencairan 2, jadwal timbang 3, jadwal cair 3, `warga.whatsapp_group_joined_at` warga 1 = `NULL`. Backend, Flutter, dan MySQL yang dijalankan manual sudah dihentikan.

---

## 3. Hasil pengujian yang berhasil (baseline)

| Alur | Skenario | Hasil |
|---|---|---|
| Login | pengurus, ubs, warga | 200 + token + role; payload warga memuat `data.id` (id user) dan `data.id_warga` |
| Otorisasi | tanpa token | 401 (JSON) |
| Otorisasi | ubs/warga ke `/verifikasi` | 403 |
| Gate join | warga belum join → `/dompet`, `/antrean/saya`, `/pencairan`, `POST /antrean` | 403 `whatsapp_group_required` + link grup |
| Gate verifikasi | warga belum verifikasi | 403 "Akun Anda belum diverifikasi pengurus." |
| Setelah join | `/dompet`, `/antrean/saya` (3), `/pencairan` (2), `/transaksi` (2), `/warga/1/saldo` | 200 |
| Jadwal | `POST /jadwal` saat ada jadwal aktif | 422 "Hapus jadwal terbaru terlebih dahulu." |
| Antrean | `POST /antrean` (jadwal uji) → duplikat → `DELETE /antrean/4` | 201 → 422 → 200 |
| Transaksi | `POST /transaksi` tanpa `id_antrian` | 422 |
| Transaksi | `POST /transaksi` `{id_antrian:3, Aki bekas 1.5 kg}` | 201, total Rp18.000, saldo 20.500 → 38.500, antrean 3 `selesai` |
| Transaksi | ulang pada antrean yang sama | 422 "Antrean tidak berstatus menunggu." |
| Transaksi | `PATCH /transaksi/4/batal` | 200, saldo kembali 20.500, antrean 3 `batal` |
| Pencairan | `POST /pencairan` Rp1.000 → duplikat → `PATCH .../tolak` | 201 → 422 → 200; saldo tidak berubah |
| Rekap | `/rekap/sampah`, `/rekap/kas`, `/rekap/gabungan` | 200 dengan periode, pemasukan, pengeluaran, saldo, top_warga |
| Katalog/Edukasi | `/katalog` (22), `/kategori` (22), `/edukasi` (3) | 200 |

Evidence tulis di atas sudah dikembalikan ke kondisi awal. Trigger `before_detail_delete` sempat di-drop sementara untuk cleanup detail transaksi uji, lalu dibuat ulang (`definer root@localhost`).

---

## 4. Kejanggalan dan akar masalah

### P0-1 Sesi login hanya di memori: refresh/restart langsung logout

**[KODE] [UJI]** `SessionStore` menyimpan token/role/nama sebagai variabel statis (`lib/core/session/session_store.dart:7-11`). Tidak ada dependency penyimpanan persisten (`pubspec.yaml` hanya http, url_launcher, pdf, printing, excel, file_saver). Di web, refresh halaman selalu kembali ke `/login` karena `initialRoute` tetap login (`lib/app/app.dart:34`). Di Android, aplikasi yang di-kill akan memaksa login ulang.

**Dampak:** setiap refresh di web, atau aplikasi dibuka ulang, memutus sesi. Pengguna harus login ulang dan kehilangan konteks halaman.

### P0-2 Tidak ada penanganan error jaringan/timeout dan 401 terpusat

**[KODE]** `ApiClient.get/post/patch/delete` memakai `.timeout(15s)` tanpa `try/catch` (`lib/core/network/api_client.dart:49-89`). `TimeoutException`/`ClientException` akan dilempar ke pemanggil. Beberapa pemanggil menanganinya (mis. `ProfileStore.load`, `DompetPage._muatDompet`, `InputTimbangScreen._simpan`), tetapi beberapa tidak:

- `AnnouncementStore.load()` (`lib/core/stores/announcement_store.dart:240-242`) hanya `return` bila response gagal, dan tidak menangkap exception; dipanggil tanpa `await` di `initState` beranda.
- `AntreanTimbangScreen._muatSlot()` (`antrean_timbang_screen.dart:50-59`).
- `KatalogPage._muatKatalog()` (`katalog_harga_screen.dart:36-38`).
- `WhatsAppGatePage._muatProfil()` (`whatsapp_gate_screen.dart:25-28`).

Tidak ada handler 401 global: bila token tidak valid (mis. database di-reset atau token dicabut), setiap layar hanya menampilkan pesan "Unauthenticated." dari snackbar, tanpa membersihkan sesi dan tanpa mengarahkan ke login.

**Dampak:** saat backend mati atau token kedaluwarsa, layar bisa kosong/macet tanpa pesan, atau muncul unhandled async exception di log. Pengguna tidak tahu harus apa.

### P0-3 Jadwal basi dan antrean menggantung memblokir alur warga

**[UJI] [KODE]** Seeder memakai tanggal relatif (`today()`, `today()->addDay()` di `DatabaseSeeder.php:206-224`), tetapi database terakhir di-seed pada 12 Desember. Hari ini 14 Desember, sehingga **semua jadwal timbangan (12–13 Des) sudah lewat**. `GET /jadwal?upcoming=1` menyaring `tanggal_penimbangan >= today` (`JadwalController::penimbanganItems`), sehingga beranda warga tidak menampilkan sesi timbang sama sekali dan warga tidak bisa mengambil antrean.

Lebih lanjut, jadwal timbang 3 (13 Des) masih berstatus `aktif` dengan antrean warga berstatus `menunggu`. Akibatnya:

- `POST /jadwal` untuk sesi baru ditolak 422 "Hapus jadwal terbaru terlebih dahulu." (sudah diuji).
- `PATCH /jadwal/timbangan/3 {status: selesai}` ditolak 422 karena masih ada antrean yang belum selesai (sudah diuji).
- Beranda warga tetap menampilkan "tiket antrean aktif" untuk sesi yang sudah lewat, karena `_muatAntrean` hanya memfilter status `menunggu`/`dipanggil`, bukan tanggal (`beranda_warga_screen.dart:125-160`).
- Satu-satunya jalan keluar dari UI pengurus adalah **Batalkan jadwal** (`DELETE /jadwal/...`), yang diam-diam membatalkan semua antrean menunggu (pesan konfirmasi sudah menyebutkannya). Tidak ada tombol "Tutup sesi" maupun "Batalkan antrean" di UI, padahal `PATCH /antrean/{id}/status` tersedia di backend dan `DELETE /antrean/{id}` khusus warga.

**Dampak:** pada hari tanpa jadwal baru, alur antrean warga praktis terkunci sampai pengurus membatalkan jadwal lama. Ini bukan bug database, melainkan kombinasi data basi + aturan satu-jadwal-aktif + UI yang belum menyediakan aksi penutupan.

---

### P1-1 Dua jalur "Ajukan Pencairan" dengan aturan berbeda

**[KODE]** Di Dompet, `_ajukanPencairan` memanggil `ApiClient.ajukanPencairan(nominal: nominal)` tanpa `jadwalId` (`dompet_warga_screen.dart:289`), sehingga backend memilih jadwal aktif terdekat yang belum diikuti. Di Beranda, modal mengirim `jadwalId` dari kartu pengumuman (`beranda_warga_screen.dart:862-924`). Perbedaan lain: frontend mensyaratkan nominal ≥ Rp1.000 (`dompet_warga_screen.dart:278-281`) sedangkan backend `min:1`.

**Dampak:** pengguna bisa mendapat pesan 422 "Kamu sudah memiliki pengajuan pada jadwal pencairan ini." dari jadwal yang tidak ia pilih, atau mengajukan ke jadwal berbeda dari yang terlihat di layar. Tidak ada pemilih jadwal di Dompet.

### P1-2 "Setujui" sebenarnya langsung membayar

**[KODE] [UJI]** `PATCH /pencairan/{id}/setujui` mengubah status `diajukan → disetujui → selesai` dalam satu aksi (`DompetController::setujui`). Layar Kelola menulis "Status pencairan ... diubah menjadi selesai." (`kelola_antrian_pengumuman_screen.dart:1531`), tetapi Rekap Kas menulis "Pencairan ... disetujui." (`rekap_kas_screen.dart:555`). Endpoint `PATCH /pencairan/{id}/selesai` tidak dipakai frontend.

**Dampak:** pengurus mengira baru menyetujui, padahal dana sudah dinyatakan selesai dan saldo warga berkurang. Tidak ada konfirmasi nominal sebelum aksi bayar.

### P1-3 Slot dan jenis sampah dari warga diabaikan backend

**[KODE]** `POST /antrean` hanya memvalidasi `id_jadwal`/`pengumuman_id` (`AntreanController::store`). Field `slot_mulai`, `slot_selesai`, `jenis_sampah` yang dikirim frontend (`api_client.dart:206-218`) tidak dibaca. `GET /jadwal/{id}/slot` mengembalikan **satu slot** mewakili seluruh sesi dengan kuota = kuota sesi (`JadwalController::slot`). Sementara UI menulis "Setiap slot memiliki kuota maksimal 5 warga" (`antrean_timbang_screen.dart:516`) dan fallback `_buildTimeSlots` memakai kuota sesi (`:123-136`).

**Dampak:** janji UI (pilih jam, kuota per slot, jenis sampah) tidak ditegakkan dan tidak tersimpan. Data pilihan warga hilang tanpa pesan.

### P1-4 `loadPengurus()` melakukan mutasi saat memuat

**[KODE]** `AnnouncementStore.loadPengurus()` otomatis `PATCH /jadwal/{jenis}/{id} {status: selesai}` untuk jadwal yang penuh atau waktunya lewat (`announcement_store.dart:180-218`). Artinya membuka layar pengurus bisa menutup jadwal tanpa aksi eksplisit. Error selain 422 dikembalikan sebagai pesan, sedangkan 422 diabaikan. Untuk jadwal dengan antrean menunggu, auto-close selalu gagal 422 sehingga kartu lama tetap tampil.

**Dampak:** efek samping tersembunyi dan sulit diaudit. Lebih baik penutupan sesi menjadi tombol eksplisit.

### P1-5 Jadwal pencairan dari aplikasi tidak lengkap

**[KODE]** Saat menerbitkan jadwal pencairan, `publish()` mengirim `batas_pendaftaran = tanggal` (`announcement_store.dart:274-276`), padahal seeder memakai H-5 (`DatabaseSeeder.php:275-294`) dan pendaftaran seharusnya ditutup sebelum hari pencairan. Jam pencairan hanya disimpan di memori `_jamPencairan` (`:140-142`), sehingga setelah restart kartu pengurus menampilkan "Sesuai jadwal pencairan" tanpa jam. Backend juga tidak memiliki kolom jam untuk pencairan.

**Dampak:** pendaftaran bisa dibuka sampai hari-H; informasi jam hilang setiap restart. Konsisten dengan temuan bahwa pencairan tidak punya kolom jam di skema.

### P1-6 Filter bulan Rekap Kas tidak mengubah total/saldo

**[KODE]** `_muatKas` mengambil `/pencairan` (semua) dan `/rekap/kas` tanpa parameter periode (`rekap_kas_screen.dart:70-105`). Dropdown bulan hanya menyaring tabel dan `totalPencairan` turunan (`:131-139`), sedangkan kartu saldo tetap dari `rekapKas()` default bulan berjalan. Selain itu `bulan` diambil dari `diajukan_pada`, bukan tanggal pencairan.

**Dampak:** memilih "November" menampilkan tabel November dengan saldo Desember. Angka terlihat meyakinkan tetapi tidak konsisten.

---

### P2 (kualitas dan konsistensi)

| ID | Temuan | Bukti |
|---|---|---|
| P2-1 | Default API port 3000 di kode dan README, tetapi `AGENTS.md` menulis 8010 (`API lokal`, perintah `--port=8010`). `flutter run` tanpa `--dart-define` akan menembak 3000. | `api_config.dart:32-36`, `README.md:61-95`, `AGENTS.md` §2/§10 |
| P2-2 | Fallback katalog lokal kosong dengan komentar lama "dipakai saat server mati": jika API gagal, layar katalog kosong tanpa pesan. | `katalogAwal = []` (`katalog_pengurus_screen.dart:17`), `daftarSampah = []` (`katalog_harga_screen.dart:13`) |
| P2-3 | Field identitas login memakai `TextInputType.text`, bukan numerik/telepon, padahal mayoritas nomor WhatsApp. | `login_warga_screen.dart:235` |
| P2-4 | Hardcode identitas "RT 04 / RW 08", "Plamo Garden" di gate WhatsApp, dan navigasi `MaterialPageRoute` langsung (juga ±20 tempat lain di luar `routes.dart`), bertentangan dengan klaim navigasi terpusat. | `whatsapp_gate_screen.dart:105-108,143,186-187` |
| P2-5 | `_memuatSlot` baru `true` setelah `AnnouncementStore.load()`, tanpa pesan error; layar bisa terasa freeze saat backend lambat. | `antrean_timbang_screen.dart:50-59` |
| P2-6 | Penamaan `user_id` pada daftar antrean sebenarnya berisi `id_warga` (dipakai sebagai `wargaId`). Fungsional benar, tetapi rawan salah pakai nanti. | `kelola_antrian_pengumuman_screen.dart:253`, `input_timbang_screen.dart:154` |
| P2-7 | `flutter build apk --debug` gagal karena Java 26.0.2 tidak kompatibel dengan Gradle 9.3.1. Perlu JDK 17/21 (`flutter config --jdk-dir=...`) atau menaikkan Gradle. Bukan masalah kode. | [GAP] output build |

**Catatan positif:** `InputTimbangScreen._simpan` sudah menjaga kasus katalog kosong, `wargaId` null, dan error jaringan; `ProfileStore` sudah menyimpan pesan error ke `ValueNotifier`. Pola ini layak dipakai ulang di `AnnouncementStore` dan `_muatSlot`.

---

## 5. Solusi perbaikan

Urutan disarankan: **P0-2 → P0-3 → P0-1 → P1-1/P1-2 → P1-6 → P1-3/P1-4/P1-5 → P2**. P0-2 dan P0-3 memberi dampak tercepat dengan perubahan kecil.

### 5.1 P0-2: bungkus semua request di satu helper

File: `lib/core/network/api_client.dart`

```dart
import 'dart:async';

static Future<ApiResponse> _send(Future<http.Response> Function() run) async {
  try {
    final res = await run().timeout(const Duration(seconds: 15));
    final parsed = ApiResponse.fromHttp(res);
    if (parsed.statusCode == 401) {
      SessionStore.clear();
      // beri sinyal ke lapisan UI untuk kembali ke /login
      SessionStore.unauthorized.value++; // butuh ValueNotifier<int>
    }
    return parsed;
  } on TimeoutException {
    return ApiResponse(408, {'message': 'Server tidak merespons. Coba lagi.'});
  } on http.ClientException {
    return ApiResponse(503, {'message': 'Tidak bisa terhubung ke server.'});
  }
}

static Future<ApiResponse> get(String path) => _send(
      () => http.get(Uri.parse('$baseUrl$path'), headers: _headers),
    );
// post/patch/delete mengikuti pola yang sama
```

Untuk 401, tambahkan listener di root aplikasi (mis. `ValueListenableBuilder` di `MyApp` dengan `navigatorKey`), supaya hanya satu tempat yang mengarah ke login. Alternatif tanpa `navigatorKey`: setiap layar memeriksa `res.statusCode == 401` lewat helper `AppNavigator.keLogin`.

**Dampak:** menghilangkan unhandled exception, spinner macet, dan 401 berulang. Perkiraan: ±1–2 jam termasuk uji.

### 5.2 P0-3: buka jalan keluar jadwal basi

Jangka pendek (data):

```powershell
cd C:\laragon\www\PBL-TRPL-306\trim-backend
powershell -ExecutionPolicy Bypass -File .\scripts\seed.ps1 --force   # re-seed dengan tanggal hari ini
```

Perbaikan UI (lebih tahan lama), di `kelola_antrian_pengumuman_screen.dart`:

1. Tambah aksi **Tutup sesi** → `PATCH /jadwal/{jenis}/{id} {status: 'selesai'}`. Jika 422, tampilkan alasan backend apa adanya.
2. Tambah aksi **Batalkan antrean** per item → `PATCH /antrean/{id}/status {status: 'batal'}` (endpoint sudah ada, belum dipakai UI).
3. Di beranda warga, jangan tampilkan tiket sebagai aktif jika `tanggal jadwal < today`; tampilkan "sesi berakhir" dan arahkan ke jadwal berikutnya.
4. Tampilkan empty-state jujur: "Belum ada sesi timbang mendatang" + tanggal sesi terakhir, bukan sekadar kartu hilang.

**Dampak:** warga bisa mendaftar lagi setelah sesi lama ditutup. Perkiraan: ±1 jam UI + 5 menit re-seed.

### 5.3 P0-1: sesi persisten

File: `lib/core/session/session_store.dart` + bootstrap `main.dart`.

```dart
// pubspec: shared_preferences: ^2.x  (atau flutter_secure_storage untuk token)
static Future<void> restore() async {
  final prefs = await SharedPreferences.getInstance();
  _token = prefs.getString('token');
  role = prefs.getString('role');
  nama = prefs.getString('nama');
}
```

`main()` menjadi `await SessionStore.restore();` sebelum `runApp`. Simpan ulang di `set()` dan hapus di `clear()`.

**Keputusan yang dibutuhkan:** menambah dependency. Bila aturan "tanpa dependency baru" masih berlaku, alternatifnya adalah tetap in-memory tetapi wajib menampilkan pesan "Sesi berakhir, silakan login" saat 401 dan mendokumentasikan bahwa refresh web logout. Rekomendasi: `shared_preferences` untuk role/nama dan secure storage untuk token bila platform mendukung; jika tidak, minimal `shared_preferences` dengan catatan risiko token tersimpan plaintext.

### 5.4 P1-1/P1-2: satukan aksi pencairan

- Buat satu widget `AjukanPencairanSheet({required AnnouncementData jadwal, required int saldo})` dan panggil dari Dompet maupun Beranda, selalu dengan `jadwalId` yang dipilih pengguna (dropdown bila ada lebih dari satu jadwal).
- Samakan batas minimal (pilih satu: 1.000 di kedua sisi, atau ubah validasi backend).
- Ganti label aksi menjadi **"Bayar & Selesaikan"** dengan dialog konfirmasi nominal dan nama warga, atau benar-benar pisahkan dua tahap (setujui → selesai) dan panggil `/pencairan/{id}/selesai` dari tombol kedua.
- Perbaiki pesan `rekap_kas_screen.dart:555` agar tidak lagi menulis "disetujui" untuk aksi yang sudah membayar.

### 5.5 P1-6: rekap kas mengikuti bulan

```dart
final awal = _awalBulan(bulanDipilih);   // null untuk 'Semua Bulan'
final akhir = _akhirBulan(bulanDipilih);
final hasil = await Future.wait([
  ApiClient.get('/pencairan'),
  ApiClient.rekapKas(awal: awal, akhir: akhir),
]);
```

Gunakan `periode` dari respons `/rekap/kas` sebagai label, bukan dropdown terpisah, dan ambil `bulan` tabel dari `tanggal_pencairan` bila tersedia.

### 5.6 P1-3: putuskan arah slot

- **Opsi A (cepat):** hapus field slot/jenis sampah dari UI dan `ApiClient.buatAntrean`, perbaiki teks "kuota maksimal 5 warga" menjadi kuota sesi yang sebenarnya. Risiko: kehilangan fitur yang tampak ditawarkan.
- **Opsi B (fitur utuh):** simpan `slot_mulai`, `slot_selesai`, `jenis_sampah` di tabel `antrian` (migrasi) dan validasi kuota per slot di backend. Risiko: perubahan backend + migrasi data.

Rekomendasi: A dulu untuk konsistensi, B bila fitur slot memang dibutuhkan M11.

### 5.7 P1-4/P1-5: jadwal eksplisit

- Hapus auto-PATCH dari `loadPengurus()`; sediakan tombol "Tutup sesi" (lihat 5.2).
- Pada form jadwal pencairan, pisahkan input `tanggal pencairan` dan `batas pendaftaran` (default H-2), kirim keduanya.
- Hapus `_jamPencairan` in-memory atau simpan jam ke backend bila memang ditampilkan. Untuk sementara, tampilkan tanpa jam.

### 5.8 P2 cepat

- Samakan port di `AGENTS.md` dengan `api_config.dart`/README (3000), atau ubah default config bila 8010 yang benar.
- Isi fallback katalog atau tampilkan error "Gagal memuat katalog" alih-alih daftar kosong.
- `keyboardType: TextInputType.phone` pada field identitas login.
- Hapus hardcode RT/RW/grup dan ambil dari `ProfileStore`/`/profile`; ganti `MaterialPageRoute` bertahap ke named route.
- Set `_memuatSlot = true` sebelum request dan tampilkan pesan error bila gagal.
- Rename `user_id` → `id_warga` pada map antrean.

---

## 6. Verifikasi yang belum dilakukan (gap jujur)

- Interaksi UI nyata (klik, scroll, dialog) belum diotomasi: `flutter run -d chrome` hanya diverifikasi boot tanpa exception di log terminal.
- `flutter build apk` belum berhasil karena lingkungan Java/Gradle.
- Pengiriman OTP WhatsApp hanya diuji secara kode (`dev_code` pada environment local); gateway asli tidak diuji.
- Pengujian produksi (ngrok/HTTPS, perangkat fisik) tidak termasuk sesi ini.

---

## 7. Lampiran: bukti perintah

```powershell
# frontend
flutter analyze          # 0 error, 0 warning, 35 info
flutter test             # 6/6 lulus
flutter build web --release

# backend (contoh)
php artisan serve --host=127.0.0.1 --port=3000
php artisan cache:clear  # reset throttle login saat pengujian
```

Skrip uji API tersimpan di `C:\Users\USER\AppData\Local\Temp\opencode\` dan bukan bagian repo.
