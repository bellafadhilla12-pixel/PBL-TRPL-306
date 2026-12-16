# AGENTS.md — PBL-TRPL-306 (TRIM)

> **Handoff sesi + konteks proyek.**
> Untuk aturan Laravel/PHP, tetap baca `trim-backend/AGENTS.md` (Laravel Boost guidelines).
> File ini tidak menggantikan aturan tersebut; file ini menjelaskan konteks, keputusan, dan pekerjaan yang sedang berjalan.

---

## Aturan operasional terkini

- Pengajuan pencairan hanya pada tanggal pelaksanaan (hari H), minimum Rp1.000. Aturan H-2 tidak berlaku lagi. Warga mengajukan dari kartu jadwal di Beranda; Dompet menampilkan saldo dan riwayat.
- Pengurus baru bisa membayar mulai hari H. API menolak pengajuan atau pembayaran di luar aturan, meski dipanggil langsung.
- Backend lokal standar memakai port `3000`. Cek `GET /api/health`; jika memakai `3333`, jalankan server pada port itu dan samakan `API_BASE_URL` di Flutter.
- PHP runtime memakai `trim_app`; migrasi dan seed demo memakai `trim_admin`. Jangan seed atau reset database berisi data nyata.

## 1. Ringkasan proyek

- **Proyek:** TRIM (sistem bank sampah) untuk PBL-TRPL-306.
- **Stack:** Laravel REST API + Flutter.
- **Database utama:** MySQL `trimset`.
- **Fokus sesi ini:** Praktikum Minggu 10 (Latihan Tim — Vulnerability Assessment & Risk Register), persiapan Minggu 11 (Injection & Mitigasi), dan audit alur aplikasi TRIM (backend + frontend) pada 2026-12-14.
- **Bahasa deliverables:** Indonesia.
- **Pembagian tugas:** `Pengerja 1` … `Pengerja 6` (bukan nama mahasiswa).

---

## 2. Lingkungan

| Komponen | Nilai |
|---|---|
| OS | Windows / Laragon |
| Repo | `C:\laragon\www\PBL-TRPL-306` |
| Backend | `C:\laragon\www\PBL-TRPL-306\trim-backend` |
| Frontend | `C:\laragon\www\PBL-TRPL-306\trim-frontend` |
| PHP | 8.3.30 |
| MySQL | 8.4.3 |
| MySQL CLI | `C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe` |
| JDK untuk build APK | Microsoft OpenJDK 21 (`C:\Program Files\Microsoft\jdk-21.0.13.103-hotspot`). JDK 26 sistem **tidak** kompatibel dengan Gradle 9.3.1. |
| API lokal | `http://127.0.0.1:3000` |
| Database | `trimset` |

---

## 3. File dan folder penting

### M10
- `C:\laragon\www\M10\Panduan_Praktikum_M10_Latihan_Tim.md` — panduan M10 (±59 KB). **Status: untracked di git. Jangan hapus.**
- `C:\laragon\www\SS KBD M10.pdf` — PDF evidence tim M10 (24 halaman). **Sudah direview; gap-nya ada di bagian 7.**
- `C:\laragon\www\KBD M9 SS.pdf` — laporan M9 (39 halaman), sudah direview sebelumnya.

### M11
- `C:\laragon\www\Minggu 11 - Praktikum.pdf` — materi resmi P11 (26 halaman). **Sudah dibaca; keputusan timing ada di bagian 8.**

### Backend
- `trim-backend/routes/api.php` — peta route + role/middleware.
- `trim-backend/database/seeders/DatabaseSeeder.php` — sumber data dummy M10.
- `trim-backend/trimset_final.sql` — skema + 18 base table + 5 view + 18 trigger + grant + data audit.
- `trim-backend/scripts/backup.ps1` — backup (`mysqldump` + SHA256 + retensi 14 hari).
- `trim-backend/scripts/restore.ps1` — restore ke database uji.
- `trim-backend/app/Http/Controllers/Api/AuthController.php` — login/register/verifikasi.
- `trim-backend/app/Http/Middleware/AuditRequest.php` — audit HTTP gagal/denied.
- `trim-backend/app/Observers/AuditObserver.php` — audit CRUD + redaksi PII.
- `trim-backend/app/Models/AuditLog.php` — model audit.
- `trim-backend/database/migrations/2026_12_14_000001_add_slot_fields_to_antrian_table.php` — menambah `slot_mulai`, `slot_selesai`, `jenis_sampah` (JSON) ke tabel `antrian` agar pilihan warga tidak dibuang.

