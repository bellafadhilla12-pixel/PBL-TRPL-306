<?php

namespace App\Services;

use App\Models\TransaksiPenimbangan;
use App\Models\User;
use App\Models\Warga;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * Satu sumber payload profil warga agar bentuk respons /me, /profile,
 * dan hasil registrasi selalu konsisten.
 */
class WargaProfileService
{
    public function __construct(private SaldoService $saldo) {}

    /**
     * @return array<string, mixed>
     */
    public function forUser(User $user): array
    {
        $user->loadMissing(['warga.saldo', 'pengurus', 'ubs']);

        $payload = [
            'id' => (int) $user->id_user,
            'id_user' => (int) $user->id_user,
            'username' => $user->username,
            'role' => $user->role,
            'status' => $user->status,
            'nama' => $user->username,
            'whatsapp' => null,
            'no_hp' => null,
            'whatsapp_verified' => false,
            'alamat' => null,
            'blok' => null,
            'nomor_rumah' => null,
            'rt' => null,
            'rw' => null,
            'kelurahan' => null,
            'kecamatan' => null,
            'kota' => null,
            'status_tempat_tinggal' => null,
            'keterangan_tempat_tinggal' => null,
            'detail_tempat_tinggal' => null,
            'status_verifikasi' => null,
            'tanggal_gabung' => null,
            'whatsapp_group_link' => null,
            'whatsapp_group_joined' => false,
            'whatsapp_group_joined_at' => null,
            'lama_gabung_bulan' => 0,
            'total_setoran' => 0,
            'total_berat_kg' => 0,
            'saldo' => 0,
            'saldo_tersedia' => 0,
        ];

        if ($user->role === 'warga' && $user->warga) {
            return array_merge($payload, $this->forWarga($user->warga), [
                'id' => (int) $user->id_user,
            ]);
        }

        if ($user->role === 'pengurus' && $user->pengurus) {
            $payload['nama'] = $user->pengurus->nama;
            $payload['whatsapp'] = $user->pengurus->no_hp;
            $payload['no_hp'] = $user->pengurus->no_hp;
            $payload['whatsapp_verified'] = $user->pengurus->whatsapp_verified_at !== null;
        } elseif ($user->role === 'ubs' && $user->ubs) {
            $payload['nama'] = $user->ubs->nama;
            $payload['whatsapp'] = $user->ubs->no_hp;
            $payload['no_hp'] = $user->ubs->no_hp;
            $payload['whatsapp_verified'] = $user->ubs->whatsapp_verified_at !== null;
        }

        return $payload;
    }

    /**
     * @return array<string, mixed>
     */
    public function forWarga(Warga $warga): array
    {
        $saldo = $this->saldo->forWarga($warga);
        $transaksi = $this->transaksiSukses($warga);

        $tanggalGabung = $warga->tanggal_gabung;

        return [
            'id' => (int) $warga->id_warga,
            'id_warga' => (int) $warga->id_warga,
            'id_user' => (int) $warga->id_user,
            'nama' => $warga->nama,
            'whatsapp' => $warga->no_hp,
            'no_hp' => $warga->no_hp,
            'whatsapp_verified' => filled($warga->no_hp),
            'alamat' => $this->alamatLengkap($warga),
            'blok' => $warga->blok,
            'nomor_rumah' => $warga->nomor_rumah,
            'rt' => $warga->rt,
            'rw' => $warga->rw,
            'kelurahan' => $warga->kelurahan,
            'kecamatan' => $warga->kecamatan,
            'kota' => $warga->kota,
            'status_tempat_tinggal' => $warga->status_tempat_tinggal,
            'keterangan_tempat_tinggal' => $warga->keterangan_tempat_tinggal,
            'detail_tempat_tinggal' => $warga->detail_tempat_tinggal,
            'status_verifikasi' => $warga->status_verifikasi,
            'tanggal_gabung' => $tanggalGabung?->toDateString(),
            'whatsapp_group_link' => config('services.whatsapp.group_invite_url'),
            'whatsapp_group_joined' => $warga->sudahGabungGrup(),
            'whatsapp_group_joined_at' => $warga->whatsapp_group_joined_at?->toIso8601String(),
            'lama_gabung_bulan' => $tanggalGabung
                ? max(0, (int) $tanggalGabung->startOfDay()->diffInMonths(Carbon::today()))
                : 0,
            'total_setoran' => $transaksi->count(),
            'total_berat_kg' => round((float) $transaksi->sum('total_berat'), 2),
        ] + $saldo;
    }

    /**
     * Susun alamat tampilan dari kolom terstruktur; nilai `alamat`
     * lama dipakai sebagai fallback bila kolom baru belum terisi.
     */
    public function alamatLengkap(Warga $warga): string
    {
        $bagian = array_filter([
            $warga->blok ? 'Blok '.$warga->blok : null,
            $warga->nomor_rumah ? 'No. '.$warga->nomor_rumah : null,
            $warga->rt ? 'RT '.$warga->rt : null,
            $warga->rw ? 'RW '.$warga->rw : null,
            $warga->detail_tempat_tinggal,
        ]);

        if ($bagian) {
            return implode(', ', $bagian);
        }

        $alamat = trim((string) $warga->alamat);

        return $alamat !== '' ? $alamat : 'Alamat belum diisi';
    }

    /**
     * @return Collection<int, TransaksiPenimbangan>
     */
    private function transaksiSukses(Warga $warga): Collection
    {
        return TransaksiPenimbangan::query()
            ->whereHas('antrian', fn ($q) => $q->where('id_warga', $warga->id_warga))
            ->where('status', 'sukses')
            ->get(['id_transaksi', 'total_berat']);
    }
}
