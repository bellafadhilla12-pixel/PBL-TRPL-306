-- =====================================================================
-- 08_hardening.sql  (OPSIONAL / MANUAL)
-- Jalankan hanya setelah backup dan dengan persetujuan DBA.
-- Beberapa perubahan bersifat environment-wide dan dapat memengaruhi
-- aplikasi lain di Laragon.
--
-- STATUS IMPLEMENTASI M10 (2026-12-12):
-- - bind-address=127.0.0.1 sudah diterapkan di my.ini Laragon.
-- - Password root/trim_admin/trim_app/trim_reader sudah dirotasi dan
--   disimpan di storage/security/credentials.local.json (gitignored).
-- - validate_password SUDAH TERPASANG (2026-12-12): DLL
--   component_validate_password.dll disalin dari arsip resmi MySQL 8.4.3
--   ke lib/plugin, lalu INSTALL COMPONENT. Policy MEDIUM, length 12,
--   berlaku untuk CREATE/ALTER USER berikutnya.
-- =====================================================================

-- 1) Password root yang kuat.
--    Peringatan: ini dapat memutus phpMyAdmin/Laragon/script lain yang
--    masih memakai root tanpa password. Perbarui konfigurasi terkait.
-- ALTER USER 'root'@'localhost' IDENTIFIED BY '<GANTI_PASSWORD_KUAT>';

-- 2) Kebijakan password (SUDAH AKTIF di environment ini).
--    Jalankan sebagai root. Komponen dibutuhkan di plugin_dir.
-- INSTALL COMPONENT 'file://component_validate_password';
-- SET PERSIST validate_password.policy = 'MEDIUM';
-- SET PERSIST validate_password.length = 12;

-- 3) Batasi plugin autentikasi (opsional; sesuaikan dengan client lama).
-- SET GLOBAL authentication_policy = 'caching_sha2_password';

-- 4) Wajib TLS (hanya untuk produksi yang semua koneksinya TLS).
-- SET GLOBAL require_secure_transport = ON;

-- Catatan: bind-address, skip-name-resolve, secure-file-priv, dan
-- require_secure_transport memerlukan restart MySQL. Lihat
-- 08_my.ini.example.
