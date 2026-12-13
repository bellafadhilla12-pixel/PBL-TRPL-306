<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Pastikan seluruh request /api/* selalu diperlakukan sebagai JSON.
 *
 * Tanpa ini, request tanpa header `Accept: application/json` membuat
 * AuthenticationException/ValidationException dirender sebagai redirect
 * (dan gagal dengan "Route [login] not defined" -> HTTP 500 + stack trace).
 */
class ForceJsonRequest
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->is('api/*')) {
            $request->headers->set('Accept', 'application/json');
        }

        return $next($request);
    }
}