### Frontend (Flutter)
- `trim-frontend/lib/core/network/api_client.dart` — semua request lewat `_send`: timeout 15 dtk, error jaringan → 503, 401 → sesi dibersihkan.
- `trim-frontend/lib/core/session/session_store.dart` — sesi persisten (`shared_preferences`) + `unauthorized` notifier.
- `trim-frontend/lib/app/app.dart` — `initialRoute` dari sesi, redirect 401 via `navigatorKey`.
- `trim-frontend/lib/app/routes.dart` — `AppRoutes` + `AppNavigator` (`ruteWarga`, `ruteUntukRole`, `bukaAwal`).
- `trim-frontend/lib/main.dart` — async, `SessionStore.restore()` sebelum `runApp`.
- `trim-frontend/lib/core/stores/announcement_store.dart` — jadwal aktif; tanpa auto-PATCH; hari H untuk pengajuan pencairan.
- `trim-frontend/lib/features/warga/presentation/widgets/ajukan_pencairan_sheet.dart` — helper pencairan bersama (Dompet & Beranda).
- `trim-frontend/lib/features/pengurus/presentation/kelola_antrian_pengumuman_screen.dart` — aksi pengurus: Tutup sesi, Batalkan antrean, Bayar & Selesaikan.
- `trim-frontend/lib/features/pengurus/presentation/rekap_kas_screen.dart` — filter bulan dikirim sebagai `periode_awal`/`periode_akhir`.
- `trim-frontend/docs/analisis-alur-2026-12-14.md` — laporan audit alur (P0/P1/P2). **Untracked.**

### Mitigasi M10 (F-01 … F-10)
- `trim-backend/docs/m10-mitigasi/README.md` — catatan eksekusi mitigasi. **Gitignored (lokal), jangan dihapus.**
- `trim-backend/docs/m10-mitigasi/before/` — evidence kondisi awal (2026-12-10). Jangan ditimpa.
- `trim-backend/docs/m10-mitigasi/after/` — evidence setelah mitigasi (2026-12-12), termasuk `07-security-tests.txt`, `10-f07-no-hp-encryption.txt`, `11-f10-password-policy.txt`.
- `trim-backend/database/security/03_accounts.example.sql` — template akun DB (`trim_admin`/`trim_app`/`trim_reader`), tanpa password asli.
- `trim-backend/database/security/05_grants.sql` — least privilege `trim_app` + `trim_reader`.
- `trim-backend/database/security/08_hardening.sql` — hardening manual (root password, komponen `validate_password`, catatan `my.ini`).
- `trim-backend/scripts/migrate.ps1`, `trim-backend/scripts/seed.ps1` — migrasi/seed sebagai `trim_admin` (bukan `trim_app`).
- `trim-backend/scripts/security-tests.ps1` — uji grant/least privilege (assert allowed/denied per tabel).
- `trim-backend/app/Support/PiiHasher.php` — blind index HMAC-SHA256 untuk `warga.no_hp_hash` (F-07).

---

## 4. Data seeder yang dipakai

`php artisan db:seed` membuat:

| Data | Jumlah |
|---|---|
| users | 4 (`pengurus`, `ubs`, 2 warga) |
| warga | 2 |
| transaksi_penimbangan | 2 |
| detail_transaksi | 3 |
| antrian | 3 |
| pencairan | 2 |
| saldo | 2 |
| edukasi | 3 |
| jadwal_penimbangan | 3 |
| jadwal_pencairan | 3 |

Akun:
- `pengurus` — role `pengurus`, aktif.
- `ubs` — role `ubs`, aktif.
- `081234567890` — warga terverifikasi, `whatsapp_group_joined_at` NULL.
- `081234567891` — warga menunggu verifikasi.

**Penting:**
- Password demo **dibuat acak** oleh seeder dan ditulis ke
  `storage/security/demo-users.local.json` (gitignored). **Jangan hardcode
  password di dokumen/AGENTS.md.** Password lama `123456`/`rahasia123` sudah
  tidak berlaku.
- `db:seed` **tidak** membuat skema dan **tidak** mengosongkan `audit_log`.
- Runtime aplikasi memakai `trim_app` (least privilege), sedangkan seed/migrasi
  harus memakai `trim_admin`. Gunakan `powershell -File .\scripts\seed.ps1`.
- Jika tabel belum ada: impor `trimset_final.sql` dulu, baru jalankan seeder.
- Warga wajib `POST /api/warga/whatsapp-group/join` sebelum endpoint warga bisa diakses.
- Uji IDOR A2 menambah 1 transaksi/antrian/detail. Setelah uji, count menjadi **transaksi 3, detail 4, antrian 4** (bukan 2/3/3). Dokumentasikan atau re-seed sebelum backup.

---

## 5. Keputusan penting sesi ini

