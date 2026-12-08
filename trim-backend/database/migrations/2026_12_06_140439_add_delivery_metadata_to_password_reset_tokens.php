<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Jejak pengiriman OTP melalui gateway WhatsApp agar kegagalan
     * (nomor tidak aktif, token salah, gateway down) bisa ditelusuri.
     */
    public function up(): void
    {
        Schema::table('password_reset_tokens', function (Blueprint $table) {
            $table->timestamp('sent_at')->nullable()->after('last_attempt_at');
            $table->string('delivery_status', 20)->nullable()->after('sent_at');
            $table->text('delivery_error')->nullable()->after('delivery_status');
            $table->string('provider_message_id', 100)->nullable()->after('delivery_error');
        });
    }

    public function down(): void
    {
        Schema::table('password_reset_tokens', function (Blueprint $table) {
            $table->dropColumn([
                'sent_at',
                'delivery_status',
                'delivery_error',
                'provider_message_id',
            ]);
        });
    }
};
