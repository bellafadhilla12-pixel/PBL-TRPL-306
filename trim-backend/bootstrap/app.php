<?php

use App\Http\Middleware\AuditRequest;
use App\Http\Middleware\EnsureWargaVerified;
use App\Http\Middleware\EnsureWhatsappGroupJoined;
use App\Http\Middleware\ForceJsonRequest;
use App\Http\Middleware\RoleMiddleware;
use App\Models\AuditLog;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'role' => RoleMiddleware::class,
            'warga.verified' => EnsureWargaVerified::class,
            'warga.group' => EnsureWhatsappGroupJoined::class,
        ]);

        $middleware->api(
            append: [AuditRequest::class],
            prepend: [ForceJsonRequest::class],
        );
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        // AuthenticationException dilempar sebelum AuditRequest berjalan,
        // sehingga 401 tanpa token dicatat di sini (F-06).
        $exceptions->render(function (AuthenticationException $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }

            try {
                AuditLog::record(
                    action: strtolower($request->method()).' '.$request->path(),
                    objectType: 'http_request',
                    objectId: $request->path(),
                    result: 'failed',
                    httpStatus: 401,
                );
            } catch (Throwable $auditError) {
                Log::error('Gagal menulis audit 401.', [
                    'error' => $auditError->getMessage(),
                ]);
            }

            return null;
        });
    })->create();