1. **Finding M10 dikonsolidasikan berdasarkan root cause:** F-01 … F-10 (tidak dipecah per assessment).
2. **Akun uji memakai data `DatabaseSeeder`**, bukan data manual.
3. **Warga flow:** login → join WhatsApp group → akses endpoint warga.
4. **IDOR test** memakai data tambahan via API (verifikasi warga 2, join grup, buat antrian, pengurus buat transaksi). Ini yang menambah transaksi ke-3.
5. **Audit trail M9 tidak dibangun ulang.** Audit sudah ada (`AuditLog`, `AuditObserver`, `AuditRequest`, record manual). Gunakan sebagai evidence A6.
6. **Deliverable lebih baik Markdown + label platform** (`Windows PowerShell`, `MySQL CLI`, `phpMyAdmin`, `Output`) daripada PDF. PDF sering rusak/terpotong. Jangan generate PDF baru kecuali diminta eksplisit.
7. **M10 PDF evidence tim** sudah direview; jangan langsung menganggap “sesuai panduan”. Gap utama ada di A1, A2, A8, A9 dan sanitasi screenshot.
8. **M11:** mitigasi injection dilakukan **saat P11**, bukan sebelum P11. Yang wajib sebelum merge/deployment adalah menghapus/nonaktifkan route lab.
9. **Audit alur 2026-12-14:** temuan diberi prioritas P0/P1/P2 dan diperbaiki (detail bagian 15).
10. **P1-3 slot/jenis sampah:** disimpan di tabel `antrian` (backend) agar pilihan warga tidak hilang; sebelumnya diabaikan.
11. **Penutupan sesi** kini aksi eksplisit pengurus (Tutup sesi / Batalkan antrean), bukan auto-PATCH tersembunyi saat layar dibuka.
12. **Label bayar pencairan:** `PATCH /pencairan/{id}/setujui` langsung membayar (status `selesai`), jadi label UI menjadi "Bayar & Selesaikan" dengan konfirmasi.
13. **Port API = 3000** (dipakai pengujian); `AGENTS.md` diselaraskan dari 8010.
14. **Build APK:** butuh JDK 21 + `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn` (DNS `storage.googleapis.com` gagal di jaringan ini) + ruang disk.

---

## 6. Temuan M10 (F-01 … F-10)

| ID | Ringkasan | Level |
|---|---|---|
| F-01 | Runtime Laravel memakai `root@localhost` tanpa password; root punya ALL PRIVILEGES + GRANT OPTION; `trim_app` least privilege tidak dipakai. | Critical (16) |
| F-02 | Password plaintext `trim_admin`/`trim_app`/`trim_reader` ada di `trimset_final.sql` yang di-track git; kredensial masih valid. | Critical (12) |
| F-03 | Credential default/lemah (`pengurus`/`ubs` 6 digit) + `/api/login` tanpa throttle/lockout. | Critical (16) |
| F-04 | Request tanpa token + tanpa `Accept: application/json` → HTTP 500 + stack trace (`APP_DEBUG=true`), bukan 401. | High (8) |
| F-05 | Login gagal tercatat dua kali (`login_failed` 401 + `post api/login` 422); actor NULL. | Medium (6) |
| F-06 | Request 401 tanpa token tidak diaudit; runtime root dapat mengubah/menghapus `audit_log`; DML langsung tidak tercatat (`general_log=OFF`). | High (9) |
| F-07 | `warga.no_hp` plaintext; masking hanya di view. | Medium (6) |
| F-08 | `bind_address=*` + 6 akun user host `%` sisa praktikum; `staff_viewer` punya SELECT ke DB lain. | Medium (6) |
| F-09 | Tidak ada backup terjadwal/terkini; `credentials.local.json` tidak ada; backup dijalankan sebagai root. | High (8) |
| F-10 | `validate_password` tidak terpasang; tidak ada password policy MySQL. | Medium (6) |

**Distribusi:** 3 Critical, 3 High, 4 Medium, 0 Low.

### Status mitigasi (2026-12-12, commit `6126ecc`)

Seluruh finding F-01 … F-10 sudah dieksekusi **tanpa menyentuh endpoint lab P11** (tidak ada route `/api/lab/*`). Bukti kondisi awal: `trim-backend/docs/m10-mitigasi/before/`; bukti setelah mitigasi: `after/`.

