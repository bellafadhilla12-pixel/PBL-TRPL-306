<?php

namespace App\Services;

use App\Models\User;
use App\Services\WhatsApp\WhatsAppSendResult;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * Tautan reset kata sandi sekali pakai untuk pengurus/UBS. Token mentah
 * hanya dikirim lewat WhatsApp; basis data menyimpan hash-nya sehingga
 * tautan tidak dapat dipakai ulang meski tabel bocor.
 */
class PasswordResetLinkService
{
    public const PURPOSE = 'reset_password_link';

    public function ttlMinutes(): int
    {
        return max(1, (int) config('services.whatsapp.reset_link_ttl_minutes', 30));
    }

    public function issue(User $user, string $destination): PasswordResetLinkIssued
    {
        $token = Str::random(64);

        $idToken = DB::transaction(function () use ($user, $destination, $token): int {
            DB::table('password_reset_tokens')
                ->where('id_user', $user->id_user)
                ->where('purpose', self::PURPOSE)
                ->whereNull('used_at')
                ->update(['used_at' => now()]);

            return (int) DB::table('password_reset_tokens')->insertGetId([
                'id_user' => $user->id_user,
                'purpose' => self::PURPOSE,
                'destination' => $destination,
                'token' => Hash::make($token),
                'attempts' => 0,
                'created_at' => now(),
                'expires_at' => now()->addMinutes($this->ttlMinutes()),
            ]);
        });

        return new PasswordResetLinkIssued($idToken, $token);
    }

    /**
     * Cari token yang masih berlaku. Token mentah dicocokkan dengan hash;
     * metode ini tidak menandai token terpakai agar pratinjau tautan oleh
     * WhatsApp tidak membatalkan tautan.
     */
    public function findValid(int $idToken, string $rawToken): ?object
    {
        $row = DB::table('password_reset_tokens')
            ->where('id_token', $idToken)
            ->where('purpose', self::PURPOSE)
            ->whereNull('used_at')
            ->where('expires_at', '>', now())
            ->first();

        if (! $row) {
            return null;
        }

        return Hash::check($rawToken, (string) $row->token) ? $row : null;
    }

    public function consume(int $idToken): void
    {
        DB::table('password_reset_tokens')
            ->where('id_token', $idToken)
            ->update(['used_at' => now()]);
    }

    public function recordDelivery(int $idToken, WhatsAppSendResult $result): void
    {
        DB::table('password_reset_tokens')
            ->where('id_token', $idToken)
            ->update([
                'sent_at' => $result->sent ? now() : null,
                'delivery_status' => $result->simulated
                    ? 'simulated'
                    : ($result->sent ? 'sent' : 'failed'),
                'delivery_error' => $result->error,
                'provider_message_id' => $result->messageId,
            ]);
    }

    public function url(PasswordResetLinkIssued $issued): string
    {
        $base = rtrim((string) config('services.whatsapp.reset_link_base_url'), '/');

        return $base.route('password.reset-link', [
            'idToken' => $issued->idToken,
            'token' => $issued->token,
        ], false);
    }

    public function message(string $link, User $user): string
    {
        return 'TRIM: Tautan atur ulang kata sandi akun '.$this->roleLabel($user).': '
            .$link.'. Tautan berlaku '.$this->ttlMinutes()
            .' menit dan hanya dapat dipakai sekali. '
            .'Abaikan pesan ini jika Anda tidak meminta reset sandi.';
    }

    public function roleLabel(User $user): string
    {
        return match ($user->role) {
            'pengurus' => 'Pengurus',
            'ubs' => 'UBS',
            default => 'Warga',
        };
    }
}
