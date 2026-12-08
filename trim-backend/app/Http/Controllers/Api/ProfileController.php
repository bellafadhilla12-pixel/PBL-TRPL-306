<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use App\Services\AccountPhoneService;
use App\Services\OtpService;
use App\Services\WargaProfileService;
use App\Services\WhatsApp\WhatsAppGateway;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ProfileController extends Controller
{
    public function __construct(
        private WargaProfileService $profile,
        private OtpService $otp,
        private WhatsAppGateway $whatsapp,
        private AccountPhoneService $phones,
    ) {}

    /**
     * GET /api/profile
     */
    public function show(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $this->profile->forUser($request->user()),
        ]);
    }

    /**
     * POST /api/profile/whatsapp/request
     *
     * Membuat OTP untuk nomor baru. Pengiriman WhatsApp dilakukan oleh
     * lapisan gateway terpisah; pada local/testing kode dikembalikan
     * sebagai dev_code agar alur tetap dapat diuji.
     */
    public function requestWhatsappChange(Request $request): JsonResponse
    {
        $user = $request->user();
        $nomorSaatIni = $this->phones->phoneFor($user);

        $data = $request->validate([
            'no_hp' => ['required', 'string', 'max:20'],
        ]);

        $noHp = PhoneNumber::normalize($data['no_hp']);

        if (! PhoneNumber::isValidMobile($noHp)) {
            throw ValidationException::withMessages([
                'no_hp' => ['Format nomor WhatsApp tidak valid.'],
            ]);
        }

        if ($noHp === PhoneNumber::normalize((string) $nomorSaatIni)) {
            throw ValidationException::withMessages([
                'no_hp' => ['Nomor baru sama dengan nomor saat ini.'],
            ]);
        }

        if ($this->phones->isTaken($noHp, (int) $user->id_user)) {
            throw ValidationException::withMessages([
                'no_hp' => ['Nomor WhatsApp sudah dipakai akun lain.'],
            ]);
        }

        $issued = $this->otp->issue($user, OtpService::PURPOSE_CHANGE_PHONE, $noHp);

        $delivery = $this->whatsapp->send(
            $noHp,
            OtpService::message(OtpService::PURPOSE_CHANGE_PHONE, $issued->code),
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
                'no_hp' => [
                    'Kode OTP gagal dikirim ke nomor tersebut. '
                    .'Pastikan nomor WhatsApp aktif lalu coba lagi.',
                ],
            ]);
        }

        AuditLog::record(
            action: 'phone_change_requested',
            objectType: 'user',
            objectId: (string) $user->id_user,
            newValues: [
                'destination' => PhoneNumber::mask($noHp),
                'delivery' => $delivery->simulated ? 'simulated' : 'sent',
            ],
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        $payload = [
            'message' => $delivery->simulated
                ? 'Kode OTP dibuat (mode simulasi gateway WhatsApp).'
                : 'Kode OTP telah dikirim ke nomor baru.',
            'expires_in' => OtpService::EXPIRY_MINUTES * 60,
            'delivery_status' => $delivery->simulated ? 'simulated' : 'sent',
        ];

        if (app()->environment(['local', 'testing'])) {
            $payload['dev_code'] = $issued->code;
        }

        return response()->json($payload);
    }

    /**
     * PATCH /api/profile/whatsapp
     *
     * Verifikasi OTP lalu ubah users.username (jika berupa nomor) dan
     * warga.no_hp dalam satu transaksi agar nomor lama tidak bisa login.
     */
    public function confirmWhatsappChange(Request $request): JsonResponse
    {
        $user = $request->user();
        $nomorSaatIni = $this->phones->phoneFor($user);

        $data = $request->validate([
            'no_hp' => ['required', 'string', 'max:20'],
            'code' => ['required', 'string', 'size:6'],
        ]);

        $noHp = PhoneNumber::normalize($data['no_hp']);

        if (! PhoneNumber::isValidMobile($noHp)) {
            throw ValidationException::withMessages([
                'no_hp' => ['Format nomor WhatsApp tidak valid.'],
            ]);
        }

        if ($noHp === PhoneNumber::normalize((string) $nomorSaatIni)) {
            throw ValidationException::withMessages([
                'no_hp' => ['Nomor baru sama dengan nomor saat ini.'],
            ]);
        }

        $token = $this->otp->verify(
            $user,
            OtpService::PURPOSE_CHANGE_PHONE,
            $data['code'],
            $noHp,
        );

        try {
            DB::transaction(function () use ($user, $noHp, $token): void {
                if ($this->phones->isTaken($noHp, (int) $user->id_user)) {
                    throw ValidationException::withMessages([
                        'no_hp' => ['Nomor WhatsApp sudah dipakai akun lain.'],
                    ]);
                }

                $nomorLama = (string) $this->phones->phoneFor($user);

                $this->phones->saveVerifiedPhone($user, $noHp);

                $usernameLama = (string) $user->username;
                $usernameBerupaNomor = PhoneNumber::isPhoneLike($usernameLama)
                    || PhoneNumber::normalize($usernameLama) === PhoneNumber::normalize($nomorLama);

                if ($usernameBerupaNomor) {
                    User::whereKey($user->id_user)->update(['username' => $noHp]);
                }

                $this->otp->consume((int) $token->id_token);
            });
        } catch (ValidationException $e) {
            throw $e;
        }

        // Cabut token perangkat lain; sesi saat ini tetap dipakai.
        $currentTokenId = $request->user()->currentAccessToken()?->getKey();
        $request->user()->tokens()
            ->when($currentTokenId, fn ($q) => $q->where('id', '!=', $currentTokenId))
            ->delete();

        $user = $user->fresh()->load(['warga', 'pengurus', 'ubs']);

        AuditLog::record(
            action: 'phone_change_success',
            objectType: 'user',
            objectId: (string) $user->id_user,
            oldValues: ['no_hp' => PhoneNumber::mask((string) $nomorSaatIni)],
            newValues: ['no_hp' => PhoneNumber::mask($noHp)],
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        return response()->json([
            'message' => 'Nomor WhatsApp berhasil diperbarui.',
            'data' => $this->profile->forUser($user),
        ]);
    }
}
