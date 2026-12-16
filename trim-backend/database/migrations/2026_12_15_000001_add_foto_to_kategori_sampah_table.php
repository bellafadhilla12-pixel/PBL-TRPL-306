<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Foto katalog (jalur relatif ke disk public) untuk setiap kategori sampah.
     */
    public function up(): void
    {
        Schema::table('kategori_sampah', function (Blueprint $table): void {
            $table->string('foto', 255)->nullable()->after('deskripsi');
        });
    }

    public function down(): void
    {
        Schema::table('kategori_sampah', function (Blueprint $table): void {
            $table->dropColumn('foto');
        });
    }
};
