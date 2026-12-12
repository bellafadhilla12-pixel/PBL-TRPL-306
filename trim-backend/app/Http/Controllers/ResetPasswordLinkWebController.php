<?php

namespace App\Http\Controllers;

use App\Models\AuditLog;
use App\Models\User;
use App\Services\AccountPhoneService;
use App\Services\PasswordResetLinkService;
use App\Support\PhoneNumber;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Halaman web form "Atur Kata Sandi Baru" yang dibuka dari tautan
 * WhatsApp. GET hanya menampilkan form; token baru dipakai saat POST
 * sehingga pratinjau tautan oleh WhatsApp tidak membatalkannya.
 */
class ResetPasswordLinkWebController extends Controller
{
    public function __construct(
        private PasswordResetLinkService $links,
        private AccountPhoneService $phones,
    ) {}

    public function show(int $idToken, string $token): Response
    {
        $row = $this->links->findValid($idToken, $token);

        if (! $row) {
            return $this->tidakValid();
        }

        $user = User::find($row->id_user);

        if (! $user || ! $user->isActive()) {
            return $this->tidakValid();
        }

        return response()->view('auth.reset-password', [
            'valid' => true,
            'done' => false,
            'idToken' => $idToken,
            'token' => $token,
            'akun' => $this->labelAkun($user, (string) $row->destination),
        ]);
    }

    public function update(Request $request, int $idToken, string $token): Response
    {
        $data = $request->validate([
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
        ]);

        $row = $this->links->findValid($idToken, $token);

        if (! $row) {
            return $this->tidakValid();
        }

        $user = User::find($row->id_user);

        if (! $user || ! $user->isActive()) {
            return $this->tidakValid();
        }

        try {
            DB::transaction(function () use ($idToken, $user, $data): void {
                $terkunci = DB::table('password_reset_tokens')
                    ->where('id_token', $idToken)
                    ->lockForUpdate()
                    ->first();

                if (! $terkunci
                    || $terkunci->purpose !== PasswordResetLinkService::PURPOSE
                    || $terkunci->used_at !== null
                ) {
                    throw ValidationException::withMessages([
                        'password' => ['Tautan reset sudah tidak berlaku.'],
                    ]);
                }

                $user->update(['password' => $data['password']]);

                $this->links->consume($idToken);

                // Wajib login ulang di semua perangkat.
                $user->tokens()->delete();
            });
        } catch (ValidationException $e) {
            return $this->tidakValid();
        }

        AuditLog::record(
            action: 'password_reset_link_success',
            objectType: 'user',
            objectId: (string) $user->id_user,
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        return response()->view('auth.reset-password', [
            'valid' => true,
            'done' => true,
            'idToken' => $idToken,
            'token' => $token,
            'akun' => $this->labelAkun($user, (string) $row->destination),
        ]);
    }

    private function tidakValid(): Response
    {
        return response()->view('auth.reset-password', [
            'valid' => false,
            'done' => false,
            'idToken' => null,
            'token' => null,
            'akun' => null,
        ], 410);
    }

    private function labelAkun(User $user, string $destination): string
    {
        $label = match ($user->role) {
            'pengurus' => 'Pengurus',
            'ubs' => 'UBS',
            default => 'Warga',
        };

        $nomor = $this->phones->phoneFor($user) ?? $destination;

        return $nomor !== ''
            ? $label.' • '.PhoneNumber::mask($nomor)
            : $label;
    }
}
