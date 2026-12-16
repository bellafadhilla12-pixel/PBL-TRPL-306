<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::table('jadwal_pencairan')
            ->where('status', 'aktif')
            ->whereColumn('batas_pendaftaran', '<', 'tanggal_pencairan')
            ->update(['batas_pendaftaran' => DB::raw('tanggal_pencairan')]);
    }

    public function down(): void
    {
        // Batas lama tidak dapat dipulihkan tanpa cadangan data.
    }
};
