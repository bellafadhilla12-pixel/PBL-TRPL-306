<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Konfirmasi warga sudah bergabung ke grup WhatsApp resmi.
     * WhatsApp tidak menyediakan API untuk memverifikasi keanggotaan
     * grup, jadi status ini dicatat dari konfirmasi warga.
     */
    public function up(): void
    {
        Schema::table('warga', function (Blueprint $table) {
            $table->timestamp('whatsapp_group_joined_at')->nullable()->after('status_verifikasi');
        });
    }

    public function down(): void
    {
        Schema::table('warga', function (Blueprint $table) {
            $table->dropColumn('whatsapp_group_joined_at');
        });
    }
};
