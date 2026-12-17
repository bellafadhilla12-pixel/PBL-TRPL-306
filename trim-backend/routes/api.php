<?php

use App\Http\Controllers\Api\AntreanController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\DompetController;
use App\Http\Controllers\Api\EdukasiController;
use App\Http\Controllers\Api\JadwalController;
use App\Http\Controllers\Api\KatalogController;
use App\Http\Controllers\Api\PasswordResetController;
use App\Http\Controllers\Api\PasswordResetLinkController;
use App\Http\Controllers\Api\PengumumanController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\RekapController;
use App\Http\Controllers\Api\TransaksiController;
use App\Http\Controllers\Api\WhatsappGroupController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| TRIM API (database: trimset)
|--------------------------------------------------------------------------
| Semua endpoint di file ini otomatis berawalan /api.
*/

Route::get('/health', fn () => response()->json([
    'status' => 'ok',
    'service' => 'TRIM API',
    'database' => 'trimset',
    'time' => now()->toIso8601String(),
]));

// ---------------------------------------------------------------------
// Publik
// ---------------------------------------------------------------------
Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/warga/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:5,1');
Route::post('/password/forgot', [PasswordResetController::class, 'forgot'])->middleware('throttle:5,1');
Route::post('/password/reset', [PasswordResetController::class, 'reset'])->middleware('throttle:10,1');

Route::get('/jadwal', [JadwalController::class, 'index']);
Route::get('/jadwal/{id}/slot', [JadwalController::class, 'slot']);
Route::get('/pengumuman', [PengumumanController::class, 'index']);
Route::get('/edukasi', [EdukasiController::class, 'index']);
Route::get('/katalog', [KatalogController::class, 'index']);
Route::get('/kategori', [KatalogController::class, 'kategori']);

// ---------------------------------------------------------------------
// Semua role yang sudah login
// ---------------------------------------------------------------------
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // Profil warga + ganti nomor WhatsApp (OTP).
    Route::get('/profile', [ProfileController::class, 'show']);
    Route::post('/profile/whatsapp/request', [ProfileController::class, 'requestWhatsappChange'])
        ->middleware('throttle:5,1');
    Route::patch('/profile/whatsapp', [ProfileController::class, 'confirmWhatsappChange'])
        ->middleware('throttle:10,1');

    // Tautan reset sandi sekali pakai untuk pengurus/UBS (nomor terverifikasi).
    Route::post('/profile/password-reset-link', [PasswordResetLinkController::class, 'send'])
        ->middleware('throttle:3,1');

    // Konfirmasi bergabung grup WhatsApp resmi (wajib sudah terverifikasi).
    Route::post('/warga/whatsapp-group/join', [WhatsappGroupController::class, 'join'])
        ->middleware(['role:warga', 'warga.verified']);

    // Warga: wajib terverifikasi dan sudah bergabung grup WhatsApp.
    Route::middleware(['warga.verified', 'warga.group'])->group(function () {
        Route::get('/antrean/saya', [AntreanController::class, 'mine']);
        Route::post('/antrean', [AntreanController::class, 'store']);
        Route::delete('/antrean/{antrian}', [AntreanController::class, 'cancel']);

        Route::get('/dompet', [DompetController::class, 'show']);
        Route::get('/pencairan', [DompetController::class, 'pencairanIndex']);
        Route::patch('/pencairan/{pencairan}/batal', [DompetController::class, 'batalkan'])->middleware('role:warga');
        Route::post('/pencairan', [DompetController::class, 'storePencairan']);

        // Warga melihat miliknya, pengurus/UBS melihat semua.
        Route::get('/transaksi', [TransaksiController::class, 'index']);
        Route::get('/transaksi/{transaksi}', [TransaksiController::class, 'show']);
    });

    // -----------------------------------------------------------------
    // Khusus pengurus
    // -----------------------------------------------------------------
    Route::middleware('role:pengurus')->group(function () {
        Route::get('/verifikasi', [AuthController::class, 'verifikasiIndex']);
        Route::patch('/verifikasi/{warga}', [AuthController::class, 'verifikasiUpdate']);

        Route::post('/pengumuman', [PengumumanController::class, 'store']);
        Route::patch('/pengumuman/{pengumuman}', [PengumumanController::class, 'update']);
        Route::delete('/pengumuman/{pengumuman}', [PengumumanController::class, 'destroy']);

        Route::post('/edukasi', [EdukasiController::class, 'store']);
        Route::patch('/edukasi/{edukasi}', [EdukasiController::class, 'update']);
        Route::delete('/edukasi/{edukasi}', [EdukasiController::class, 'destroy']);

        Route::post('/jadwal', [JadwalController::class, 'store']);
        Route::patch('/jadwal/{jenis}/{id}', [JadwalController::class, 'update']);
        Route::delete('/jadwal/{jenis}/{id}', [JadwalController::class, 'destroy']);

        Route::get('/antrean', [AntreanController::class, 'index']);
        Route::patch('/antrean/{antrian}/status', [AntreanController::class, 'updateStatus']);

        Route::get('/warga/{warga}/saldo', [DompetController::class, 'saldoWarga']);

        Route::post('/katalog', [KatalogController::class, 'store']);
        Route::patch('/katalog/{katalog}', [KatalogController::class, 'update']);
        Route::delete('/katalog/{katalog}', [KatalogController::class, 'destroy']);

        Route::post('/transaksi', [TransaksiController::class, 'store']);
        Route::patch('/transaksi/{transaksi}/batal', [TransaksiController::class, 'batal']);

        Route::patch('/pencairan/{pencairan}/setujui', [DompetController::class, 'setujui']);
        Route::patch('/pencairan/{pencairan}/selesai', [DompetController::class, 'selesai']);
        Route::patch('/pencairan/{pencairan}/tolak', [DompetController::class, 'tolak']);

        // Foto katalog (galeri); upload/hapus via POST/DELETE.
        Route::post('/katalog/{katalog}/foto', [KatalogController::class, 'uploadFoto']);
        Route::delete('/katalog/{katalog}/foto', [KatalogController::class, 'hapusFoto']);
    });

    // -----------------------------------------------------------------
    // Pengurus & UBS
    // -----------------------------------------------------------------
    Route::middleware('role:pengurus,ubs')->group(function () {
        Route::get('/rekap/sampah', [RekapController::class, 'sampah']);
        Route::get('/rekap/kas', [RekapController::class, 'kas']);
        Route::get('/rekap/gabungan', [RekapController::class, 'gabungan']);
    });
});
