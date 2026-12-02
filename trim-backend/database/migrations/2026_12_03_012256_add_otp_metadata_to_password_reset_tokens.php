<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Satu tabel OTP untuk reset password dan perubahan nomor WhatsApp.
     * Kode tetap disimpan sebagai hash; kolom purpose/destination
     * membedakan konteks dan nomor tujuan verifikasi.
     */
    public function up(): void
    {
        Schema::table('password_reset_tokens', function (Blueprint $table) {
            $table->string('purpose', 30)->default('reset_password')->after('id_user');
            $table->string('destination', 20)->nullable()->after('purpose');
            $table->unsignedTinyInteger('attempts')->default(0)->after('destination');
            $table->timestamp('last_attempt_at')->nullable()->after('attempts');

            $table->index(['id_user', 'purpose'], 'prt_user_purpose_index');
        });
    }

    public function down(): void
    {
        Schema::table('password_reset_tokens', function (Blueprint $table) {
            $table->dropIndex('prt_user_purpose_index');
            $table->dropColumn([
                'purpose',
                'destination',
                'attempts',
                'last_attempt_at',
            ]);
        });
    }
};