| ID | Status | Bukti ringkas |
|---|---|---|
| F-01 | Selesai | Runtime pindah ke `trim_app`; `after/02-grants-trim_app.txt`, `before/02-grants-root.txt` |
| F-02 | Selesai | Password `trim_admin`/`trim_app`/`trim_reader` dirotasi; blok `IDENTIFIED BY` plaintext di `trimset_final.sql` diganti `<REDACTED>` |
| F-03 | Selesai | `throttle:5,1` pada `/api/login`; password demo acak di `storage/security/demo-users.local.json` (gitignored) |
| F-04 | Selesai | `ForceJsonRequest` + `APP_DEBUG=false`; 401 JSON, bukan 500 + stack trace; `after/05-api-after.txt` |
| F-05 | Selesai | `AuditRequest` menghormati `audit_handled`; login gagal tercatat satu kali; `after/07-security-tests.txt` |
| F-06 | Sebagian | 401 tanpa token diaudit; `trim_app` hanya `INSERT` ke `audit_log`; `general_log` tetap `OFF` |
| F-07 | Selesai | `no_hp` cast `encrypted` + blind index `no_hp_hash`; `after/10-f07-no-hp-encryption.txt` |
| F-08 | Selesai | `bind-address=127.0.0.1`; akun host `%` dikunci + grant dicabut; `after/03-mysql-vars.txt` |
| F-09 | Selesai | `credentials.local.json`; backup harian 02:00 (Task Scheduler `TRIM M10 Backup trimset`); `after/06-backup.txt` |
| F-10 | Selesai | `component_validate_password` + policy MEDIUM/length 12; password lemah ditolak `ERROR 1819`; `after/11-f10-password-policy.txt` |

**Detail F-10 (password policy):**

- **MySQL:** komponen `component_validate_password` berasal dari DLL resmi MySQL 8.4.3, disalin ke `plugin_dir` (79 KB), lalu `INSTALL COMPONENT 'file://component_validate_password'`. Nilai aktif: `policy=MEDIUM`, `length=12`, `mixed_case_count=1`, `number_count=1`, `special_char_count=1`, `check_user_name=ON`. Yang dipersist hanya `validate_password.length=12`; `policy` MEDIUM adalah default komponen, jadi aman setelah restart, tetapi jangan mengandalkan `SET GLOBAL` untuk nilai lain.
- **Uji:** `CREATE USER` dengan password lemah → `ERROR 1819 (HY000) Your password does not satisfy the current policy requirements`; akun probe tidak terbentuk.
- **Aplikasi (kompensasi):** aturan Laravel min 10 karakter + huruf kecil + huruf besar + angka, berlaku di `POST /api/register`, `POST /api/password/reset`, dan `POST /reset-password/{...}`. Ini **tidak** dikendalikan MySQL; evidence `after/09-password-policy.txt`.
- **Konsekuensi operasional:** selama komponen aktif, pembuatan akun DB baru lewat `03_accounts.local.sql` wajib menyertakan minimal 1 karakter khusus. Generator alnum 32 karakter yang dipakai panduan device baru akan **ditolak** `ERROR 1819`, bukan gagal koneksi.
- **Rotasi kredensial:** setelah `ALTER USER`, pastikan `storage/security/credentials.local.json` dan `.env` (`DB_USERNAME=trim_app` + field `app`) sinkron. `seed.ps1` memakai `trim_admin`, sehingga password `trim_app` yang tidak sinkron baru muncul sebagai `1045` saat aplikasi/login diuji, bukan saat seed.

### Fakta before-mitigasi (diverifikasi langsung, 2026-12-10)

Daftar ini mendokumentasikan kondisi **sebelum** mitigasi. Jangan dipakai sebagai status terkini.

- `root@localhost` punya ALL PRIVILEGES + GRANT OPTION. **Sekarang:** runtime memakai `trim_app`, root berpassword.
- `trim_admin`, `trim_app`, `trim_reader` masih bisa login dengan password plaintext dari `trimset_final.sql`. **Sekarang:** password sudah dirotasi dan blok `IDENTIFIED BY` di dump diganti `<REDACTED>`.
- **`trim_app` tidak bisa `SELECT` tabel `edukasi`** (`ERROR 1142`), padahal API punya `POST/PATCH/DELETE /api/edukasi`. Klaim panduan “`trim_app` sesuai CRUD aplikasi” **tidak akurat**. **Sekarang:** grant `edukasi` ditambahkan di `05_grants.sql`.
- `staff_viewer` punya `SELECT` ke `db_latihan_sec.transactions` dan `v_user_public`. **Sekarang:** akun host `%` dikunci dan grant dicabut.
- `bind_address=*`, `require_secure_transport=0`, `general_log=OFF`, `validate_password` kosong. **Sekarang:** `bind-address=127.0.0.1` dan `validate_password` aktif (MEDIUM/length 12); `general_log` tetap `OFF`, `require_secure_transport` tetap `0`.
- Count live terakhir: users 4, warga 2, saldo 2, transaksi 3, detail 4, pencairan 2, audit 1199, antrian 4, edukasi 3. **Audit terus bertambah; jangan anggap 1199 angka tetap.**
- 18 base table, 5 view, 18 trigger.

---

## 7. Review `SS KBD M10.pdf` — gap yang belum beres

### 7.1 Gap per assessment

