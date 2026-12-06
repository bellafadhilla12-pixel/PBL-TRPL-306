<?php

namespace App\Services\WhatsApp;

/**
 * Hasil satu percobaan pengiriman pesan WhatsApp.
 */
final class WhatsAppSendResult
{
    public function __construct(
        public readonly bool $sent,
        public readonly ?string $messageId = null,
        public readonly ?string $error = null,
        public readonly bool $simulated = false,
    ) {}

    public static function success(?string $messageId = null): self
    {
        return new self(sent: true, messageId: $messageId);
    }

    /**
     * Mode log dipakai saat token gateway belum tersedia. Alur tetap
     * berjalan dan kode OTP dapat diuji lewat dev_code.
     */
    public static function simulated(?string $messageId = null): self
    {
        return new self(sent: true, messageId: $messageId, simulated: true);
    }

    public static function failure(string $error): self
    {
        return new self(sent: false, error: $error);
    }
}
