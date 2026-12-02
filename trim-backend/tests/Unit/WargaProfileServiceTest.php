<?php

namespace Tests\Unit;

use App\Models\Warga;
use App\Services\SaldoService;
use App\Services\WargaProfileService;
use Tests\TestCase;

class WargaProfileServiceTest extends TestCase
{
    private WargaProfileService $service;

    protected function setUp(): void
    {
        parent::setUp();

        $this->service = new WargaProfileService(new SaldoService);
    }

    public function test_menyusun_alamat_dari_kolom_terstruktur(): void
    {
        $warga = new Warga([
            'blok' => 'J',
            'nomor_rumah' => '21',
            'rt' => '03',
            'rw' => '05',
            'detail_tempat_tinggal' => 'Kamar 1',
        ]);

        $this->assertSame(
            'Blok J, No. 21, RT 03, RW 05, Kamar 1',
            $this->service->alamatLengkap($warga),
        );
    }

    public function test_mengabaikan_kolom_terstruktur_yang_kosong(): void
    {
        $warga = new Warga([
            'blok' => 'A',
            'nomor_rumah' => null,
            'rt' => '01',
            'rw' => '',
        ]);

        $this->assertSame('Blok A, RT 01', $this->service->alamatLengkap($warga));
    }

    public function test_memberi_fallback_saat_alamat_belum_diisi(): void
    {
        $warga = new Warga;

        $this->assertSame('Alamat belum diisi', $this->service->alamatLengkap($warga));
    }
}
