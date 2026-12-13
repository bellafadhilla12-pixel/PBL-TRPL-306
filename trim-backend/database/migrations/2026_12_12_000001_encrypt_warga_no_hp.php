<?php

use App\Support\PiiHasher;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * F-07: enkripsi at-rest PII `warga.no_hp` (nomor WhatsApp).
 *
 * Ciphertext Laravel memakai IV acak sehingga tidak bisa dipakai untuk
 * WHERE/UNIQUE. Karena itu:
 * - `no_hp` diubah menjadi TEXT dan dienkripsi (cast `encrypted`).
 * - `no_hp_hash` ditambahkan sebagai blind index HMAC-SHA256 deterministik
 *   untuk lookup login/registrasi/reset dan constraint UNIQUE.
 *
 * Jalankan sebagai trim_admin (butuh DDL), bukan trim_app.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('warga', function (Blueprint $table): void {
            $table->dropUnique('no_hp');
        });

        Schema::table('warga', function (Blueprint $table): void {
            $table->char('no_hp_hash', 64)->nullable()->after('no_hp');
            // Ciphertext jauh lebih panjang dari varchar(20).
            $table->text('no_hp')->nullable(false)->change();
        });

        DB::table('warga')
            ->select('id_warga', 'no_hp')
            ->orderBy('id_warga')
            ->each(function (object $row): void {
                $value = (string) $row->no_hp;

                if ($value === '') {
                    return;
                }

                $encrypted = $this->isEncrypted($value)
                    ? $value
                    : Crypt::encryptString($value);

                $plain = $this->isEncrypted($value)
                    ? Crypt::decryptString($value)
                    : $value;

                DB::table('warga')
                    ->where('id_warga', $row->id_warga)
                    ->update([
                        'no_hp' => $encrypted,
                        'no_hp_hash' => PiiHasher::phone($plain),
                    ]);
            });

        Schema::table('warga', function (Blueprint $table): void {
            $table->unique('no_hp_hash', 'warga_no_hp_hash_unique');
        });
    }

    public function down(): void
    {
        Schema::table('warga', function (Blueprint $table): void {
            $table->dropUnique('warga_no_hp_hash_unique');
        });

        DB::table('warga')
            ->select('id_warga', 'no_hp')
            ->orderBy('id_warga')
            ->each(function (object $row): void {
                $value = (string) $row->no_hp;

                if ($value === '' || ! $this->isEncrypted($value)) {
                    return;
                }

                DB::table('warga')
                    ->where('id_warga', $row->id_warga)
                    ->update(['no_hp' => Crypt::decryptString($value)]);
            });

        Schema::table('warga', function (Blueprint $table): void {
            $table->string('no_hp', 20)->nullable(false)->change();
            $table->dropColumn('no_hp_hash');
        });

        Schema::table('warga', function (Blueprint $table): void {
            $table->unique('no_hp');
        });
    }

    private function isEncrypted(string $value): bool
    {
        try {
            Crypt::decryptString($value);

            return true;
        } catch (Throwable) {
            return false;
        }
    }
};
