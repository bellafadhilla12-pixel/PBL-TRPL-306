<?php

namespace Tests\Unit;

use App\Support\KategoriSampah;
use PHPUnit\Framework\TestCase;

class KategoriSampahTest extends TestCase
{
    /**
     * Data harga nyata pada trimset: setiap item harus masuk kelompok
     * yang benar agar chip filter katalog tidak kosong.
     */
    public function test_memetakan_seluruh_item_harga_ke_kelompok(): void
    {
        $harapan = [
            'Gelas cup bening bersih' => KategoriSampah::PLASTIK,
            'Gelas cup bening kotor' => KategoriSampah::PLASTIK,
            'Botol plastik bersih' => KategoriSampah::PLASTIK,
            'Botol plastik kotor' => KategoriSampah::PLASTIK,
            'Ember' => KategoriSampah::PLASTIK,
            'Tutup galon' => KategoriSampah::PLASTIK,
            'Tutup botol' => KategoriSampah::PLASTIK,
            'Kresek/kantong asoy warna-warni' => KategoriSampah::PLASTIK,
            'Ember hitam' => KategoriSampah::PLASTIK,
            'Kaset CD' => KategoriSampah::PLASTIK,
            'HDPE' => KategoriSampah::PLASTIK,
            'Gelas cup warna' => KategoriSampah::PLASTIK,
            'Aki bekas' => KategoriSampah::LIMBAH,
            'Kaleng alka (aluminium)' => KategoriSampah::LOGAM,
            'Besi kropos' => KategoriSampah::LOGAM,
            'ALMA (aluminium)' => KategoriSampah::LOGAM,
            'Karton/kardus' => KategoriSampah::KERTAS_KARDUS,
            'Buku paket pelajaran' => KategoriSampah::KERTAS_KARDUS,
            'HVS (kertas putih)' => KategoriSampah::KERTAS_KARDUS,
            'Kertas padat' => KategoriSampah::KERTAS_KARDUS,
            'Koran bekas' => KategoriSampah::KERTAS_KARDUS,
            'Minyak jelantah' => KategoriSampah::LIMBAH,
        ];

        foreach ($harapan as $nama => $kelompok) {
            $this->assertSame($kelompok, KategoriSampah::kelompok($nama), $nama);
        }

        $this->assertCount(4, array_unique(array_values($harapan)));
    }

    public function test_memberi_label_dan_urutan_tampilan(): void
    {
        $this->assertSame('Plastik', KategoriSampah::label(KategoriSampah::PLASTIK));
        $this->assertSame('Logam', KategoriSampah::label(KategoriSampah::LOGAM));
        $this->assertSame('Kertas & Kardus', KategoriSampah::label(KategoriSampah::KERTAS_KARDUS));
        $this->assertSame('Limbah', KategoriSampah::label(KategoriSampah::LIMBAH));
        $this->assertSame('Lainnya', KategoriSampah::label(KategoriSampah::LAINNYA));
        $this->assertSame('Lainnya', KategoriSampah::label('TIDAK_DIKENAL'));

        $this->assertSame([
            KategoriSampah::PLASTIK,
            KategoriSampah::LOGAM,
            KategoriSampah::KERTAS_KARDUS,
            KategoriSampah::LIMBAH,
            KategoriSampah::LAINNYA,
        ], KategoriSampah::urutan());
    }

    public function test_kata_kunci_tidak_dikenal_masuk_lainnya(): void
    {
        $this->assertSame(KategoriSampah::LAINNYA, KategoriSampah::kelompok('Sampah organik'));
    }
}