| Assessment | Sudah ada | Kurang / masalah |
|---|---|---|
| **A1** (hal. 1–2) | Sanitasi `.env`, seed, 4 user, count, bcrypt, audit login | Tidak ada response **login sukses 200 + role**, **login gagal 422 + pesan**, **401 tanpa token** di A1. `Hash::check` dan `route:list -v` hanya diklaim, tidak ada screenshot. |
| **A2** (hal. 2–3) | Count role, audit 403, audit login/join | Tidak ada output HTTP skenario: 200 pengurus `/api/verifikasi`, 403 warga/ubs, 403 sebelum join, 200 join, 200 transaksi, 200 `/1` `/2`, 404 `/999`, 403 unverified. IDOR hanya terlihat di audit, tanpa setup/ownership. |
| **A3** (hal. 3–4) | `CURRENT_USER()=root`, `USER()`, grant `trim_app`/`trim_reader`, matriks privilege | **`SHOW GRANTS FOR root@localhost` tidak ada**, padahal F-01 mengklaim ALL + GRANT OPTION. Matriks `trim_app` tidak memuat `edukasi`. |
| **A4** (hal. 4–5) | `.env` tersanitasi, `git check-ignore`, `git ls-files`, status password akun, `IDENTIFIED BY` disamarkan | Tidak ada screenshot login `trim_app`/`trim_reader` (padahal tabel evidence F-02 mengklaim “login berhasil”). |
| **A5** (hal. 5–7) | Info schema, ciphertext 2/2, bcrypt 4/4, view masking, redaksi audit, inventory | Tidak ada `SELECT no_hp FROM warga` langsung. Audit masih menampilkan `nama`, `kota`, `status_tempat_tinggal`; klaim “PII diredaksi” perlu diperjelas. |
| **A6** (hal. 8–10) | Semua query audit, duplikasi login, redaksi, delta 401 = 0 | **Lengkap.** Tidak ada gap berarti. |
| **A7** (hal. 10–11) | Daftar 23 akun, lock status, bind/port, identitas koneksi | Tidak ada tabel kesimpulan A7. “6 akun host `%`” benar untuk 6 user, tetapi daftar menampilkan 10 baris `%` (6 user + 4 role). Klaim “satu punya SELECT ke DB lain” belum ditampilkan. |
| **A8** (hal. 11–13) | Folder awal, kredensial tidak ada, restore lama, backup baru, restore, count users, ciphertext, DROP | SHA256 terpotong; isi `.sql.json` tidak ada; tidak ada listing setelah backup; count hanya `users`; `transaksi=3` vs panduan 2; “folder awal kosong” bertentangan dengan file 7 Des; restore lama 17 tabel vs baseline 18; tanggal 8 vs 9 Des. |
| **A9** (hal. 13–14) | Endpoint table, 401/200/200/200/404/403, audit 403 | Tidak ada `warga_other_tx=403` (IDOR) dan `no_token_non_json=500` + stack trace. F-04 (High) belum punya evidence. `APP_DEBUG=true` juga tidak terlihat. |
| **A10** (hal. 14–16) | Variabel MySQL, plugin kosong, 23 akun, checklist | Tidak ada `SHOW GRANTS root` (sama seperti A3). Checklist `APP_DEBUG=true + 500 trace` belum ada screenshot. |

### 7.2 Kontradiksi angka/tanggal

- Baseline menulis **8 Desember 2026**, tetapi backup `trimset_20261209_141218.sql` dan audit `2026-12-09` → evidence 9 Desember.
- A8 menulis backup “8 Des 2026”, padahal file 9 Desember 14:12.
- Baseline “data dari `DatabaseSeeder`”, tetapi data aktual setelah IDOR: **transaksi 3, detail 4, antrian 4** (seeder 2/3/3).
- F-09 evidence “folder backup awal kosong”, padahal hal. 11 menunjukkan backup 7 Desember sudah ada.
- A8 “seluruh count sama”, tetapi hanya `users` yang dibandingkan.
- “6 akun host `%`” vs 10 baris `%` (6 user + 4 role).
- Baseline “baris audit dari `COUNT(*)`” tidak menulis angka; A6 hanya snapshot 1194, audit live 1199.

### 7.3 Sanitasi

- **Pelanggaran:** hal. 1 output `php artisan db:seed` menampilkan password dummy mentah (`warga / rahasia123`, `pengurus / 123456`, `ubs / 123456`). Sensor/blur.
- Sudah aman: `.env` (`DB_PASSWORD`, `APP_KEY`), `IDENTIFIED BY` di `trimset_final.sql`, token Bearer, password di audit.
- `DB_USERNAME=root` sengaja ditampilkan sebagai evidence F-01; bukan secret, tetapi jangan tambahkan `DB_PASSWORD`.

