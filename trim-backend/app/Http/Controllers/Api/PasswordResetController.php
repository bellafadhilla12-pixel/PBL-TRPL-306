<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use App\Models\Warga;
use App\Services\OtpService;
use App\Services\WhatsApp\WhatsAppGateway;
use App\Support\PhoneNumber;
use App\Support\PiiHasher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PasswordResetController extends Controller
{
    public function __construct(
        private OtpService $otp,
        private WhatsAppGateway $whatsapp,
    ) {}

    /**
     * POST /api/password/forgot
     *
     * Pada mode local/testing kode OTP ikut dikembalikan sebagai dev_code
     * agar alur dapat diuji tanpa gateway WhatsApp. Gateway WhatsApp
     * sengaja dipisahkan dari controller ini.
     */
    public function forgot(Request $request): JsonResponse
    {
        $data = $request->validate([
            'username' => ['required', 'string', 'max:100'],
        ]);

        $identity = trim($data['username']);
        $user = $this->findUser($identity);

        $message = 'Jika nomor WhatsApp terdaftar, kode reset telah dibuat.';

        if (! $user || ! $user->isActive()) {
            AuditLog::record(
                action: 'password_reset_requested_unknown',
                objectType: 'auth',
                objectId: PhoneNumber::isPhoneLike($identity)
                    ? PhoneNumber::mask($identity)
                    : $identity,
                result: 'failed',
                httpStatus: 200,
            );

            return response()->json(['message' => $message]);
        }

        $destination = $user->warga?->no_hp
            ?? (PhoneNumber::isPhoneLike((string) $user->username) ? (string) $user->username : null);

        $issued = $this->otp->issue($user, OtpService::PURPOSE_RESET_PASSWORD, $destination);

        if ($destination !== null) {
            $delivery = $this->whatsapp->send(
                $destination,
                OtpService::message(OtpService::PURPOSE_RESET_PASSWORD, $issued->code),
            );

            $this->otp->recordDelivery(
                $issued->idToken,
                $delivery->sent,
                $delivery->messageId,
                $delivery->error,
                $delivery->simulated,
            );

            if (! $delivery->sent) {
                $this->otp->consume($issued->idToken);

                throw ValidationException::withMessages([
                    'username' => [
                        'Kode reset gagal dikirim ke WhatsApp. '
                        .'Pastikan nomor aktif lalu coba lagi.',
                    ],
                ]);
            }
        }

        AuditLog::record(
            action: 'password_reset_requested',
            objectType: 'user',
            objectId: (string) $user->id_user,
            newValues: ['destination' => $destination ? PhoneNumber::mask($destination) : null],
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        $payload = [
            'message' => $message,
            'expires_in' => OtpService::EXPIRY_MINUTES * 60,
        ];

        if (app()->environment(['local', 'testing'])) {
            $payload['dev_code'] = $issued->code;
        }

        return response()->json($payload);
    }

    /**
     * POST /api/password/reset
     */
    public function reset(Request $request): JsonResponse
    {
        $data = $request->validate([
            'username' => ['required', 'string', 'max:100'],
            'code' => ['required', 'string', 'size:6'],
            'password' => [
                'required',
                'string',
                'min:10',
                'confirmed',
                'regex:/[a-z]/',
                'regex:/[A-Z]/',
                'regex:/[0-9]/',
            ],
        ], [
            'password.min' => 'Kata sandi minimal 10 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi tidak sama.',
            'password.regex' => 'Kata sandi harus mengandung huruf kecil, huruf besar, dan angka.',
            'code.size' => 'Kode reset harus 6 digit.',
        ]);

        $user = $this->findUser(trim($data['username']));

        if (! $user || ! $user->isActive()) {
            throw ValidationException::withMessages([
                'username' => ['Nomor WhatsApp atau kode reset tidak valid.'],
            ]);
        }

        try {
            $token = $this->otp->verify(
                $user,
                OtpService::PURPOSE_RESET_PASSWORD,
                $data['code'],
            );
        } catch (ValidationException $e) {
            AuditLog::record(
                action: 'password_reset_failed',
                objectType: 'user',
                objectId: (string) $user->id_user,
                result: 'failed',
                httpStatus: 422,
                actorUserId: $user->id_user,
                actorRole: $user->role,
            );

            throw $e;
        }

        DB::transaction(function () use ($user, $token, $data): void {
            $user->update(['password' => $data['password']]);

            $this->otp->consume((int) $token->id_token);

            // Paksa login ulang di semua perangkat.
            $user->tokens()->delete();
        });

        AuditLog::record(
            action: 'password_reset_success',
            objectType: 'user',
            objectId: (string) $user->id_user,
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        return response()->json([
            'message' => 'Kata sandi berhasil diperbarui. Silakan login kembali.',
        ]);
    }

    private function findUser(string $identity): ?User
    {
        $kandidat = array_values(array_unique(array_filter([
            $identity,
            PhoneNumber::isPhoneLike($identity) ? PhoneNumber::normalize($identity) : null,
        ])));

        $user = User::whereIn('username', $kandidat)->first();

        if (! $user) {
            $warga = Warga::with('user')
                ->whereIn('no_hp_hash', PiiHasher::phoneCandidates($kandidat))
                ->first();
            $user = $warga?->user;
        }

        return $user;
    }
}
