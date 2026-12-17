<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\Sanctum;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class KatalogControllerTest extends TestCase
{
    use CreatesMinimalSchema;

    protected function setUp(): void
    {
        parent::setUp();

        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', DB::connection()->getDatabaseName());

        $this->buatSkemaMinimal();

        Schema::create('kategori_sampah', function (Blueprint $table): void {
            $table->increments('id_kategori');
            $table->string('nama_kategori', 100);
            $table->text('deskripsi')->nullable();
            $table->decimal('harga_per_kg', 10, 2);
            $table->string('status')->default('aktif');
            $table->string('foto')->nullable();
        });
    }

    public function test_migration_backfills_legacy_groups_on_both_endpoints(): void
    {
        $items = ['Aki botol' => 'LIMBAH', 'Besi' => 'LOGAM', 'Ember' => 'PLASTIK', 'Kardus' => 'KERTAS/KARDUS', 'Residu' => 'LAINNYA'];
        foreach ($items as $name => $group) {
            DB::table('kategori_sampah')->insert(['nama_kategori' => $name, 'harga_per_kg' => 500]);
        }

        $this->migrateCatalog();

        foreach (['/api/katalog', '/api/kategori'] as $url) {
            $response = $this->getJson($url)->assertOk()->assertJsonCount(5, 'data');
            foreach (array_values($items) as $index => $group) {
                $response->assertJsonPath("data.{$index}.kelompok", $group);
            }
        }
    }

    public function test_post_saves_explicit_group_and_both_endpoints_use_it(): void
    {
        $this->migrateCatalog();
        $this->authenticatePengurus();

        $this->postJson('/api/katalog', ['nama_kategori' => 'Botol kaca', 'kelompok' => 'LAINNYA', 'harga_per_kg' => 500])
            ->assertCreated()->assertJsonPath('data.kelompok', 'LAINNYA');

        $this->assertDatabaseHas('kategori_sampah', ['nama_kategori' => 'Botol kaca', 'kelompok' => 'LAINNYA']);
        foreach (['/api/katalog', '/api/kategori'] as $url) {
            $this->getJson($url)->assertOk()->assertJsonPath('data.0.kelompok', 'LAINNYA')
                ->assertJsonPath('data.0.kelompok_label', 'Lainnya');
        }
    }

    public function test_post_infers_group_if_omitted(): void
    {
        $this->migrateCatalog();
        $this->authenticatePengurus();

        $this->postJson('/api/katalog', ['nama_sampah' => 'Besi', 'harga_per_kg' => 500])
            ->assertCreated()->assertJsonPath('data.kelompok', 'LOGAM');

        $this->assertDatabaseHas('kategori_sampah', ['nama_kategori' => 'Besi', 'kelompok' => 'LOGAM']);
    }

    public function test_patch_preserves_group_on_rename_and_accepts_explicit_change(): void
    {
        $this->migrateCatalog();
        $this->authenticatePengurus();
        $id = DB::table('kategori_sampah')->insertGetId(['nama_kategori' => 'Ember', 'kelompok' => 'PLASTIK', 'harga_per_kg' => 500]);

        $this->patchJson("/api/katalog/{$id}", ['nama_kategori' => 'Kaleng'])
            ->assertOk()->assertJsonPath('data.kelompok', 'PLASTIK');
        $this->assertDatabaseHas('kategori_sampah', ['id_kategori' => $id, 'nama_kategori' => 'Kaleng', 'kelompok' => 'PLASTIK']);

        $this->patchJson("/api/katalog/{$id}", ['kelompok' => 'LOGAM'])
            ->assertOk()->assertJsonPath('data.kelompok_label', 'Logam');
        $this->assertDatabaseHas('kategori_sampah', ['id_kategori' => $id, 'kelompok' => 'LOGAM']);
    }

    public function test_post_and_patch_return_422_for_invalid_group(): void
    {
        $this->migrateCatalog();
        $this->authenticatePengurus();
        $id = DB::table('kategori_sampah')->insertGetId(['nama_kategori' => 'Ember', 'kelompok' => 'PLASTIK', 'harga_per_kg' => 500]);

        $this->postJson('/api/katalog', ['nama_kategori' => 'Kaleng', 'kelompok' => 'ORGANIK', 'harga_per_kg' => 500])
            ->assertUnprocessable()->assertJsonValidationErrors('kelompok');
        $this->patchJson("/api/katalog/{$id}", ['kelompok' => null])
            ->assertUnprocessable()->assertJsonValidationErrors('kelompok');

        $this->assertDatabaseCount('kategori_sampah', 1);
        $this->assertDatabaseHas('kategori_sampah', ['id_kategori' => $id, 'kelompok' => 'PLASTIK']);
    }

    private function migrateCatalog(): void
    {
        $migration = require database_path('migrations/2026_12_17_001601_add_kelompok_to_kategori_sampah_table.php');
        $migration->up();
    }

    private function authenticatePengurus(): void
    {
        Sanctum::actingAs(new User(['role' => 'pengurus', 'status' => 'aktif']));
    }
}
