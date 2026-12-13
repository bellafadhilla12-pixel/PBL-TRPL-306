<?php

namespace Tests\Feature;

use App\Models\Warga;
use App\Support\PiiHasher;
use Illuminate\Support\Facades\DB;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class WargaPhoneEncryptionTest extends TestCase
{
    use CreatesMinimalSchema;

    protected function setUp(): void
    {
        parent::setUp();

        $this->buatSkemaMinimal();
    }

    public function test_nomor_disimpan_sebagai_ciphertext_dan_blind_index(): void
    {
        $warga = Warga::create([
            'id_user' => 1,
            'nama' => 'Warga Uji',
            'no_hp' => '0812-3456-7890',
        ]);

        $raw = DB::table('warga')->where('id_warga', $warga->id_warga)->first();

        $this->assertNotSame('0812-3456-7890', $raw->no_hp);
        $this->assertNotSame('081234567890', $raw->no_hp);
        $this->assertSame(
            PiiHasher::phone('081234567890'),
            $raw->no_hp_hash,
        );

        $this->assertSame('081234567890', $warga->fresh()->no_hp);
    }

    public function test_blind_index_deterministik_untuk_format_berbeda(): void
    {
        $this->assertSame(
            PiiHasher::phone('081234567890'),
            PiiHasher::phone('+62 812-3456-7890'),
        );
    }

    public function test_perubahan_nomor_lewat_model_menyinkronkan_hash(): void
    {
        $warga = Warga::create([
            'id_user' => 1,
            'nama' => 'Warga Uji',
            'no_hp' => '081200000001',
        ]);

        $warga->no_hp = '081200000002';
        $warga->save();

        $raw = DB::table('warga')->where('id_warga', $warga->id_warga)->first();

        $this->assertSame(
            PiiHasher::phone('081200000002'),
            $raw->no_hp_hash,
        );
        $this->assertSame('081200000002', $warga->fresh()->no_hp);
    }
}
