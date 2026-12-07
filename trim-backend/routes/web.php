<?php

use App\Http\Controllers\ResetPasswordLinkWebController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Halaman form sandi baru yang dibuka dari tautan WhatsApp.
Route::get('/reset-password/{idToken}/{token}', [ResetPasswordLinkWebController::class, 'show'])
    ->name('password.reset-link');

Route::post('/reset-password/{idToken}/{token}', [ResetPasswordLinkWebController::class, 'update'])
    ->middleware('throttle:10,1')
    ->name('password.reset-link.update');
