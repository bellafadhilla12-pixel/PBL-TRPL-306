<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Nomor WhatsApp pengurus dan UBS disimpan pada tabel role masing-masing
     * agar konsisten dengan warga.no_hp. Nomor hanya dipakai sebagai tujuan
     * OTP dan tautan reset sandi, bukan untuk login.
     */
    public function up(): void
    {
        Schema::table('pengurus', function (Blueprint $table) {
            $table->string('no_hp', 20)->nullable()->after('nama');
            $table->timestamp('whatsapp_verified_at')->nullable()->after('no_hp');
        });

        Schema::table('ubs', function (Blueprint $table) {
            $table->string('no_hp', 20)->nullable()->after('nama');
            $table->timestamp('whatsapp_verified_at')->nullable()->after('no_hp');
        });
    }

    public function down(): void
    {
        Schema::table('pengurus', function (Blueprint $table) {
            $table->dropColumn(['no_hp', 'whatsapp_verified_at']);
        });

        Schema::table('ubs', function (Blueprint $table) {
            $table->dropColumn(['no_hp', 'whatsapp_verified_at']);
        });
    }
};
