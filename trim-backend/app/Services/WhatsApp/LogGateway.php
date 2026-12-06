<?php

namespace App\Services\WhatsApp;

use App\Support\PhoneNumber;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * Gateway simulasi untuk local/testing atau saat token Fonnte belum
 * diisi. Pesan hanya ditulis ke log, tidak dikirim sungguhan.
 */
class LogGateway implements WhatsAppGateway
{
    public function send(string $to, string $message): WhatsAppSendResult
    {
        Log::info('WhatsApp gateway simulation', [
            'to' => PhoneNumber::mask($to),
            'message' => $message,
        ]);

        return WhatsAppSendResult::simulated('log-'.Str::uuid());
    }

    public function sendOtp(string $to, string $code, string $message): WhatsAppSendResult
    {
        return $this->send($to, $message);
    }
}
