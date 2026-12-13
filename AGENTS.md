# AGENTS.md — PBL-TRPL-306 (TRIM)

> **Handoff sesi + konteks proyek.**
> Untuk aturan Laravel/PHP, tetap baca `trim-backend/AGENTS.md` (Laravel Boost guidelines).
> File ini tidak menggantikan aturan tersebut; file ini menjelaskan konteks, keputusan, dan pekerjaan yang sedang berjalan.

---

## 1. Ringkasan proyek

- **Proyek:** TRIM (sistem bank sampah) untuk PBL-TRPL-306.
- **Stack:** Laravel REST API + Flutter.
- **Database utama:** MySQL `trimset`.
- **Fokus sesi ini:** Praktikum Minggu 10 (Latihan Tim — Vulnerability Assessment & Risk Register) dan persiapan Minggu 11 (Injection & Mitigasi).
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
| API lokal | `http://127.0.0.1:8010` |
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

### Fakta yang sudah diverifikasi langsung

- `root@localhost` memang punya ALL PRIVILEGES + GRANT OPTION.
- `trim_admin`, `trim_app`, `trim_reader` masih bisa login dengan password plaintext dari `trimset_final.sql`.
- **`trim_app` tidak bisa `SELECT` tabel `edukasi`** (`ERROR 1142`), padahal API punya `POST/PATCH/DELETE /api/edukasi`. Klaim panduan “`trim_app` sesuai CRUD aplikasi” **tidak akurat**. Ini bisa dimasukkan ke F-01 atau finding baru.
- `staff_viewer` punya `SELECT` ke `db_latihan_sec.transactions` dan `v_user_public`.
- `bind_address=*`, `require_secure_transport=0`, `general_log=OFF`, `validate_password` kosong.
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
- **P11 bukan sesi mitigasi seluruh F-01…F-10.** P11 hanya membahas injection + least privilege. F-02…F-10 tetap harus dijadwalkan terpisah.
- Mitigasi M10 **tidak harus selesai sebelum P11**, tetapi harus sebelum publikasi/merge/deployment.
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
powershell -ExecutionPolicy Bypass -File .\scripts\migrate.ps1 --force   # migrasi sebagai trim_admin
php artisan serve --host=127.0.0.1 --port=8010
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

Backup/restore (password dibaca otomatis dari `storage/security/credentials.local.json`):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\backup.ps1
$b = (Get-ChildItem .\storage\backups\trimset_*.sql | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
powershell -ExecutionPolicy Bypass -File .\scripts\restore.ps1 -BackupFile $b -TargetDatabase trimset_restore_test
```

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
- [x] F-10: `component_validate_password` dipasang dari DLL resmi MySQL 8.4.3; policy MEDIUM, length 12; password lemah ditolak - evidence `after/11-f10-password-policy.txt`.
- [ ] Siapkan M11: dataset `kb_p11`, endpoint lab rentan, evidence vulnerable/attack, mitigasi, retest.
- [ ] Setelah P11: remediasi sisa F-06 (general_log/duplikasi PII `users.username`) sebelum publikasi.
- [ ] Sebelum merge/deploy: hapus/nonaktifkan route lab P11.

---

## 14. Catatan git

- Sebelum commit, cek `git status` dan jangan campur perubahan user yang tidak terkait.
- Jika mengubah file PHP, jalankan `vendor/bin/pint --dirty --format agent`.
