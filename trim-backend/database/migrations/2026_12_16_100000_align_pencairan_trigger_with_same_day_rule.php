<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Selaraskan trigger pencairan dengan aturan API:
     * pengajuan hanya pada hari pelaksanaan (hari H), minimal Rp1.000, dan
     * pembayaran (disetujui/selesai) juga baru dibuka pada hari H.
     *
     * Sebelumnya trigger insert memakai `batas_pendaftaran` (semantik H-2),
     * sehingga INSERT langsung ke database masih lolos pada hari sebelumnya,
     * dan UPDATE ke `disetujui` tidak dibatasi tanggal sama sekali.
     */
    public function up(): void
    {
        if (DB::getDriverName() !== 'mysql') {
            return;
        }

        $this->pasangTrigger('before_pencairan_insert', $this->insertSql(hariH: true));
        $this->pasangTrigger('before_pencairan_update', $this->updateSql(hariH: true));
    }

    public function down(): void
    {
        if (DB::getDriverName() !== 'mysql') {
            return;
        }

        $this->pasangTrigger('before_pencairan_insert', $this->insertSql(hariH: false));
        $this->pasangTrigger('before_pencairan_update', $this->updateSql(hariH: false));
    }

    /**
     * Ganti trigger tanpa kehilangan trigger lama bila CREATE ditolak server.
     *
     * MySQL dengan binary logging menolak CREATE TRIGGER dari user tanpa
     * privilege SUPER (error 1419). Karena itu definisi baru dicoba dulu
     * dengan nama sementara; trigger lama baru dihapus setelah percobaan itu
     * berhasil.
     */
    private function pasangTrigger(string $nama, string $definisi): void
    {
        $percobaan = $nama.'_probe';

        DB::unprepared('DROP TRIGGER IF EXISTS `'.$percobaan.'`');
        DB::unprepared(str_replace('__NAMA__', $percobaan, $definisi));
        DB::unprepared('DROP TRIGGER IF EXISTS `'.$percobaan.'`');

        DB::unprepared('DROP TRIGGER IF EXISTS `'.$nama.'`');
        DB::unprepared(str_replace('__NAMA__', $nama, $definisi));
    }

    private function insertSql(bool $hariH): string
    {
        $cekHari = $hariH
            ? <<<'SQL'
  IF v_tanggal IS NULL OR CURDATE() <> v_tanggal THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengajuan pencairan hanya dibuka pada hari pelaksanaan';
  END IF;

  IF NEW.`jumlah` < 1000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nominal pencairan minimal Rp 1.000';
  END IF;
SQL
            : <<<'SQL'
  IF CURDATE() > v_batas THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pendaftaran pencairan sudah ditutup';
  END IF;
SQL;

        $sumberTanggal = $hariH
            ? '  SELECT `kuota`, `status`, `tanggal_pencairan` INTO v_kuota, v_status, v_tanggal'
            : '  SELECT `kuota`, `status`, `batas_pendaftaran` INTO v_kuota, v_status, v_batas';

        $deklarasi = $hariH
            ? '  DECLARE v_tanggal DATE;'
            : '  DECLARE v_batas   DATE;';

        return <<<SQL
CREATE TRIGGER `__NAMA__` BEFORE INSERT ON `pencairan` FOR EACH ROW BEGIN
  DECLARE v_ver     VARCHAR(20);
  DECLARE v_kuota   INT;
  DECLARE v_status  VARCHAR(20);
{$deklarasi}
  DECLARE v_terisi  INT;
  DECLARE v_saldo   DECIMAL(12,2);
  DECLARE v_pending DECIMAL(12,2);

  SELECT `status_verifikasi` INTO v_ver FROM `warga` WHERE `id_warga` = NEW.`id_warga`;
  IF v_ver IS NULL OR v_ver <> 'terverifikasi' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Warga belum terverifikasi';
  END IF;

{$sumberTanggal}
    FROM `jadwal_pencairan` WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan` FOR UPDATE;
  IF v_status IS NULL OR v_status <> 'aktif' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jadwal pencairan tidak aktif';
  END IF;
{$cekHari}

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
SQL;
    }

    private function updateSql(bool $hariH): string
    {
        $deklarasi = $hariH ? '  DECLARE v_tanggal DATE;'.PHP_EOL : '';

        $cekPembayaran = $hariH
            ? <<<'SQL'
  IF NEW.`status` IN ('disetujui','selesai') AND OLD.`status` <> NEW.`status` THEN
    SELECT `tanggal_pencairan` INTO v_tanggal
      FROM `jadwal_pencairan` WHERE `id_jadwal_pencairan` = NEW.`id_jadwal_pencairan`;
    IF v_tanggal IS NULL OR CURDATE() < v_tanggal THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pembayaran pencairan baru dibuka pada hari pelaksanaan';
    END IF;
  END IF;

SQL
            : '';

        return <<<SQL
CREATE TRIGGER `__NAMA__` BEFORE UPDATE ON `pencairan` FOR EACH ROW BEGIN
{$deklarasi}  IF NEW.`id_warga` <> OLD.`id_warga` OR NEW.`jumlah` <> OLD.`jumlah`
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

{$cekPembayaran}  IF NEW.`status` = 'selesai' AND OLD.`status` <> 'selesai' THEN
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
SQL;
    }
};
