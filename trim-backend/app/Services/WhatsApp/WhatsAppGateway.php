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
}
