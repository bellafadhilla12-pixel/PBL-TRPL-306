<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * OTP 6 digit untuk reset password dan perubahan nomor WhatsApp.
 *
 * Pengiriman pesan ke WhatsApp sengaja tidak ditangani di sini agar
 * gateway eksternal dapat dipasang terpisah. Pada environment
 * local/testing kode dikembalikan sebagai dev_code oleh controller.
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
    public function issue(User $user, string $purpose, ?string $destination = null): string
    {
        $code = (string) random_int(100000, 999999);

        DB::transaction(function () use ($user, $purpose, $destination, $code): void {
            DB::table('password_reset_tokens')
                ->where('id_user', $user->id_user)
                ->where('purpose', $purpose)
                ->whereNull('used_at')
                ->update(['used_at' => now()]);

            DB::table('password_reset_tokens')->insert([
                'id_user' => $user->id_user,
                'purpose' => $purpose,
                'destination' => $destination,
                'token' => Hash::make($code),
                'attempts' => 0,
                'created_at' => now(),
                'expires_at' => now()->addMinutes(self::EXPIRY_MINUTES),
            ]);
        });

        return $code;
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
