<?php

namespace App\Providers;

use App\Models\Antrian;
use App\Models\DetailTransaksi;
use App\Models\JadwalPencairan;
use App\Models\JadwalPenimbangan;
use App\Models\KategoriSampah;
use App\Models\Pencairan;
use App\Models\Pengumuman;
use App\Models\Pengurus;
use App\Models\Saldo;
use App\Models\TransaksiPenimbangan;
use App\Models\Ubs;
use App\Models\User;
use App\Models\Warga;
use App\Observers\AuditObserver;
use App\Services\WhatsApp\FonnteGateway;
use App\Services\WhatsApp\LogGateway;
use App\Services\WhatsApp\MetaCloudGateway;
use App\Services\WhatsApp\WhatsAppGateway;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        // Gateway dipilih lewat config. Meta Cloud API dipakai bila
        // kredensial resmi tersedia; Fonnte tetap didukung sebagai
        // alternatif; selain itu gateway log agar OTP tetap dapat diuji.
        $this->app->singleton(WhatsAppGateway::class, function ($app): WhatsAppGateway {
            $config = $app['config']->get('services.whatsapp', []);
            $driver = $config['driver'] ?? 'log';

            if ($driver === 'meta') {
                $meta = $config['meta'] ?? [];

                if (filled($meta['access_token'] ?? null) && filled($meta['phone_number_id'] ?? null)) {
                    return new MetaCloudGateway(
                        phoneNumberId: (string) $meta['phone_number_id'],
                        accessToken: (string) $meta['access_token'],
                        apiVersion: (string) ($meta['api_version'] ?? 'v23.0'),
                        otpTemplate: (string) ($meta['otp_template'] ?? 'otp_verification'),
                        otpLanguage: (string) ($meta['otp_language'] ?? 'id'),
                    );
                }
            }

            if ($driver === 'fonnte' && filled($config['token'] ?? null)) {
                return new FonnteGateway(
                    (string) ($config['base_url'] ?? 'https://api.fonnte.com'),
                    (string) $config['token'],
                );
            }

            return new LogGateway;
        });
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Audit trail level aplikasi. Saldo yang diubah trigger database
        // tidak memicu event Eloquent; perubahan saldo tetap dapat
        // ditelusuri dari transaksi/pencairan yang memicunya.
        $auditedModels = [
            User::class,
            Warga::class,
            Pengurus::class,
            Ubs::class,
            Saldo::class,
            KategoriSampah::class,
            Pengumuman::class,
            JadwalPenimbangan::class,
            JadwalPencairan::class,
            Antrian::class,
            TransaksiPenimbangan::class,
            DetailTransaksi::class,
            Pencairan::class,
        ];

        foreach ($auditedModels as $model) {
            $model::observe(AuditObserver::class);
        }
    }
}
