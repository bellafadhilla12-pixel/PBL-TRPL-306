<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * OTP 6 digit untuk reset password dan perubahan nomor WhatsApp.
 *
 * Pengiriman pesan ditangani App\Services\WhatsApp\WhatsAppGateway agar
 * vendor gateway dapat diganti tanpa mengubah aturan OTP. Pada
 * environment local/testing kode dikembalikan sebagai dev_code oleh
 * controller.
 */
class OtpService
{
    public const PURPOSE_RESET_PASSWORD = 'reset_password';

    public const PURPOSE_CHANGE_PHONE = 'change_phone';

    public const EXPIRY_MINUTES = 10;

    public const MAX_ATTEMPTS = 5;

    /**
     * Buat kode baru dan batalkan kode lama yang belum terpakai.
     */
    public function issue(User $user, string $purpose, ?string $destination = null): OtpIssued
    {
        $code = (string) random_int(100000, 999999);

        $idToken = DB::transaction(function () use ($user, $purpose, $destination, $code): int {
            DB::table('password_reset_tokens')
                ->where('id_user', $user->id_user)
                ->where('purpose', $purpose)
                ->whereNull('used_at')
                ->update(['used_at' => now()]);

            return (int) DB::table('password_reset_tokens')->insertGetId([
                'id_user' => $user->id_user,
                'purpose' => $purpose,
                'destination' => $destination,
                'token' => Hash::make($code),
                'attempts' => 0,
                'created_at' => now(),
                'expires_at' => now()->addMinutes(self::EXPIRY_MINUTES),
            ]);
        });

        return new OtpIssued($code, $idToken);
    }

    /**
     * Catat hasil pengiriman pada baris OTP yang sama.
     */
    public function recordDelivery(
        int $idToken,
        bool $sent,
        ?string $messageId = null,
        ?string $error = null,
        bool $simulated = false,
    ): void {
        DB::table('password_reset_tokens')
            ->where('id_token', $idToken)
            ->update([
                'sent_at' => $sent ? now() : null,
                'delivery_status' => $simulated
                    ? 'simulated'
                    : ($sent ? 'sent' : 'failed'),
                'delivery_error' => $error,
                'provider_message_id' => $messageId,
            ]);
    }

    /**
     * Isi pesan WhatsApp untuk kode OTP.
     */
    public static function message(string $purpose, string $code): string
    {
        $aksi = $purpose === self::PURPOSE_CHANGE_PHONE
            ? 'perubahan nomor WhatsApp'
            : 'reset kata sandi';

        return 'Kode OTP TRIM untuk '.$aksi.': '.$code
            .'. Berlaku '.self::EXPIRY_MINUTES
            .' menit. Jangan bagikan kode ini kepada siapa pun.';
    }

    /**
     * Validasi kode. Kesalahan kode menambah counter percobaan agar
     * kode tidak dapat ditebak tanpa batas.
     */
    public function verify(
        User $user,
        string $purpose,
        string $code,
        ?string $destination = null,
    ): object {
        $token = DB::table('password_reset_tokens')
            ->where('id_user', $user->id_user)
            ->where('purpose', $purpose)
            ->when($destination !== null, fn ($q) => $q->where('destination', $destination))
            ->whereNull('used_at')
            ->where('expires_at', '>', now())
            ->orderByDesc('id_token')
            ->first();

        if (! $token) {
            throw ValidationException::withMessages([
                'code' => ['Kode OTP salah atau sudah kedaluwarsa.'],
            ]);
        }

        if ((int) $token->attempts >= self::MAX_ATTEMPTS) {
            throw ValidationException::withMessages([
                'code' => ['Terlalu banyak percobaan. Minta kode baru.'],
            ]);
        }

        if (! Hash::check($code, $token->token)) {
            DB::table('password_reset_tokens')
                ->where('id_token', $token->id_token)
                ->update([
                    'attempts' => (int) $token->attempts + 1,
                    'last_attempt_at' => now(),
                ]);

            throw ValidationException::withMessages([
                'code' => ['Kode OTP salah atau sudah kedaluwarsa.'],
            ]);
        }

        return $token;
    }

    public function consume(int $idToken): void
    {
        DB::table('password_reset_tokens')
            ->where('id_token', $idToken)
            ->update(['used_at' => now()]);
    }
}
