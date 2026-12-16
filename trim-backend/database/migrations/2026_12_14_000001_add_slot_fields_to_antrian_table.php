<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('antrian', function (Blueprint $table) {
            // Parkir pilihan slot & jenis sampah dari aplikasi warga agar tidak
            // hilang (sebelumnya dikirim frontend tapi diabaikan backend).
            $table->string('slot_mulai', 8)->nullable()->after('no_antrian');
            $table->string('slot_selesai', 8)->nullable()->after('slot_mulai');
            $table->json('jenis_sampah')->nullable()->after('slot_selesai');
        });
    }

    public function down(): void
    {
        Schema::table('antrian', function (Blueprint $table) {
            $table->dropColumn(['slot_mulai', 'slot_selesai', 'jenis_sampah']);
        });
    }
};
