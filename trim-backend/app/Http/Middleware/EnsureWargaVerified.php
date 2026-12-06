<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Blokir fitur warga selama status verifikasi masih menunggu/ditolak.
 * Pengurus dan UBS tidak terpengaruh. Endpoint /me dan /logout tetap
 * terbuka agar aplikasi dapat memantau perubahan status.
 */
class EnsureWargaVerified
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && $user->isRole('warga') && ! $user->warga?->terverifikasi()) {
            return response()->json([
                'message' => 'Akun Anda belum diverifikasi pengurus.',
                'code' => 'warga_unverified',
                'status_verifikasi' => $user->warga?->status_verifikasi,
            ], 403);
        }

        return $next($request);
    }
}
