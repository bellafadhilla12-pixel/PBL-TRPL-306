<?php

namespace App\Support;

use RuntimeException;

/**
 * Blind index deterministik untuk PII yang dienkripsi at-rest.
 *
 * Ciphertext Laravel memakai IV acak sehingga tidak bisa dipakai untuk
 * pencarian (WHERE/UNIQUE). Karena itu setiap nomor disimpan dua kali:
 * - `no_hp`        : ciphertext (cast `encrypted`) untuk dibaca aplikasi
 * - `no_hp_hash`   : HMAC-SHA256 deterministik untuk lookup & UNIQUE
 *
 * Hash tidak bisa dibalik tanpa kunci, sehingga kebocoran tabel tetap
 * tidak membuka nomor asli.
 */
class PiiHasher
{
    public static function phone(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $normalized = PhoneNumber::normalize($value);

        if ($normalized === '') {
            return null;
        }

        return hash_hmac('sha256', 'phone:'.$normalized, self::key());
    }

    /**
     * Ubah daftar kandidat identitas (bisa username atau nomor) menjadi
     * daftar hash nomor yang valid untuk WHERE IN.
     *
     * @param  array<int, string|null>  $values
     * @return array<int, string>
     */
    public static function phoneCandidates(array $values): array
    {
        $hashes = [];

        foreach ($values as $value) {
            if ($value === null || ! PhoneNumber::isPhoneLike($value)) {
                continue;
            }

            $hash = self::phone($value);

            if ($hash !== null) {
                $hashes[$hash] = $hash;
            }
        }

        return array_values($hashes);
    }

    private static function key(): string
    {
        $key = (string) config('app.pii_hash_key');

        if ($key === '') {
            throw new RuntimeException(
                'PII_HASH_KEY atau APP_KEY belum diatur; blind index no_hp tidak bisa dihitung.',
            );
        }

        return $key;
    }
}
