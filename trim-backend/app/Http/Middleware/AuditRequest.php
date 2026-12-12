<?php

namespace App\Http\Middleware;

use App\Models\AuditLog;
use Closure;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Throwable;

class AuditRequest
{
    /**
     * Catat request yang gagal (validasi, 403, 404, 405, 429, 500) dan
     * request terautentikasi yang ditolak (401/403).
     *
     * Beberapa exception (AuthenticationException, ValidationException)
     * dilempar melewati middleware dan baru dirender oleh exception handler,
     * sehingga statusnya harus diturunkan dari exception di blok catch.
     * Controller yang sudah menulis audit sendiri menandai request dengan
     * atribut `audit_handled` agar tidak tercatat dua kali.
     */
    public function handle(Request $request, Closure $next): Response
    {
        try {
            $response = $next($request);
        } catch (Throwable $e) {
            $this->audit($request, $this->statusFor($e));

            throw $e;
        }

        $this->audit($request, $response->getStatusCode());

        return $response;
    }

    private function statusFor(Throwable $e): int
    {
        return match (true) {
            $e instanceof AuthenticationException => 401,
            $e instanceof AuthorizationException => 403,
            $e instanceof ValidationException => 422,
            $e instanceof ModelNotFoundException,
            $e instanceof NotFoundHttpException => 404,
            $e instanceof ThrottleRequestsException => 429,
            $e instanceof HttpExceptionInterface => $e->getStatusCode(),
            default => 500,
        };
    }

    private function audit(Request $request, int $status): void
    {
        if ($request->attributes->get('audit_handled') === true) {
            return;
        }

        $isMutating = in_array($request->method(), ['POST', 'PUT', 'PATCH', 'DELETE'], true);
        $isDenied = in_array($status, [401, 403], true);

        if (! (($isMutating && $status >= 400) || $isDenied)) {
            return;
        }

        try {
            AuditLog::record(
                action: strtolower($request->method()).' '.$request->path(),
                objectType: 'http_request',
                objectId: $request->path(),
                result: 'failed',
                httpStatus: $status,
            );
        } catch (Throwable $auditError) {
            Log::error('Gagal menulis audit request gagal.', [
                'error' => $auditError->getMessage(),
            ]);
        }
    }
}
