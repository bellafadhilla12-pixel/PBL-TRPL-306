<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Blokir fitur utama warga sampai warga mengonfirmasi sudah bergabung
 * ke grup WhatsApp resmi. Pengurus dan UBS tidak terpengaruh.
 */
class EnsureWhatsappGroupJoined
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && $user->isRole('warga') && ! $user->warga?->sudahGabungGrup()) {
            return response()->json([
                'message' => 'Gabung grup WhatsApp resmi terlebih dahulu.',
                'code' => 'whatsapp_group_required',
                'whatsapp_group_link' => config('services.whatsapp.group_invite_url'),
            ], 403);
        }

        return $next($request);
    }
}
