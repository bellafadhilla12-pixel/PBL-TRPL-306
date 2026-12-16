<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Warga;
use App\Services\SaldoService;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class JadwalCancellationTest extends TestCase
{
    use CreatesMinimalSchema;

    protected function setUp(): void
    {
        parent::setUp();

        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', DB::connection()->getDatabaseName());

        $this->buatSkemaMinimal();

        Schema::create('jadwal_penimbangan', function (Blueprint $table): void {
            $table->increments('id_jadwal');
            $table->unsignedInteger('id_pengurus');
            $table->date('tanggal_penimbangan');
            $table->time('waktu_mulai');
            $table->time('waktu_selesai');
            $table->integer('kuota');
            $table->string('status')->default('aktif');
        });

        Schema::create('jadwal_pencairan', function (Blueprint $table): void {
            $table->increments('id_jadwal_pencairan');
            $table->unsignedInteger('id_pengurus');
            $table->date('tanggal_pencairan');
            $table->date('batas_pendaftaran');
            $table->integer('kuota');
            $table->string('status')->default('aktif');
        });

        Schema::create('antrian', function (Blueprint $table): void {
            $table->increments('id_antrian');
            $table->unsignedInteger('id_warga');
            $table->unsignedInteger('id_jadwal');
            $table->integer('no_antrian');
            $table->timestamp('waktu_daftar')->nullable();
            $table->string('status')->default('menunggu');
            $table->unique(['id_warga', 'id_jadwal']);
            $table->unique(['id_jadwal', 'no_antrian']);
        });

        Schema::create('pencairan', function (Blueprint $table): void {
            $table->increments('id_pencairan');
            $table->unsignedInteger('id_warga');
            $table->unsignedInteger('id_jadwal_pencairan');
            $table->unsignedInteger('id_pengurus')->nullable();
            $table->timestamp('tanggal_pengajuan')->nullable();
            $table->timestamp('tanggal_pencairan')->nullable();
            $table->decimal('jumlah', 15, 2);
            $table->text('catatan')->nullable();
            $table->string('status')->default('diajukan');
            $table->unique(['id_warga', 'id_jadwal_pencairan']);
        });

        Schema::create('transaksi_penimbangan', function (Blueprint $table): void {
            $table->increments('id_transaksi');
            $table->unsignedInteger('id_antrian')->unique();
            $table->unsignedInteger('id_pengurus')->nullable();
            $table->timestamp('tanggal_transaksi')->nullable();
            $table->decimal('total_berat', 15, 2)->default(0);
            $table->decimal('total_nilai', 15, 2)->default(0);
            $table->string('status')->default('sukses');
        });

        Schema::create('saldo', function (Blueprint $table): void {
            $table->increments('id_saldo');
            $table->unsignedInteger('id_warga')->unique();
            $table->decimal('saldo_terakhir', 15, 2)->default(0);
        });
    }

    public function test_database_testing_terisolasi(): void
    {
        $this->assertSame('sqlite', DB::connection()->getDriverName());
        $this->assertSame(':memory:', DB::connection()->getDatabaseName());

        $this->assertTrue(Schema::hasTable('jadwal_penimbangan'));
        $this->assertTrue(Schema::hasTable('jadwal_pencairan'));
        $this->assertTrue(Schema::hasTable('antrian'));
        $this->assertTrue(Schema::hasTable('pencairan'));
        $this->assertTrue(Schema::hasTable('transaksi_penimbangan'));
        $this->assertTrue(Schema::hasTable('saldo'));
    }

    public function test_jadwal_penimbangan_tanpa_pendaftar_dapat_dibatalkan(): void
    {
        $user = User::create([
            'username' => 'pengurus_test',
            'password' => 'password-testing',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        $idPengurus = DB::table('pengurus')->insertGetId([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus Testing',
        ]);

        $idJadwal = DB::table('jadwal_penimbangan')->insertGetId([
            'id_pengurus' => $idPengurus,
            'tanggal_penimbangan' => now()->addDay()->toDateString(),
            'waktu_mulai' => '09:00:00',
            'waktu_selesai' => '12:00:00',
            'kuota' => 30,
            'status' => 'aktif',
        ]);

        $token = $user->createToken('feature-test')->plainTextToken;

        $this->withToken($token)
            ->deleteJson('/api/jadwal/timbangan/'.$idJadwal)
            ->assertOk()
            ->assertJsonPath('message', 'Jadwal berhasil dibatalkan.');

        $this->assertDatabaseHas('jadwal_penimbangan', [
            'id_jadwal' => $idJadwal,
            'status' => 'batal',
        ]);

        $this->assertDatabaseCount('jadwal_penimbangan', 1);
    }

    public function test_jadwal_belum_penuh_dan_antrean_dapat_dibatalkan(): void
    {
        $user = User::create([
            'username' => 'pengurus_test',
            'password' => 'password-testing',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        $idPengurus = DB::table('pengurus')->insertGetId([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus Testing',
        ]);

        $wargaUser = User::create([
            'username' => 'warga_test',
            'password' => 'password-testing',
            'role' => 'warga',
            'status' => 'aktif',
        ]);

        $idWarga = DB::table('warga')->insertGetId([
            'id_user' => $wargaUser->id_user,
            'nama' => 'Warga Testing',
            'status_verifikasi' => 'terverifikasi',
        ]);

        $idJadwal = DB::table('jadwal_penimbangan')->insertGetId([
            'id_pengurus' => $idPengurus,
            'tanggal_penimbangan' => now()->addDay()->toDateString(),
            'waktu_mulai' => '09:00:00',
            'waktu_selesai' => '12:00:00',
            'kuota' => 30,
            'status' => 'aktif',
        ]);

        $idAntrean = DB::table('antrian')->insertGetId([
            'id_warga' => $idWarga,
            'id_jadwal' => $idJadwal,
            'no_antrian' => 1,
            'waktu_daftar' => now(),
            'status' => 'menunggu',
        ]);

        $token = $user->createToken('feature-test')->plainTextToken;

        $this->withToken($token)
            ->deleteJson('/api/jadwal/timbangan/'.$idJadwal)
            ->assertOk();

        $this->assertDatabaseHas('jadwal_penimbangan', [
            'id_jadwal' => $idJadwal,
            'status' => 'batal',
        ]);

        $this->assertDatabaseHas('antrian', [
            'id_antrian' => $idAntrean,
            'status' => 'batal',
        ]);

        $this->assertDatabaseCount('jadwal_penimbangan', 1);
        $this->assertDatabaseCount('antrian', 1);
    }

    private function siapkanDataJadwal(int $kuota = 30): array
    {
        $user = User::create([
            'username' => 'pengurus_test',
            'password' => 'password-testing',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        $idPengurus = DB::table('pengurus')->insertGetId([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus Testing',
        ]);

        $wargaUser = User::create([
            'username' => 'warga_test',
            'password' => 'password-testing',
            'role' => 'warga',
            'status' => 'aktif',
        ]);

        $idWarga = DB::table('warga')->insertGetId([
            'id_user' => $wargaUser->id_user,
            'nama' => 'Warga Testing',
            'status_verifikasi' => 'terverifikasi',
            'whatsapp_group_joined_at' => now(),
        ]);

        $idJadwal = DB::table('jadwal_penimbangan')->insertGetId([
            'id_pengurus' => $idPengurus,
            'tanggal_penimbangan' => now()->addDay()->toDateString(),
            'waktu_mulai' => '09:00:00',
            'waktu_selesai' => '12:00:00',
            'kuota' => $kuota,
            'status' => 'aktif',
        ]);

        $idAntrean = DB::table('antrian')->insertGetId([
            'id_warga' => $idWarga,
            'id_jadwal' => $idJadwal,
            'no_antrian' => 1,
            'waktu_daftar' => now(),
            'status' => 'menunggu',
        ]);

        return [
            'user' => $user,
            'wargaUser' => $wargaUser,
            'idPengurus' => $idPengurus,
            'idWarga' => $idWarga,
            'idJadwal' => $idJadwal,
            'idAntrean' => $idAntrean,
            'token' => $user->createToken('feature-test')->plainTextToken,
        ];
    }

    public function test_jadwal_dengan_kuota_penuh_tidak_dapat_dibatalkan(): void
    {
        $data = $this->siapkanDataJadwal(1);

        $this->withToken($data['token'])
            ->deleteJson('/api/jadwal/timbangan/'.$data['idJadwal'])
            ->assertStatus(422)
            ->assertJsonValidationErrors('kuota');

        $this->assertDatabaseHas('jadwal_penimbangan', [
            'id_jadwal' => $data['idJadwal'],
            'status' => 'aktif',
        ]);

        $this->assertDatabaseHas('antrian', [
            'id_antrian' => $data['idAntrean'],
            'status' => 'menunggu',
        ]);
    }

    public function test_jadwal_dengan_transaksi_tidak_dapat_dibatalkan(): void
    {
        $data = $this->siapkanDataJadwal();

        DB::table('transaksi_penimbangan')->insert([
            'id_antrian' => $data['idAntrean'],
            'id_pengurus' => $data['idPengurus'],
            'tanggal_transaksi' => now(),
            'total_berat' => 5,
            'total_nilai' => 15000,
            'status' => 'sukses',
        ]);

        $this->withToken($data['token'])
            ->deleteJson('/api/jadwal/timbangan/'.$data['idJadwal'])
            ->assertStatus(422)
            ->assertJsonValidationErrors('jadwal');

        $this->assertDatabaseHas('jadwal_penimbangan', [
            'id_jadwal' => $data['idJadwal'],
            'status' => 'aktif',
        ]);

        $this->assertDatabaseCount('transaksi_penimbangan', 1);
    }

    public function test_pembatalan_jadwal_pencairan_mengembalikan_saldo_tersedia(): void
    {
        $data = $this->siapkanDataJadwal();

        $idJadwal = DB::table('jadwal_pencairan')->insertGetId([
            'id_pengurus' => $data['idPengurus'],
            'tanggal_pencairan' => now()->addDay()->toDateString(),
            'batas_pendaftaran' => now()->addDay()->toDateString(),
            'kuota' => 20,
            'status' => 'aktif',
        ]);

        DB::table('saldo')->insert([
            'id_warga' => $data['idWarga'],
            'saldo_terakhir' => 100000,
        ]);

        $idPencairan = DB::table('pencairan')->insertGetId([
            'id_warga' => $data['idWarga'],
            'id_jadwal_pencairan' => $idJadwal,
            'tanggal_pengajuan' => now(),
            'jumlah' => 20000,
            'status' => 'diajukan',
        ]);

        $warga = Warga::findOrFail($data['idWarga']);
        $saldoService = app(SaldoService::class);

        $this->assertEquals(
            80000,
            $saldoService->saldoTersedia($warga)
        );

        $this->withToken($data['token'])
            ->deleteJson('/api/jadwal/pencairan/'.$idJadwal)
            ->assertOk();

        $this->assertDatabaseHas('jadwal_pencairan', [
            'id_jadwal_pencairan' => $idJadwal,
            'status' => 'batal',
        ]);

        $this->assertDatabaseHas('pencairan', [
            'id_pencairan' => $idPencairan,
            'status' => 'ditolak',
            'id_pengurus' => $data['idPengurus'],
            'jumlah' => 20000,
        ]);

        $this->assertDatabaseHas('saldo', [
            'id_warga' => $data['idWarga'],
            'saldo_terakhir' => 100000,
        ]);

        $this->assertEquals(
            100000,
            $saldoService->saldoTersedia($warga)
        );
    }

    public function test_jadwal_pencairan_yang_sudah_diproses_tidak_dapat_dibatalkan(): void
    {
        $data = $this->siapkanDataJadwal();

        $idJadwal = DB::table('jadwal_pencairan')->insertGetId([
            'id_pengurus' => $data['idPengurus'],
            'tanggal_pencairan' => now()->addDay()->toDateString(),
            'batas_pendaftaran' => now()->addDay()->toDateString(),
            'kuota' => 20,
            'status' => 'aktif',
        ]);

        $idPencairan = DB::table('pencairan')->insertGetId([
            'id_warga' => $data['idWarga'],
            'id_jadwal_pencairan' => $idJadwal,
            'id_pengurus' => $data['idPengurus'],
            'tanggal_pengajuan' => now(),
            'tanggal_pencairan' => now(),
            'jumlah' => 20000,
            'status' => 'selesai',
        ]);

        $this->withToken($data['token'])
            ->deleteJson('/api/jadwal/pencairan/'.$idJadwal)
            ->assertStatus(422)
            ->assertJsonValidationErrors('jadwal');

        $this->assertDatabaseHas('jadwal_pencairan', [
            'id_jadwal_pencairan' => $idJadwal,
            'status' => 'aktif',
        ]);

        $this->assertDatabaseHas('pencairan', [
            'id_pencairan' => $idPencairan,
            'status' => 'selesai',
        ]);
    }

    private function tokenPengurusJadwal(): string
    {
        $user = User::create([
            'username' => 'pengurus_jadwal_baru',
            'password' => 'password-testing',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        DB::table('pengurus')->insert([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus Jadwal Testing',
        ]);

        return $user->createToken('feature-test')->plainTextToken;
    }

    private function payloadJadwalBaru(string $jenis): array
    {
        $tanggal = now()->addDay()->toDateString();

        return array_merge([
            'jenis' => $jenis,
            'tanggal' => $tanggal,
            'kuota' => 20,
        ], $jenis === 'timbangan' ? [
            'jam_mulai' => '09:00',
            'jam_selesai' => '12:00',
        ] : [
            'batas_pendaftaran' => $tanggal,
        ]);
    }

    public function test_jadwal_timbangan_kedua_ditolak(): void
    {
        $this->withToken($this->tokenPengurusJadwal());
        $payload = $this->payloadJadwalBaru('timbangan');

        $this->postJson('/api/jadwal', $payload)->assertCreated();
        $this->postJson('/api/jadwal', $payload)
            ->assertStatus(422)
            ->assertJsonValidationErrors('jadwal')
            ->assertJsonPath('errors.jadwal.0', 'Hapus jadwal terbaru terlebih dahulu.');

        $this->assertDatabaseCount('jadwal_penimbangan', 1);
    }

    public function test_jadwal_pencairan_kedua_ditolak(): void
    {
        $this->withToken($this->tokenPengurusJadwal());
        $payload = $this->payloadJadwalBaru('pencairan');

        $this->postJson('/api/jadwal', $payload)->assertCreated();
        $this->postJson('/api/jadwal', $payload)
            ->assertStatus(422)
            ->assertJsonValidationErrors('jadwal')
            ->assertJsonPath('errors.jadwal.0', 'Hapus jadwal terbaru terlebih dahulu.');

        $this->assertDatabaseCount('jadwal_pencairan', 1);
    }

    public function test_jadwal_berbeda_jenis_dapat_dibuat(): void
    {
        $this->withToken($this->tokenPengurusJadwal());

        $this->postJson('/api/jadwal', $this->payloadJadwalBaru('timbangan'))->assertCreated();
        $this->postJson('/api/jadwal', $this->payloadJadwalBaru('pencairan'))->assertCreated();

        $this->assertDatabaseCount('jadwal_penimbangan', 1);
        $this->assertDatabaseCount('jadwal_pencairan', 1);
    }

    public function test_jadwal_baru_dapat_dibuat_setelah_pembatalan(): void
    {
        $this->withToken($this->tokenPengurusJadwal());

        foreach (['timbangan' => 'jadwal_penimbangan', 'pencairan' => 'jadwal_pencairan'] as $jenis => $tabel) {
            $payload = $this->payloadJadwalBaru($jenis);
            $id = $this->postJson('/api/jadwal', $payload)->assertCreated()->json('data.id');
            $this->deleteJson('/api/jadwal/'.$jenis.'/'.$id)->assertOk();
            $this->postJson('/api/jadwal', $payload)->assertCreated();

            $this->assertDatabaseCount($tabel, 2);
            $this->assertSame(1, DB::table($tabel)->where('status', 'aktif')->count());
            $this->assertSame(1, DB::table($tabel)->where('status', 'batal')->count());

            $this->patchJson('/api/jadwal/'.$jenis.'/'.$id, ['status' => 'aktif'])
                ->assertStatus(422)
                ->assertJsonValidationErrors('jadwal');
            $this->assertSame(1, DB::table($tabel)->where('status', 'aktif')->count());
        }
    }

    public function test_jadwal_timbangan_selesai_setelah_waktu_dan_antrean_ditangani(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $url = '/api/jadwal/timbangan/'.$data['idJadwal'];

        $this->patchJson($url, ['status' => 'selesai'])
            ->assertStatus(422)->assertJsonValidationErrors('jadwal');

        DB::table('jadwal_penimbangan')->where('id_jadwal', $data['idJadwal'])
            ->update(['tanggal_penimbangan' => now('Asia/Jakarta')->subDay()->toDateString()]);
        $this->patchJson($url, ['status' => 'selesai'])
            ->assertStatus(422)->assertJsonValidationErrors('jadwal');
        $this->assertDatabaseHas('jadwal_penimbangan', [
            'id_jadwal' => $data['idJadwal'], 'status' => 'aktif',
        ]);

        DB::table('antrian')->where('id_antrian', $data['idAntrean'])
            ->update(['status' => 'selesai']);
        $this->patchJson($url, ['status' => 'selesai'])->assertOk()
            ->assertJsonPath('data.status', 'selesai');
        $this->assertDatabaseHas('antrian', [
            'id_antrian' => $data['idAntrean'], 'status' => 'selesai',
        ]);
        $this->postJson('/api/jadwal', $this->payloadJadwalBaru('timbangan'))->assertCreated();
        $this->assertDatabaseCount('jadwal_penimbangan', 2);
    }

    public function test_jadwal_pencairan_selesai_setelah_hari_pelaksanaan_dan_pengajuan_ditangani(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $id = $this->postJson('/api/jadwal', $this->payloadJadwalBaru('pencairan'))
            ->assertCreated()->json('data.id');
        $url = '/api/jadwal/pencairan/'.$id;
        $today = now('Asia/Jakarta')->toDateString();
        DB::table('jadwal_pencairan')->where('id_jadwal_pencairan', $id)
            ->update(['tanggal_pencairan' => $today, 'batas_pendaftaran' => $today]);
        $this->patchJson($url, ['status' => 'selesai'])
            ->assertStatus(422)->assertJsonValidationErrors('jadwal');

        $yesterday = now('Asia/Jakarta')->subDay()->toDateString();
        DB::table('jadwal_pencairan')->where('id_jadwal_pencairan', $id)
            ->update(['tanggal_pencairan' => $yesterday, 'batas_pendaftaran' => $yesterday]);
        $idPencairan = DB::table('pencairan')->insertGetId([
            'id_warga' => $data['idWarga'], 'id_jadwal_pencairan' => $id,
            'jumlah' => 20000, 'status' => 'diajukan',
        ]);
        $this->patchJson($url, ['status' => 'selesai'])
            ->assertStatus(422)->assertJsonValidationErrors('jadwal');
        DB::table('pencairan')->where('id_pencairan', $idPencairan)
            ->update(['status' => 'disetujui', 'id_pengurus' => $data['idPengurus']]);
        $this->patchJson($url, ['status' => 'selesai'])
            ->assertStatus(422)->assertJsonValidationErrors('jadwal');
        DB::table('pencairan')->where('id_pencairan', $idPencairan)
            ->update(['status' => 'selesai']);
        $this->patchJson($url, ['status' => 'selesai'])->assertOk()
            ->assertJsonPath('data.status', 'selesai');
        $this->assertDatabaseHas('pencairan', [
            'id_pencairan' => $idPencairan, 'status' => 'selesai', 'jumlah' => 20000,
        ]);
        $this->postJson('/api/jadwal', $this->payloadJadwalBaru('pencairan'))->assertCreated();
        $this->assertDatabaseCount('jadwal_pencairan', 2);
    }

    public function test_pengurus_tidak_bisa_membayar_sebelum_hari_pencairan(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $id = $this->postJson('/api/jadwal', $this->payloadJadwalBaru('pencairan'))
            ->assertCreated()->assertJsonPath('data.tersedia', false)->json('data.id');
        $pencairan = DB::table('pencairan')->insertGetId([
            'id_warga' => $data['idWarga'], 'id_jadwal_pencairan' => $id,
            'jumlah' => 1000, 'status' => 'diajukan',
        ]);
        $this->patchJson('/api/pencairan/'.$pencairan.'/setujui')->assertUnprocessable()
            ->assertJsonValidationErrors('jadwal');
        $this->assertDatabaseHas('pencairan', ['id_pencairan' => $pencairan, 'status' => 'diajukan']);
        DB::table('pencairan')->where('id_pencairan', $pencairan)->update(['status' => 'disetujui']);
        $this->patchJson('/api/pencairan/'.$pencairan.'/selesai')->assertUnprocessable()
            ->assertJsonValidationErrors('jadwal');
    }

    public function test_jadwal_pencairan_menandai_warga_yang_sudah_mengajukan(): void
    {
        $data = $this->siapkanDataJadwal();
        $today = now('Asia/Jakarta')->toDateString();
        $idJadwal = DB::table('jadwal_pencairan')->insertGetId([
            'id_pengurus' => $data['idPengurus'],
            'tanggal_pencairan' => $today,
            'batas_pendaftaran' => $today,
            'kuota' => 20,
            'status' => 'aktif',
        ]);

        // Tanpa token tidak ada warga yang dikenali.
        $this->getJson('/api/jadwal?jenis=pencairan')
            ->assertOk()
            ->assertJsonPath('data.0.sudah_mengajukan', false);

        $this->withToken(
            $data['wargaUser']->createToken('warga-test')->plainTextToken,
        );
        $this->getJson('/api/jadwal?jenis=pencairan')
            ->assertOk()
            ->assertJsonPath('data.0.tersedia', true)
            ->assertJsonPath('data.0.sudah_mengajukan', false);

        // Termasuk pengajuan yang sudah dibatalkan: unique key tetap menahan
        // pengajuan kedua, jadi UI harus berhenti menawarkan tombol daftar.
        DB::table('pencairan')->insert([
            'id_warga' => $data['idWarga'],
            'id_jadwal_pencairan' => $idJadwal,
            'jumlah' => 5000,
            'status' => 'batal',
        ]);

        $this->getJson('/api/jadwal?jenis=pencairan')
            ->assertOk()
            ->assertJsonPath('data.0.sudah_mengajukan', true);
    }

    public function test_jadwal_batal_tidak_dapat_diubah_menjadi_selesai(): void
    {
        $this->withToken($this->tokenPengurusJadwal());
        foreach (['timbangan', 'pencairan'] as $jenis) {
            $id = $this->postJson('/api/jadwal', $this->payloadJadwalBaru($jenis))
                ->assertCreated()->json('data.id');
            $url = '/api/jadwal/'.$jenis.'/'.$id;
            $this->deleteJson($url)->assertOk();
            $this->patchJson($url, ['status' => 'selesai'])
                ->assertStatus(422)->assertJsonValidationErrors('jadwal');
        }
    }

    public function test_timbangan_penuh_dapat_selesai_lebih_awal(): void
    {
        $data = $this->siapkanDataJadwal(1);
        $this->withToken($data['token']);
        $url = '/api/jadwal/timbangan/'.$data['idJadwal'];
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        DB::table('antrian')->where('id_antrian', $data['idAntrean'])->update(['status' => 'batal']);
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        DB::table('antrian')->where('id_antrian', $data['idAntrean'])->update(['status' => 'selesai']);
        $this->patchJson($url, ['status' => 'selesai'])->assertOk()->assertJsonPath('data.status', 'selesai');
        $this->postJson('/api/jadwal', $this->payloadJadwalBaru('timbangan'))->assertCreated();
    }

    public function test_pencairan_penuh_dapat_selesai_lebih_awal(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $payload = $this->payloadJadwalBaru('pencairan');
        $payload['kuota'] = 1;
        $id = $this->postJson('/api/jadwal', $payload)->assertCreated()->json('data.id');
        $url = '/api/jadwal/pencairan/'.$id;
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        $idPencairan = DB::table('pencairan')->insertGetId([
            'id_warga' => $data['idWarga'], 'id_jadwal_pencairan' => $id,
            'jumlah' => 20000, 'status' => 'diajukan',
        ]);
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        DB::table('pencairan')->where('id_pencairan', $idPencairan)
            ->update(['status' => 'disetujui', 'id_pengurus' => $data['idPengurus']]);
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        DB::table('pencairan')->where('id_pencairan', $idPencairan)->update(['status' => 'ditolak']);
        $this->patchJson($url, ['status' => 'selesai'])->assertStatus(422);
        DB::table('pencairan')->where('id_pencairan', $idPencairan)->update(['status' => 'selesai']);
        $this->patchJson($url, ['status' => 'selesai'])->assertOk()->assertJsonPath('data.status', 'selesai');
        $this->assertDatabaseHas('pencairan', ['id_pencairan' => $idPencairan, 'status' => 'selesai', 'jumlah' => 20000]);
        $this->postJson('/api/jadwal', $payload)->assertCreated();
    }

    public function test_daftar_antrean_operasional_hanya_jadwal_dipilih_dan_menunggu(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $lama = DB::table('jadwal_penimbangan')->insertGetId([
            'id_pengurus' => $data['idPengurus'],
            'tanggal_penimbangan' => now()->subDay()->toDateString(),
            'waktu_mulai' => '09:00:00', 'waktu_selesai' => '12:00:00',
            'kuota' => 5, 'status' => 'selesai',
        ]);
        $idLama = DB::table('antrian')->insertGetId([
            'id_warga' => $data['idWarga'], 'id_jadwal' => $lama,
            'no_antrian' => 1, 'status' => 'menunggu',
        ]);
        $this->getJson('/api/antrean?id_jadwal='.$data['idJadwal'].'&status=menunggu&aktif=1')
            ->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $data['idAntrean']);
        $this->getJson('/api/antrean?id_jadwal='.$lama.'&status=menunggu&aktif=1')
            ->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/antrean?id_jadwal='.$lama)
            ->assertOk()->assertJsonPath('data.0.id', $idLama);
    }

    public function test_antrean_selesai_tidak_muncul_di_daftar_operasional(): void
    {
        $data = $this->siapkanDataJadwal();
        $this->withToken($data['token']);
        $url = '/api/antrean?id_jadwal='.$data['idJadwal'];
        $this->getJson($url.'&status=menunggu&aktif=1')->assertOk()->assertJsonCount(1, 'data');
        DB::table('antrian')->where('id_antrian', $data['idAntrean'])->update(['status' => 'selesai']);
        $this->getJson($url.'&status=menunggu&aktif=1')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson($url)->assertOk()->assertJsonPath('data.0.status', 'selesai');
        $this->assertDatabaseHas('antrian', ['id_antrian' => $data['idAntrean'], 'status' => 'selesai']);
    }
}
