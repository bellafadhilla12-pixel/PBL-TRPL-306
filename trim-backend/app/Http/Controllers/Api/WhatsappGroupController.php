<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Services\WargaProfileService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WhatsappGroupController extends Controller
{
    public function __construct(private WargaProfileService $profile) {}

    /**
     * POST /api/warga/whatsapp-group/join
     *
     * WhatsApp tidak menyediakan API untuk memeriksa keanggotaan grup,
     * jadi status "sudah bergabung" dicatat dari konfirmasi warga.
     */
    public function join(Request $request): JsonResponse
    {
        $user = $request->user();
        $warga = $user->warga;

        abort_unless($warga, 403, 'Fitur ini hanya untuk warga.');

        if (! $warga->sudahGabungGrup()) {
            $warga->update(['whatsapp_group_joined_at' => now()]);
        }

        AuditLog::record(
            action: 'whatsapp_group_joined',
            objectType: 'warga',
            objectId: (string) $warga->id_warga,
            result: 'success',
            httpStatus: 200,
            actorUserId: $user->id_user,
            actorRole: $user->role,
        );

        return response()->json([
            'message' => 'Konfirmasi bergabung grup WhatsApp tersimpan.',
            'data' => $this->profile->forUser($user->fresh()),
        ]);
    }
}
