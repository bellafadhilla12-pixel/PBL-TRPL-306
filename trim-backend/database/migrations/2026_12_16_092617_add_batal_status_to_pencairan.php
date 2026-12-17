<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::getDriverName() !== 'mysql') {
            return;
        }
        DB::statement("ALTER TABLE pencairan MODIFY status ENUM('diajukan','disetujui','selesai','ditolak','batal') DEFAULT 'diajukan'");
        DB::unprepared('DROP TRIGGER IF EXISTS before_pencairan_insert');
        DB::unprepared(<<<'SQL'
CREATE TRIGGER `before_pencairan_insert` BEFORE INSERT ON `pencairan` FOR EACH ROW BEGIN
  DECLARE v_ver     VARCHAR(20);
  DECLARE v_kuota   INT;
  DECLARE v_status  VARCHAR(20);
  DECLARE v_batas   DATE;
  DECLARE v_terisi  INT;
  DECLARE v_saldo   DECIMAL(12,2);
  DECLARE v_pending DECIMAL(12,2);

  SELECT `status_verifikasi` INTO v_ver FROM `warga` WHERE `id_warga` = NEW.`id_warga`;
  IF v_ver IS NULL OR v_ver <> 'terverifikasi' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Warga belum terverifikasi';
  END IF;

  SELECT `kuota`, `status`, `batas_pendaftaran` INTO v_kuota, v_status, v_batas
    FROM `jadwal_pencairan` WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan` FOR UPDATE;
  IF v_status IS NULL OR v_status <> 'aktif' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jadwal pencairan tidak aktif';
  END IF;
  IF CURDATE() > v_batas THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pendaftaran pencairan sudah ditutup';
  END IF;

  SELECT COUNT(*) INTO v_terisi FROM `pencairan`
   WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan` AND `status` NOT IN ('ditolak','batal');
  IF v_terisi >= v_kuota THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kuota pencairan sudah penuh';
  END IF;

  SELECT `saldo_terakhir` INTO v_saldo FROM `saldo` WHERE `id_warga` = NEW.`id_warga` FOR UPDATE;
  SELECT COALESCE(SUM(`jumlah`),0) INTO v_pending FROM `pencairan`
   WHERE `id_warga` = NEW.`id_warga` AND `status` IN ('diajukan','disetujui');
  IF v_saldo IS NULL OR NEW.`jumlah` > v_saldo - v_pending THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo tidak mencukupi';
  END IF;

  SET NEW.`status` = 'diajukan';
  SET NEW.`tanggal_pencairan` = NULL;
END
SQL);
        DB::unprepared('DROP TRIGGER IF EXISTS before_pencairan_update');
        DB::unprepared(<<<'SQL'
CREATE TRIGGER `before_pencairan_update` BEFORE UPDATE ON `pencairan` FOR EACH ROW BEGIN
  IF NEW.`id_warga` <> OLD.`id_warga` OR NEW.`jumlah` <> OLD.`jumlah`
     OR NEW.`id_jadwal_pencairan` <> OLD.`id_jadwal_pencairan` THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Warga, jumlah, dan jadwal pencairan tidak dapat diubah';
  END IF;

  IF OLD.`status` IN ('selesai','ditolak','batal') AND NEW.`status` <> OLD.`status` THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencairan sudah final';
  END IF;

  IF NEW.`status` = 'diajukan' AND OLD.`status` <> 'diajukan' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status tidak dapat dikembalikan ke diajukan';
  END IF;

  IF NEW.`status` IN ('disetujui','selesai','ditolak') AND NEW.`id_pengurus` IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengurus pemroses wajib diisi';
  END IF;

  IF NEW.`status` = 'selesai' AND OLD.`status` <> 'selesai' THEN
    IF OLD.`status` <> 'disetujui' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencairan harus disetujui terlebih dahulu';
    END IF;
    UPDATE `saldo` SET `saldo_terakhir` = `saldo_terakhir` - NEW.`jumlah`
     WHERE `id_warga` = NEW.`id_warga` AND `saldo_terakhir` >= NEW.`jumlah`;
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo tidak mencukupi';
    END IF;
    SET NEW.`tanggal_pencairan` = NOW();
  END IF;
END
SQL);
    }

    public function down(): void
    {
        if (DB::getDriverName() !== 'mysql') {
            return;
        }
        if (DB::table('pencairan')->where('status', 'batal')->exists()) {
            throw new RuntimeException('Rollback akan menghilangkan riwayat pembatalan.');
        }
        DB::unprepared('DROP TRIGGER IF EXISTS before_pencairan_insert');
        DB::unprepared(<<<'SQL'
CREATE TRIGGER `before_pencairan_insert` BEFORE INSERT ON `pencairan` FOR EACH ROW BEGIN
  DECLARE v_ver     VARCHAR(20);
  DECLARE v_kuota   INT;
  DECLARE v_status  VARCHAR(20);
  DECLARE v_batas   DATE;
  DECLARE v_terisi  INT;
  DECLARE v_saldo   DECIMAL(12,2);
  DECLARE v_pending DECIMAL(12,2);

  SELECT `status_verifikasi` INTO v_ver FROM `warga` WHERE `id_warga` = NEW.`id_warga`;
  IF v_ver IS NULL OR v_ver <> 'terverifikasi' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Warga belum terverifikasi';
  END IF;

  SELECT `kuota`, `status`, `batas_pendaftaran` INTO v_kuota, v_status, v_batas
    FROM `jadwal_pencairan` WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan` FOR UPDATE;
  IF v_status IS NULL OR v_status <> 'aktif' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jadwal pencairan tidak aktif';
  END IF;
  IF CURDATE() > v_batas THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pendaftaran pencairan sudah ditutup';
  END IF;

  SELECT COUNT(*) INTO v_terisi FROM `pencairan`
   WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan` AND `status` <> 'ditolak';
  IF v_terisi >= v_kuota THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kuota pencairan sudah penuh';
  END IF;

  SELECT `saldo_terakhir` INTO v_saldo FROM `saldo` WHERE `id_warga` = NEW.`id_warga` FOR UPDATE;
  SELECT COALESCE(SUM(`jumlah`),0) INTO v_pending FROM `pencairan`
   WHERE `id_warga` = NEW.`id_warga` AND `status` IN ('diajukan','disetujui');
  IF v_saldo IS NULL OR NEW.`jumlah` > v_saldo - v_pending THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo tidak mencukupi';
  END IF;

  SET NEW.`status` = 'diajukan';
  SET NEW.`tanggal_pencairan` = NULL;
END
SQL);
        DB::unprepared('DROP TRIGGER IF EXISTS before_pencairan_update');
        DB::unprepared(<<<'SQL'
CREATE TRIGGER `before_pencairan_update` BEFORE UPDATE ON `pencairan` FOR EACH ROW BEGIN
  IF NEW.`id_warga` <> OLD.`id_warga` OR NEW.`jumlah` <> OLD.`jumlah`
     OR NEW.`id_jadwal_pencairan` <> OLD.`id_jadwal_pencairan` THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Warga, jumlah, dan jadwal pencairan tidak dapat diubah';
  END IF;

  IF OLD.`status` IN ('selesai','ditolak') AND NEW.`status` <> OLD.`status` THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencairan sudah final';
  END IF;

  IF NEW.`status` = 'diajukan' AND OLD.`status` <> 'diajukan' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status tidak dapat dikembalikan ke diajukan';
  END IF;

  IF NEW.`status` IN ('disetujui','selesai','ditolak') AND NEW.`id_pengurus` IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengurus pemroses wajib diisi';
  END IF;

  IF NEW.`status` = 'selesai' AND OLD.`status` <> 'selesai' THEN
    IF OLD.`status` <> 'disetujui' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencairan harus disetujui terlebih dahulu';
    END IF;
    UPDATE `saldo` SET `saldo_terakhir` = `saldo_terakhir` - NEW.`jumlah`
     WHERE `id_warga` = NEW.`id_warga` AND `saldo_terakhir` >= NEW.`jumlah`;
    IF ROW_COUNT() = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo tidak mencukupi';
    END IF;
    SET NEW.`tanggal_pencairan` = NOW();
  END IF;
END
SQL);
        DB::statement("ALTER TABLE pencairan MODIFY status ENUM('diajukan','disetujui','selesai','ditolak') DEFAULT 'diajukan'");
    }
};
