<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use App\Models\Warga;
use App\Services\WargaProfileService;
use App\Support\DatabaseError;
use App\Support\PhoneNumber;
use App\Support\PiiHasher;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private WargaProfileService $profile) {}

    /**
     * POST /api/warga/register
     * Membuat users (role warga) lalu profil warga. Trigger trimset
     * otomatis membuat baris saldo setelah profil warga tersimpan.
     */
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'username' => ['nullable', 'string', 'max:100'],
            'nama' => ['required', 'string', 'max:150'],
            'whatsapp' => ['nullable', 'string', 'max:20'],
            'no_hp' => ['nullable', 'string', 'max:20'],
            'password' => [
                'required',
                'string',
                'min:10',
                'regex:/[a-z]/',
                'regex:/[A-Z]/',
                'regex:/[0-9]/',
            ],
            'alamat' => ['nullable', 'string', 'max:255'],
            'blok' => ['nullable', 'string', 'max:10'],
            'nomor_rumah' => ['nullable', 'string', 'max:10'],
            'rt' => ['nullable', 'string', 'max:5'],
            'rw' => ['nullable', 'string', 'max:5'],
            'kelurahan' => ['nullable', 'string', 'max:100'],
            'kecamatan' => ['nullable', 'string', 'max:100'],
            'kota' => ['nullable', 'string', 'max:100'],
            'status_tempat_tinggal' => ['nullable', 'string', 'max:50'],
            'keterangan_tempat_tinggal' => ['nullable', 'string', 'max:255'],
            'detail_tempat_tinggal' => ['nullable', 'string', 'max:255'],
        ], [
            'password.min' => 'Kata sandi minimal 10 karakter.',
            'password.regex' => 'Kata sandi harus mengandung huruf kecil, huruf besar, dan angka.',
        ]);

        $noHp = PhoneNumber::normalize((string) ($data['no_hp'] ?? $data['whatsapp'] ?? ''));
        if ($noHp === '') {
            throw ValidationException::withMessages([
                'whatsapp' => ['Nomor WhatsApp wajib diisi.'],
            ]);
        }

        if (! PhoneNumber::isValidMobile($noHp)) {
            throw ValidationException::withMessages([
                'whatsapp' => ['Format nomor WhatsApp tidak valid.'],
            ]);
        }

        $usernameInput = trim((string) ($data['username'] ?? ''));
        $username = $usernameInput !== '' ? $usernameInput : $noHp;
        $usernameCheck = PhoneNumber::isPhoneLike($username)
            ? PhoneNumber::normalize($username)
            : $username;

        if (User::where('username', $usernameCheck)->exists()) {
            throw ValidationException::withMessages([
                'username' => ['Username atau nomor WhatsApp sudah terdaftar.'],
            ]);
        }

        if (Warga::where('no_hp_hash', PiiHasher::phone($noHp))->exists()) {
            throw ValidationException::withMessages([
                'whatsapp' => ['Nomor WhatsApp sudah terdaftar.'],
            ]);
        }

        $alamat = trim((string) ($data['alamat'] ?? ''));
        if ($alamat === '') {
            $bagian = array_filter([
                ! empty($data['blok']) ? 'Blok '.$data['blok'] : null,
                ! empty($data['nomor_rumah']) ? 'No. '.$data['nomor_rumah'] : null,
                ! empty($data['rt']) ? 'RT '.$data['rt'] : null,
                ! empty($data['rw']) ? 'RW '.$data['rw'] : null,
                $data['detail_tempat_tinggal'] ?? null,
            ]);
            $alamat = $bagian ? implode(', ', $bagian) : 'Alamat belum diisi';
        }

        try {
            $user = DB::transaction(function () use ($data, $usernameCheck, $noHp, $alamat) {
                $user = User::create([
                    'username' => $usernameCheck,
                    'password' => $data['password'],
                    'role' => 'warga',
                    'status' => 'aktif',
                ]);

                Warga::create([
                    'id_user' => $user->id_user,
                    'nama' => $data['nama'],
                    'no_hp' => $noHp,
                    'alamat' => $alamat,
                    'blok' => $data['blok'] ?? null,
                    'nomor_rumah' => $data['nomor_rumah'] ?? null,
                    'rt' => $data['rt'] ?? null,
                    'rw' => $data['rw'] ?? null,
                    'kelurahan' => $data['kelurahan'] ?? 'Baloi Permai',
                    'kecamatan' => $data['kecamatan'] ?? 'Batam Kota',
                    'kota' => $data['kota'] ?? 'Batam',
                    'status_tempat_tinggal' => $data['status_tempat_tinggal'] ?? null,
                    'keterangan_tempat_tinggal' => $data['keterangan_tempat_tinggal'] ?? null,
                    'detail_tempat_tinggal' => $data['detail_tempat_tinggal'] ?? null,
                    'tanggal_gabung' => today(),
                    'status_verifikasi' => Warga::STATUS_MENUNGGU,
                ]);

                return $user;
            });
        } catch (QueryException $e) {
            if ($message = DatabaseError::triggerMessage($e)) {
                return response()->json(['message' => $message], 422);
            }

            throw $e;
        }

        $token = $user->createToken('flutter-app')->plainTextToken;

        AuditLog::record(
            action: 'register',
            objectType: 'user',
            objectId: (string) $user->id_user,
            newValues: ['role' => 'warga', 'status' => 'menunggu'],
            result: 'success',
            httpStatus: 201,
            actorUserId: $user->id_user,
            actorRole: 'warga',
        );

        return response()->json([
            'message' => 'Registrasi berhasil, menunggu verifikasi pengurus.',
            'token' => $token,
            'data' => $this->profile->forUser($user->fresh()),
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'username' => ['nullable', 'string'],
            'whatsapp' => ['nullable', 'string'],
            'no_hp' => ['nullable', 'string'],
            'password' => ['required', 'string'],
        ]);

        $identity = trim((string) ($data['username'] ?? $data['whatsapp'] ?? $data['no_hp'] ?? ''));
        if ($identity === '') {
            throw ValidationException::withMessages([
                'username' => ['Nomor WhatsApp atau username wajib diisi.'],
            ]);
        }

        $kandidat = array_values(array_unique(array_filter([
            $identity,
            PhoneNumber::isPhoneLike($identity) ? PhoneNumber::normalize($identity) : null,
        ])));

        $user = User::whereIn('username', $kandidat)->first();

        // Nomor HP juga boleh dipakai jika username berbeda.
        if (! $user) {
            $warga = Warga::with('user')
                ->whereIn('no_hp_hash', PiiHasher::phoneCandidates($kandidat))
                ->first();
            $user = $warga?->user;
        }

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            AuditLog::record(
                action: 'login_failed',
                objectType: 'auth',
                objectId: PhoneNumber::isPhoneLike($identity)
                    ? PhoneNumber::mask($identity)
                    : $identity,
                result: 'failed',
                httpStatus: 401,
            );

            $request->attributes->set('audit_handled', true);

            throw ValidationException::withMessages([
                'username' => ['Nomor WhatsApp/Username atau kata sandi salah.'],
            ]);
        }

        if (! $user->isActive()) {
            AuditLog::record(
                action: 'login_denied',
                objectType: 'user',
                objectId: (string) $user->id_user,
                result: 'denied',
                httpStatus: 403,
                actorUserId: $user->id_user,
                actorRole: $user->role,
            );

            $request->attributes->set('audit_handled', true);

            throw ValidationException::withMessages([
                'username' => ['Akun ini sedang dinonaktifkan.'],
            ]);
        }

        // Jaga satu sesi aktif per perangkat/aplikasi.
        $user->tokens()->delete();
        $token = $user->createToken('flutter-app')->plainTextToken;

        AuditLog::record(
            action: 'login',
            objectType: 'auth',
            objectId: (string) $user->id_user,
            newValues: ['role' => $user->role],
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        return response()->json([
            'message' => 'Login berhasil',
            'token' => $token,
            'role' => $user->role,
            'verified' => $user->isRole('warga')
                ? (bool) $user->warga?->terverifikasi()
                : true,
            'whatsapp_group_joined' => $user->isRole('warga')
                ? (bool) $user->warga?->sudahGabungGrup()
                : true,
            'status_verifikasi' => $user->warga?->status_verifikasi,
            'data' => $this->profile->forUser($user->fresh()),
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $this->profile->forUser($request->user()),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->currentAccessToken()?->delete();

        AuditLog::record(
            action: 'logout',
            objectType: 'auth',
            objectId: (string) $user->id_user,
            result: 'success',
            httpStatus: 200,
        );

        return response()->json(['message' => 'Logout berhasil']);
    }

    /**
     * GET /api/verifikasi?status=menunggu (pengurus)
     */
    public function verifikasiIndex(Request $request): JsonResponse
    {
        $status = $request->query('status', Warga::STATUS_MENUNGGU);

        $items = Warga::with('user')
            ->when($status !== 'semua', fn ($q) => $q->where('status_verifikasi', $status))
            ->orderBy('id_warga')
            ->get()
            ->map(fn (Warga $w) => $this->wargaPayload($w));

        return response()->json(['data' => $items]);
    }

    /**
     * PATCH /api/verifikasi/{warga} (pengurus)
     */
    public function verifikasiUpdate(Request $request, Warga $warga): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', 'in:menunggu,terverifikasi,ditolak,disetujui'],
        ]);

        $status = $data['status'] === 'disetujui'
            ? Warga::STATUS_TERVERIFIKASI
            : $data['status'];

        $warga->update(['status_verifikasi' => $status]);

        return response()->json([
            'message' => 'Status verifikasi warga diperbarui menjadi '.$status.'.',
            'data' => $this->wargaPayload($warga->fresh()->load('user')),
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function wargaPayload(Warga $w): array
    {
        return [
            'id' => (int) $w->id_warga,
            'id_warga' => (int) $w->id_warga,
            'user_id' => (int) $w->id_user,
            'username' => $w->user?->username,
            'nama' => $w->nama,
            'whatsapp' => $w->no_hp,
            'no_hp' => $w->no_hp,
            'alamat' => $this->profile->alamatLengkap($w),
            'blok' => $w->blok,
            'nomor_rumah' => $w->nomor_rumah,
            'rt' => $w->rt,
            'rw' => $w->rw,
            'kelurahan' => $w->kelurahan,
            'kecamatan' => $w->kecamatan,
            'kota' => $w->kota,
            'status_tempat_tinggal' => $w->status_tempat_tinggal,
            'keterangan_tempat_tinggal' => $w->keterangan_tempat_tinggal,
            'detail_tempat_tinggal' => $w->detail_tempat_tinggal,
            'status_verifikasi' => $w->status_verifikasi,
            'tanggal_gabung' => $w->tanggal_gabung?->toDateString(),
            'created_at' => $w->tanggal_gabung?->toIso8601String(),
        ];
    }
}
