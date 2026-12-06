<?php

namespace App\Services\WhatsApp;

/**
 * Kontrak pengiriman pesan WhatsApp. Implementasi konkret dipilih
 * lewat config services.whatsapp agar controller tidak bergantung
 * pada vendor tertentu.
 */
interface WhatsAppGateway
{
    public function send(string $to, string $message): WhatsAppSendResult;

    /**
     * Kirim kode OTP. Gateway resmi (Meta) memakai template authentication
     * yang sudah disetujui, sedangkan gateway lain memakai teks $message.
     */
    public function sendOtp(string $to, string $code, string $message): WhatsAppSendResult;
}
