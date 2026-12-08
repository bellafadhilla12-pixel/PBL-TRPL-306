<?php

namespace App\Services;

/**
 * Hasil pembuatan kode OTP: kode mentah untuk dikirim dan id baris
 * agar status pengiriman dapat dicatat pada baris yang sama.
 */
final class OtpIssued
{
    public function __construct(
        public readonly string $code,
        public readonly int $idToken,
    ) {}
}
