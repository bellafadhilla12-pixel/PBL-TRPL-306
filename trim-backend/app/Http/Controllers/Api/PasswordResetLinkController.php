<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Services\AccountPhoneService;
use App\Services\PasswordResetLinkService;
use App\Services\WhatsApp\WhatsAppGateway;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class PasswordResetLinkController extends Controller
{
    public function __construct(
        private PasswordResetLinkService $links,
        private AccountPhoneService $phones,
        private WhatsAppGateway $whatsapp,
    ) {}

    /**
     * POST /api/profile/password-reset-link
     *
     * Mengirim tautan sekali pakai ke nomor WhatsApp yang sudah
     * diverifikasi. Endpoint wajib login agar tidak bisa dipakai untuk
     * menebak akun.
     */
    public function send(Request $request): JsonResponse
    {
        $user = $request->user();
        $destination = $this->phones->phoneFor($user);

        if ($destination === null || ! $this->phones->isVerified($user)) {
            throw ValidationException::withMessages([
                'no_hp' => [
                    'Verifikasi nomor WhatsApp terlebih dahulu sebelum meminta tautan reset.',
                ],
            ]);
        }

        $issued = $this->links->issue($user, $destination);
        $link = $this->links->url($issued);

        $delivery = $this->whatsapp->send(
            $destination,
            $this->links->message($link, $user),
        );

        $this->links->recordDelivery($issued->idToken, $delivery);

        if (! $delivery->sent) {
            $this->links->consume($issued->idToken);

            throw ValidationException::withMessages([
                'no_hp' => [
                    'Tautan reset gagal dikirim ke WhatsApp. '
                    .'Pastikan nomor aktif lalu coba lagi.',
                ],
            ]);
        }

        AuditLog::record(
            action: 'password_reset_link_requested',
            objectType: 'user',
            objectId: (string) $user->id_user,
            newValues: [
                'destination' => PhoneNumber::mask($destination),
                'delivery' => $delivery->simulated ? 'simulated' : 'sent',
            ],
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        $payload = [
            'message' => $delivery->simulated
                ? 'Tautan reset dibuat (mode simulasi gateway WhatsApp).'
                : 'Tautan reset telah dikirim ke WhatsApp Anda.',
            'expires_in' => $this->links->ttlMinutes() * 60,
            'delivery_status' => $delivery->simulated ? 'simulated' : 'sent',
        ];

        if (app()->environment(['local', 'testing'])) {
            $payload['dev_link'] = $link;
        }

        return response()->json($payload);
    }
}
