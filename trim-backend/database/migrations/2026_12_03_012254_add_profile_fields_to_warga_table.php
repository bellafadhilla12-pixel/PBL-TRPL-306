<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Data domisili terstruktur agar profil warga tidak lagi bergantung
     * pada satu string alamat. `alamat` tetap dipertahankan sebagai
     * snapshot tampilan dan tetap terenkripsi.
     */
    public function up(): void
    {
        Schema::table('warga', function (Blueprint $table) {
            $table->string('blok', 10)->nullable()->after('alamat');
            $table->string('nomor_rumah', 10)->nullable()->after('blok');
            $table->string('rt', 5)->nullable()->after('nomor_rumah');
            $table->string('rw', 5)->nullable()->after('rt');
            $table->string('kelurahan', 100)->nullable()->after('rw');
            $table->string('kecamatan', 100)->nullable()->after('kelurahan');
            $table->string('kota', 100)->nullable()->after('kecamatan');
            $table->string('status_tempat_tinggal', 50)->nullable()->after('kota');
            $table->text('keterangan_tempat_tinggal')->nullable()->after('status_tempat_tinggal');
            $table->text('detail_tempat_tinggal')->nullable()->after('keterangan_tempat_tinggal');
            $table->date('tanggal_gabung')->nullable()->after('detail_tempat_tinggal');
        });

        $this->backfill();
    }

    public function down(): void
    {
        Schema::table('warga', function (Blueprint $table) {
            $table->dropColumn([
                'blok',
                'nomor_rumah',
                'rt',
                'rw',
                'kelurahan',
                'kecamatan',
                'kota',
                'status_tempat_tinggal',
                'keterangan_tempat_tinggal',
                'detail_tempat_tinggal',
                'tanggal_gabung',
            ]);
        });
    }

    /**
     * Pecah alamat lama menjadi kolom terstruktur. Nilai alamat masih
     * berupa ciphertext Laravel, sehingga didekripsi lebih dulu.
     */
    private function backfill(): void
    {
        DB::table('warga')
            ->select('id_warga', 'alamat')
            ->orderBy('id_warga')
            ->each(function (object $row): void {
                $alamat = $this->decrypt((string) $row->alamat);

                $update = [
                    'blok' => $this->match('/Blok\s+([A-Za-z0-9]+)/i', $alamat),
                    'nomor_rumah' => $this->match('/No\.?\s*(\d+[A-Za-z]?)/i', $alamat),
                    'rt' => $this->match('/RT\s*\.?\s*(\d+)/i', $alamat),
                    'rw' => $this->match('/RW\s*\.?\s*(\d+)/i', $alamat),
                    'kelurahan' => 'Baloi Permai',
                    'kecamatan' => 'Batam Kota',
                    'kota' => 'Batam',
                    'tanggal_gabung' => $this->tanggalGabung((int) $row->id_warga),
                ];

                DB::table('warga')
                    ->where('id_warga', $row->id_warga)
                    ->update(array_filter(
                        $update,
                        fn ($value) => $value !== null && $value !== '',
                    ));
            });
    }

    private function decrypt(string $value): string
    {
        try {
            return Crypt::decryptString($value);
        } catch (Throwable) {
            return $value;
        }
    }

    private function match(string $pattern, string $subject): ?string
    {
        return preg_match($pattern, $subject, $matches) === 1
            ? trim($matches[1])
            : null;
    }

    /**
     * Tanggal gabung warga diambil dari transaksi penimbangan pertama.
     * Bila belum pernah menimbang, gunakan tanggal migrasi agar statistik
     * "lama gabung" tidak menampilkan nilai palsu.
     */
    private function tanggalGabung(int $idWarga): string
    {
        $tanggal = DB::table('transaksi_penimbangan as t')
            ->join('antrian as a', 'a.id_antrian', '=', 't.id_antrian')
            ->where('a.id_warga', $idWarga)
            ->min('t.tanggal_transaksi');

        return $tanggal ? (string) $tanggal : now()->toDateString();
    }
};
