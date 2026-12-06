<?php

namespace App\Services\WhatsApp;

use App\Support\PhoneNumber;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Implementasi gateway Fonnte (https://fonnte.com).
 *
 * Endpoint /send menerima target nomor dan pesan. Respons `status`
 * false berarti nomor tidak aktif atau token/perangkat bermasalah;
 * pesan error dikembalikan apa adanya agar bisa ditampilkan ke warga.
 */
class FonnteGateway implements WhatsAppGateway
{
    public function __construct(
        private readonly string $baseUrl,
        private readonly string $token,
    ) {}

    public function send(string $to, string $message): WhatsAppSendResult
    {
        $target = PhoneNumber::normalize($to);

        try {
            $response = Http::withHeaders([
                'Authorization' => $this->token,
            ])
                ->asForm()
                ->timeout(15)
                ->post(rtrim($this->baseUrl, '/').'/send', [
                    'target' => $target,
                    'message' => $message,
                    'countryCode' => '62',
                ]);
        } catch (Throwable $e) {
            return WhatsAppSendResult::failure(
                'Tidak dapat menghubungi gateway WhatsApp. Coba lagi.',
            );
        }

        if (! $response->successful()) {
            return WhatsAppSendResult::failure(
                'Gateway WhatsApp menolak permintaan (HTTP '.$response->status().').',
            );
        }

        $body = $response->json();
        $status = is_array($body) ? ($body['status'] ?? false) : false;

        if (in_array($status, [true, 'true', 1, '1'], true)) {
            $id = $body['id'] ?? null;
            if (is_array($id)) {
                $id = implode(',', array_map('strval', $id));
            }

            return WhatsAppSendResult::success($id !== null ? (string) $id : null);
        }

        $reason = is_array($body)
            ? ($body['reason'] ?? $body['message'] ?? null)
            : null;

        return WhatsAppSendResult::failure(
            is_string($reason) && $reason !== ''
                ? $reason
                : 'Nomor tujuan tidak aktif di WhatsApp.',
        );
    }

    public function sendOtp(string $to, string $code, string $message): WhatsAppSendResult
    {
        return $this->send($to, $message);
    }
}