---

## 8. Praktikum 11 — keputusan timing

**Pertanyaan:** mitigasi dilakukan sebelum P11 atau saat P11?

**Jawaban:** **saat P11**, bukan sebelum P11.

Dasar dari `Minggu 11 - Praktikum.pdf`:
- Hal. 5–6: alur `Vulnerable → Attack/Test → Mitigation → Retest → Secure`.
- Hal. 13–14 (Langkah 4): mitigasi parameter binding.
- Hal. 19–21 (Langkah 8–9): retest + before/after.
- Hal. 24 poin 5: “dokumentasikan kondisi Vulnerable **sebelum mengubah kode**.”
- Hal. 24 poin 10: route/file lab vulnerable **dihapus/nonaktif sebelum merge/deployment**.

**Implikasi:**
- Jangan mitigasi endpoint lab P11 sebelum screenshot `Vulnerable` dan `Attack/Test`; nanti evidence “before” hilang.
- **P11 hanya membahas injection + least privilege.** Mitigasi F-01…F-10 sudah dieksekusi terpisah pada 2026-12-12 (commit `6126ecc`) tanpa menyentuh lab P11; residual F-06 (`general_log`) dan F-07 (duplikasi nomor di `users.username`) dijadwalkan setelah P11.
- Mitigasi M10 sudah dieksekusi 2026-12-12; yang tersisa hanya residual F-06/F-07 di atas. Untuk pekerjaan berikutnya, mitigasi tetap harus selesai sebelum publikasi/merge/deployment.
- Jika proyek sudah aman: jangan tambah vulnerability ke main branch. Gunakan endpoint lab terpisah/salinan lokal dan tunjukkan query proyek sudah binding (hal. 24 poin 6).
- Hapus/nonaktifkan route lab sebelum merge/deployment.

### Timeline yang disarankan

| Waktu | Aksi |
|---|---|
| Sebelum P11 | Siapkan dataset `kb_p11`, endpoint lab rentan, ambil evidence normal. **Jangan mitigasi dulu.** |
| Saat P11 | Mitigasi parameter binding, retest payload sama, bandingkan before/after, cek least privilege. |
| Setelah P11 | Remediasi finding M10 yang tidak tercakup P11; retest; update risk register. |
| Sebelum publish/merge/deploy | Hapus route lab; pastikan Critical/High sudah dimitigasi atau diterima risikonya. |

---

## 9. Rencana M11 (dari materi)

- Database: `kb_p11`.
- Tabel: `lab_users (id, name, email)` + 3 data dummy (`Andi Demo`, `Budi Demo`, `Citra Demo`).
- Endpoint rentan: `GET /api/lab/vulnerable-search?email=...` dengan concatenation.
- Payload benign: `' OR 1=1 --`.
- Mitigasi: `DB::select('SELECT ... WHERE email = ?', [$email])`.
- Alternatif aman: Query Builder `DB::table('lab_users')->where('email', $email)->get(...)`.
- Eloquent: `LabUser::query()->where('email', $email)->get(...)`.
- Raw review: raw rentan vs raw binding vs `whereRaw('email = ?', [$email])`.
- Retest: positive `andi@example.test` → 1 record; negative `' OR 1=1 --` → 0/literal no-match.
- Least privilege: `SHOW GRANTS FOR 'laravel_app'@'host'`; cek SELECT vs DROP/CREATE, GRANT OPTION, akun terpisah dari root.
- Status akhir: `Comply` / `Partially comply` / `Not comply` / `Not Applicable`.
- Praktikum Tim: inventaris endpoint, cari raw SQL/`DB::raw`/`whereRaw`/`selectRaw`/`orderByRaw`, pilih satu endpoint aman + data dummy, dokumentasikan vulnerable sebelum ubah kode, refactor dengan binding, retest di salinan lokal, simpan evidence, hapus route lab sebelum merge.
- Laporan: Bab 1 individu, Bab 2 tim (caption + `Pengerja N`), Bab 3 kesimpulan, Lampiran.

---

## 10. Perintah yang sering dipakai

```powershell
cd C:\laragon\www\PBL-TRPL-306\trim-backend
powershell -ExecutionPolicy Bypass -File .\scripts\seed.ps1   # seed sebagai trim_admin
powershell -ExecutionPolicy Bypass -File .\scripts\seed.ps1 --force   # re-seed (mengosongkan data demo)
powershell -ExecutionPolicy Bypass -File .\scripts\migrate.ps1 --force   # migrasi sebagai trim_admin
powershell -ExecutionPolicy Bypass -File .\scripts\security-tests.ps1    # uji grant/least privilege
php artisan serve --host=127.0.0.1 --port=3000
php artisan route:list --path=api --except-vendor
php artisan test --compact
vendor/bin/pint --dirty --format agent
```

