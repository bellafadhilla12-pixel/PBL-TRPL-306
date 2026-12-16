<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Perbaikan data: `pencairan.catatan` sempat diisi plaintext oleh
     * query-builder update (melewati cast `encrypted`) ketika jadwal
     * pencairan dibatalkan. Baris seperti itu membuat GET /api/pencairan
     * gagal dengan DecryptException. Enkripsi ulang nilai yang belum
     * terenkripsi.
     */
    public function up(): void
    {
        DB::table('pencairan')
            ->select('id_pencairan', 'catatan')
            ->orderBy('id_pencairan')
            ->each(function (object $row): void {
                $value = $row->catatan;

                if ($value === null || $value === '' || $this->isEncrypted($value)) {
                    return;
                }

                DB::table('pencairan')
                    ->where('id_pencairan', $row->id_pencairan)
                    ->update(['catatan' => Crypt::encryptString($value)]);
            });
    }

    public function down(): void
    {
        // Perbaikan data tidak dibalik: plaintext tidak boleh dikembalikan.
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
