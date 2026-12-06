<?php

namespace App\Support;

class PhoneNumber
{
    /**
     * Normalisasi nomor Indonesia ke format 08xxxxxxxxxx.
     * Nilai non-nomor (mis. username "pengurus") dikembalikan apa adanya.
     */
    public static function normalize(string $value): string
    {
        $trimmed = trim($value);
        $digits = preg_replace('/\D+/', '', $trimmed) ?? '';

        if (strlen($digits) < 9) {
            return $trimmed;
        }

        if (str_starts_with($digits, '62')) {
            $digits = '0'.substr($digits, 2);
        } elseif (str_starts_with($digits, '8')) {
            $digits = '0'.$digits;
        }

        return $digits;
    }

    /**
     * Format internasional tanpa tanda plus untuk API resmi, mis.
     * 081234567890 menjadi 6281234567890.
     */
    public static function toInternational(string $value): string
    {
        $digits = preg_replace('/\D+/', '', self::normalize($value)) ?? '';

        if (str_starts_with($digits, '0')) {
            return '62'.substr($digits, 1);
        }

        if (str_starts_with($digits, '8')) {
            return '62'.$digits;
        }

        return $digits;
    }

    /**
     * Apakah nilai ini cukup mirip nomor telepon untuk dinormalisasi.
     */
    public static function isPhoneLike(string $value): bool
    {
        $digits = preg_replace('/\D+/', '', trim($value)) ?? '';

        return strlen($digits) >= 9 && strlen($digits) <= 15;
    }

    /**
     * Nomor seluler Indonesia yang valid: 08 + 8 sampai 11 digit.
     */
    public static function isValidMobile(string $value): bool
    {
        return (bool) preg_match('/^08\d{8,11}$/', self::normalize($value));
    }

    /**
     * Masking nomor untuk audit log / tampilan aman.
     */
    public static function mask(string $value): string
    {
        $normalized = self::normalize($value);

        if (strlen($normalized) < 6) {
            return '***';
        }

        return substr($normalized, 0, 4).'****'.substr($normalized, -4);
    }
}
