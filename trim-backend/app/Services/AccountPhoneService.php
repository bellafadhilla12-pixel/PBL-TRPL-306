<?php

namespace App\Services;

use App\Models\Pengurus;
use App\Models\Ubs;
use App\Models\User;
use App\Models\Warga;
use App\Support\PiiHasher;
use InvalidArgumentException;

/**
 * Sumber tunggal nomor WhatsApp per role. Warga menyimpan nomor di
 * warga.no_hp, sedangkan pengurus dan UBS memakai kolom pada tabel
 * role masing-masing agar tabel users tetap ramping.
 */
class AccountPhoneService
{
    public function phoneFor(User $user): ?string
    {
        $user->loadMissing(['warga', 'pengurus', 'ubs']);

        $phone = match ($user->role) {
            'warga' => $user->warga?->no_hp,
            'pengurus' => $user->pengurus?->no_hp,
            'ubs' => $user->ubs?->no_hp,
            default => null,
        };

        $phone = trim((string) $phone);

        return $phone !== '' ? $phone : null;
    }

    /**
     * Warga dianggap terverifikasi karena nomor hanya tersimpan setelah
     * OTP; pengurus/UBS memakai penanda whatsapp_verified_at.
     */
    public function isVerified(User $user): bool
    {
        $user->loadMissing(['warga', 'pengurus', 'ubs']);

        return match ($user->role) {
            'warga' => filled($user->warga?->no_hp),
            'pengurus' => $user->pengurus?->whatsapp_verified_at !== null,
            'ubs' => $user->ubs?->whatsapp_verified_at !== null,
            default => false,
        };
    }

    public function saveVerifiedPhone(User $user, string $noHp): void
    {
        $user->loadMissing(['warga', 'pengurus', 'ubs']);

        match ($user->role) {
            'warga' => Warga::query()
                ->where('id_user', $user->id_user)
                ->first()
                ?->forceFill(['no_hp' => $noHp])
                ->save(),
            'pengurus' => Pengurus::query()
                ->where('id_user', $user->id_user)
                ->update([
                    'no_hp' => $noHp,
                    'whatsapp_verified_at' => now(),
                ]),
            'ubs' => Ubs::query()
                ->where('id_user', $user->id_user)
                ->update([
                    'no_hp' => $noHp,
                    'whatsapp_verified_at' => now(),
                ]),
            default => throw new InvalidArgumentException(
                'Role pengguna tidak mendukung nomor WhatsApp.',
            ),
        };

        $user->unsetRelation('warga');
        $user->unsetRelation('pengurus');
        $user->unsetRelation('ubs');
    }

    public function isTaken(string $noHp, int $kecualiUserId): bool
    {
        return User::query()
            ->where('username', $noHp)
            ->where('id_user', '!=', $kecualiUserId)
            ->exists()
            || Warga::query()
                ->where('no_hp_hash', PiiHasher::phone($noHp))
                ->where('id_user', '!=', $kecualiUserId)
                ->exists()
            || Pengurus::query()
                ->where('no_hp', $noHp)
                ->where('id_user', '!=', $kecualiUserId)
                ->exists()
            || Ubs::query()
                ->where('no_hp', $noHp)
                ->where('id_user', '!=', $kecualiUserId)
                ->exists();
    }
}
