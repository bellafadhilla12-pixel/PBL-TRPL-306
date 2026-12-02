<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use App\Models\Warga;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class PasswordResetController extends Controller
{
    private const KODE_BERLAKU_MENIT = 10;

    /**
     * POST /api/password/forgot
     *
     * Pada mode local/testing kode OTP ikut dikembalikan sebagai dev_code
     * agar alur dapat diuji tanpa gateway WhatsApp. Di produksi kode harus
     * dikirim lewat WhatsApp Business API.
     */
    public function forgot(Request $request): JsonResponse
    {
        $data = $request->validate([
            'username' => ['required', 'string', 'max:100'],
        ]);

        $identity = trim($data['username']);
        $user = $this->findUser($identity);

        $message = 'Jika nomor WhatsApp terdaftar, kode reset telah dikirim.';

        if (! $user || ! $user->isActive()) {
            return response()->json(['message' => $message]);
        }

        $code = (string) random_int(100000, 999999);

        DB::transaction(function () use ($user, $code): void {
            // Kode lama yang belum dipakai otomatis tidak berlaku lagi.
            DB::table('password_reset_tokens')
                ->where('id_user', $user->id_user)
                ->whereNull('used_at')
                ->update(['used_at' => now()]);

            DB::table('password_reset_tokens')->insert([
                'id_user' => $user->id_user,
                'token' => Hash::make($code),
                'created_at' => now(),
                'expires_at' => now()->addMinutes(self::KODE_BERLAKU_MENIT),
            ]);
        });

        AuditLog::record(
            action: 'password_reset_requested',
            objectType: 'user',
            objectId: (string) $user->id_user,
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        $payload = ['message' => $message];

        if (app()->environment(['local', 'testing'])) {
            $payload['dev_code'] = $code;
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
                'min:8',
                'confirmed',
                'regex:/[A-Za-z]/',
                'regex:/[0-9]/',
            ],
        ], [
            'password.min' => 'Kata sandi minimal 8 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi tidak sama.',
            'password.regex' => 'Kata sandi harus mengandung huruf dan angka.',
            'code.size' => 'Kode reset harus 6 digit.',
        ]);

        $user = $this->findUser(trim($data['username']));

        if (! $user || ! $user->isActive()) {
            throw ValidationException::withMessages([
                'username' => ['Nomor WhatsApp atau kode reset tidak valid.'],
            ]);
        }

        $token = DB::table('password_reset_tokens')
            ->where('id_user', $user->id_user)
            ->whereNull('used_at')
            ->where('expires_at', '>', now())
            ->orderByDesc('id_token')
            ->first();

        if (! $token || ! Hash::check($data['code'], $token->token)) {
            AuditLog::record(
                action: 'password_reset_failed',
                objectType: 'user',
                objectId: (string) $user->id_user,
                result: 'failed',
                httpStatus: 422,
                actorUserId: $user->id_user,
                actorRole: $user->role,
            );

            throw ValidationException::withMessages([
                'code' => ['Kode reset salah atau sudah kedaluwarsa.'],
            ]);
        }

        DB::transaction(function () use ($user, $token, $data): void {
            $user->update(['password' => $data['password']]);

            DB::table('password_reset_tokens')
                ->where('id_token', $token->id_token)
                ->update(['used_at' => now()]);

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
        $user = User::where('username', $identity)->first();

        if (! $user) {
            $warga = Warga::with('user')->where('no_hp', $identity)->first();
            $user = $warga?->user;
        }

        return $user;
    }
}