MySQL CLI (root sekarang punya password; baca dari credentials):

```powershell
$c = Get-Content .\storage\security\credentials.local.json -Raw | ConvertFrom-Json
$env:MYSQL_PWD = $c.root
& "C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe" -u root -N -e "SELECT COUNT(*) FROM trimset.audit_log;"
Remove-Item Env:MYSQL_PWD
```

Cek F-10 (komponen + policy aktif):

```powershell
$c = Get-Content .\storage\security\credentials.local.json -Raw | ConvertFrom-Json
$env:MYSQL_PWD = $c.root
$m = "C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe"
& $m -u root -N -e "SELECT component_urn FROM mysql.component;"
& $m -u root -N -e "SHOW VARIABLES LIKE 'validate_password%';"
Remove-Item Env:MYSQL_PWD
```

Backup/restore (password dibaca otomatis dari `storage/security/credentials.local.json`):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\backup.ps1
$b = (Get-ChildItem .\storage\backups\trimset_*.sql | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
powershell -ExecutionPolicy Bypass -File .\scripts\restore.ps1 -BackupFile $b -TargetDatabase trimset_restore_test
```

Build APK (JDK 21 + mirror, karena JDK 26 dan DNS `storage.googleapis.com` tidak bisa dipakai):

```powershell
cd C:\laragon\www\PBL-TRPL-306\trim-frontend
$env:JAVA_HOME='C:\Program Files\Microsoft\jdk-21.0.13.103-hotspot'
$env:Path="$env:JAVA_HOME\bin;$env:Path"
$env:FLUTTER_STORAGE_BASE_URL='https://storage.flutter-io.cn'
flutter build apk --debug --target-platform android-arm64 --dart-define=API_BASE_URL=http://IP-LAN-KOMPUTER:3000/api
# hasil: build\app\outputs\flutter-apk\app-debug.apk
```

- `--release` butuh signing; hapus `--target-platform` untuk semua arsitektur.
- Env hanya berlaku per terminal; set ulang setiap build.
- Disk C harus punya ruang bebas (build debug butuh beberapa GB). `flutter clean` + hapus cache Gradle aman untuk membebaskan ruang.

---

## 11. Aturan keamanan & sanitasi

- **Jangan** menampilkan `.env` lengkap, password, token Bearer, API key, `APP_KEY`, atau secret di screenshot/dokumen.
- Untuk `.env`, gunakan output tersanitasi (`<REDACTED>`).
- Untuk `trimset_final.sql`, gunakan `IDENTIFIED BY '<REDACTED>'`.
- **Jangan** port scanning atau uji destruktif.
- **Jangan** mengubah data nyata; gunakan data dummy seeder.
- **Jangan** commit `storage/backups`, `credentials.local.json`, atau file berisi secret.
- **Jangan** revert pekerjaan user yang tidak terkait.
- **Jangan** menjalankan `migrate:fresh` di `trimset` tanpa izin.
- **Jangan** menambahkan vulnerability ke main branch untuk P11.
- Setelah rotasi password DB: sinkronkan `storage/security/credentials.local.json` dengan `.env` (`DB_USERNAME=trim_app`, `DB_PASSWORD` = field `app`), lalu `php artisan config:clear`. Akun DB baru wajib memenuhi `validate_password` (minimal 1 karakter khusus).

---

## 12. Preferensi user

- Deliverable dalam **Bahasa Indonesia**.
- Lebih suka **Markdown** dengan label platform eksplisit daripada PDF; PDF sering rusak/terpotong. Hanya buat PDF jika diminta.
- Setiap screenshot/evidence harus punya caption dan PIC (`Pengerja N`).
- Jangan copy-paste evidence dari sesi praktikum sebelumnya; ambil evidence baru sesuai sesi berjalan.
- Fokus pada **Latihan Tim** untuk M10, bukan Latihan Individu.
- Jangan mengarang hasil; tandai jelas mana yang sudah diverifikasi dan mana yang masih gap.

---

## 13. Next actions

- [x] Mitigasi M10 non-lab sudah dieksekusi (2026-12-12). Detail:
  `trim-backend/docs/m10-mitigasi/README.md`; evidence `before/` + `after/`.
- [ ] Perbaiki evidence M10 yang kurang (A1, A2, A8, A9) atau update panduan agar perintahnya menghasilkan bukti yang diminta.
- [ ] Sensor password pada screenshot `db:seed` (hal. 1).
- [x] Tambahkan `SHOW GRANTS root`, bukti 401/422 tanpa `Accept`, dan bukti login `trim_app`/`trim_reader`.
- [x] Perbaiki A8: SHA256 penuh, `.sql.json`, count tabel, backup via `trim_admin`.
- [ ] Samakan tanggal baseline (8 vs 9 Desember) dan tulis angka `audit_log` saat freeze.
- [x] Koreksi grant `trim_app` untuk `edukasi`, `password_reset_tokens`, `UPDATE users/pengurus/ubs`.
- [x] F-07: enkripsi `warga.no_hp` (cast `encrypted` + `no_hp_hash` HMAC; lookup login/registrasi/reset via hash; view tidak mengekspos ciphertext) - selesai 2026-12-12, evidence `after/10-f07-no-hp-encryption.txt`.
- [x] F-10: `component_validate_password` dipasang dari DLL resmi MySQL 8.4.3; policy MEDIUM, length 12; password lemah ditolak `ERROR 1819` - evidence `after/11-f10-password-policy.txt`.
  - Kompensasi aplikasi: register/reset sandi min 10 karakter + huruf kecil/besar/angka - evidence `after/09-password-policy.txt`.
  - Residual: kebijakan sandi aplikasi tidak dikendalikan MySQL; akun DB baru butuh minimal 1 karakter khusus karena `special_char_count=1`.
- [ ] Siapkan M11: dataset `kb_p11`, endpoint lab rentan, evidence vulnerable/attack, mitigasi, retest.
- [ ] Setelah P11: remediasi sisa F-06 (general_log/duplikasi PII `users.username`) sebelum publikasi.
- [ ] Sebelum merge/deploy: hapus/nonaktifkan route lab P11.
- [x] Audit alur 2026-12-14 (detail bagian 15): P0-1 sesi persisten, P0-2 timeout/401/503, P0-3 aksi tutup sesi & batal antrean, P1-1..P1-6, P2.
- [x] Migrasi `antrian` (`slot_mulai`, `slot_selesai`, `jenis_sampah`) diterapkan di `trimset`.
- [x] Build APK debug arm64 berhasil (JDK 21 + mirror + ruang disk).
- [ ] Commit perbaikan sesi 2026-12-14 (belum di-commit; jangan stage `AGENTS.md`/`pubspec.lock`, jangan `git add -A`).
- [ ] Disk C hampir penuh: pantau ruang bebas sebelum build berikutnya.

---

## 14. Catatan git

- Sebelum commit, cek `git status` dan jangan campur perubahan user yang tidak terkait.
- Jika mengubah file PHP, jalankan `vendor/bin/pint --dirty --format agent`.

---

## 15. Audit alur aplikasi 2026-12-14

Laporan lengkap: `trim-frontend/docs/analisis-alur-2026-12-14.md` (untracked). Semua perbaikan sudah diterapkan di working tree (belum di-commit).

| ID | Temuan | Perbaikan |
|---|---|---|
| P0-1 | Sesi hilang saat restart (token hanya in-memory) | `SessionStore` persisten + `restore()` sebelum `runApp`; rute awal per role |
| P0-2 | Tanpa timeout; error mentah; 401 tidak logout | `ApiClient._send`: timeout 15 dtk (408), `ClientException` → 503, 401 → `clear(markUnauthorized)` + redirect login |
| P0-3 | Jadwal basi + antrean menunggu terkunci | Auto-PATCH dihapus; aksi eksplisit Tutup sesi / Batalkan antrean |
| P1-1/P1-2 | Dua jalur pencairan berbeda; label "Setujui" menyesatkan | Helper `ajukanPencairan` bersama; label "Bayar & Selesaikan" + konfirmasi |
| P1-3 | Slot & jenis sampah diabaikan backend | Disimpan di `antrian` (migrasi + model + controller) |
| P1-4/P1-5 | Mutasi tersembunyi; jam pencairan fiktif | Tanpa auto-PATCH; `batas_pendaftaran` (hari H) dikirim |
| P1-6 | Filter bulan Rekap Kas tidak memengaruhi backend | Kirim `periode_awal`/`periode_akhir` ke `/rekap/kas` |
| P2 | Port tidak konsisten, RT/RW hardcode, error ditelan | Port 3000 diselaraskan, RT/RW dari profil, error store disimpan |

**Uji ulang backend (seed segar):** 401 tanpa token (bukan 500), token palsu 401, login salah 422, throttle 429, slot/jenis tersimpan, tutup sesi saat antrean menunggu 422, batalkan antrean 200, rekap per bulan berbeda (Des vs Nov), pencairan 201, bayar → `selesai` + `tanggal_pencairan`.
**Flutter:** `flutter analyze` 0 error/warning, `flutter test` 6/6, `flutter build web --release` berhasil.

**Sisa gap:** build APK butuh JDK 21 + mirror + ruang disk (lihat bagian 10); tutup sesi sebelum jadwal berakhir tetap ditolak backend (aturan bisnis, pesan ditampilkan UI).
