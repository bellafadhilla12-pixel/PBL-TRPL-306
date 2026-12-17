<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\Sanctum;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class EdukasiFlowTest extends TestCase
{
    use CreatesMinimalSchema;

    public function test_materi_yang_dinonaktifkan_hilang_dari_daftar_default(): void
    {
        $this->buatSkemaMinimal();
        Schema::create('edukasi', function (Blueprint $table): void {
            $table->increments('id_edukasi');
            $table->unsignedInteger('id_pengurus');
            $table->string('judul');
            $table->string('kategori');
            $table->text('deskripsi');
            $table->string('status');
            $table->timestamps();
        });

        $user = User::forceCreate(['username' => 'pengurus-uji', 'password' => 'unused', 'role' => 'pengurus', 'status' => 'aktif']);
        DB::table('pengurus')->insert(['id_user' => $user->getKey(), 'nama' => 'Pengurus Uji']);
        Sanctum::actingAs($user);

        $id = $this->postJson('/api/edukasi', [
            'judul' => 'Panduan memilah sampah',
            'kategori' => 'Organik',
            'deskripsi' => 'Pisahkan sampah organik.',
        ])->assertCreated()->json('data.id');

        $this->getJson('/api/edukasi')->assertOk()->assertJsonPath('data.0.id', $id);
        $this->deleteJson("/api/edukasi/{$id}")->assertOk();
        $this->getJson('/api/edukasi')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/edukasi?status=aktif')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/edukasi?semua=1')->assertOk()->assertJsonPath('data.0.status', 'nonaktif');
        $this->getJson('/api/edukasi?status=nonaktif')->assertOk()->assertJsonPath('data.0.id', $id);
    }
}
