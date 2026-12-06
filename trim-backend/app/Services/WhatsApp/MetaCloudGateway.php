<?php

namespace App\Services\WhatsApp;

use App\Support\PhoneNumber;
use Illuminate\Support\Facades\Http;
use Throwable;

/**
 * Implementasi WhatsApp Cloud API resmi milik Meta.
 *
 * OTP dikirim sebagai template kategori authentication yang sudah
 * disetujui di Meta Business Suite. Template wajib memiliki satu
 * variabel body ({{1}}) yang diisi kode OTP.
 *
 * @see https://developers.facebook.com/docs/whatsapp/cloud-api
 */
class MetaCloudGateway implements WhatsAppGateway
{
    public function __construct(
        private readonly string $phoneNumberId,
        private readonly string $accessToken,
        private readonly string $apiVersion = 'v23.0',
        private readonly string $otpTemplate = 'otp_verification',
        private readonly string $otpLanguage = 'id',
    ) {}

    /**
     * Pesan teks bebas. Meta hanya mengizinkannya dalam jendela layanan
     * 24 jam sejak warga terakhir menghubungi nomor bisnis.
     */
    public function send(string $to, string $message): WhatsAppSendResult
    {
        return $this->post($to, [
            'type' => 'text',
            'text' => [
                'preview_url' => false,
                'body' => $message,
            ],
        ]);
    }

    /**
     * OTP memakai template authentication agar dapat dikirim kapan saja
     * tanpa harus menunggu pesan masuk dari warga.
     */
    public function sendOtp(string $to, string $code, string $message): WhatsAppSendResult
    {
        return $this->post($to, [
            'type' => 'template',
            'template' => [
                'name' => $this->otpTemplate,
                'language' => ['code' => $this->otpLanguage],
                'components' => [
                    [
                        'type' => 'body',
                        'parameters' => [
                            ['type' => 'text', 'text' => $code],
                        ],
                    ],
                ],
            ],
        ]);
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private function post(string $to, array $payload): WhatsAppSendResult
    {
        $target = PhoneNumber::toInternational($to);

        try {
            $response = Http::withToken($this->accessToken)
                ->acceptJson()
                ->timeout(15)
                ->post(
                    "https://graph.facebook.com/{$this->apiVersion}/{$this->phoneNumberId}/messages",
                    array_merge([
                        'messaging_product' => 'whatsapp',
                        'recipient_type' => 'individual',
                        'to' => $target,
                    ], $payload),
                );
        } catch (Throwable $e) {
            return WhatsAppSendResult::failure(
                'Tidak dapat menghubungi gateway WhatsApp. Coba lagi.',
            );
        }

        $body = $response->json();
        $body = is_array($body) ? $body : [];

        if (! $response->successful()) {
            return WhatsAppSendResult::failure(
                $this->errorMessage($body)
                    ?? 'Gateway WhatsApp menolak permintaan (HTTP '.$response->status().').',
            );
        }

        $messageId = $body['messages'][0]['id'] ?? null;

        return WhatsAppSendResult::success(
            is_scalar($messageId) ? (string) $messageId : null,
        );
    }

    /**
     * Meta menyediakan pesan ramah pengguna pada error_user_msg; pakai
     * itu lebih dulu agar warga mendapat penjelasan yang jelas.
     *
     * @param  array<string, mixed>  $body
     */
    private function errorMessage(array $body): ?string
    {
        $error = $body['error'] ?? null;

        if (! is_array($error)) {
            return null;
        }

        $reason = $error['error_user_msg'] ?? $error['message'] ?? null;

        return is_string($reason) && $reason !== '' ? $reason : null;
    }
}
