<?php

namespace Tests\Feature;

use App\Models\Pengurus;
use App\Models\Ubs;
use App\Models\User;
use App\Models\Warga;
use App\Services\WhatsApp\WhatsAppGateway;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class PengurusWhatsappFlowTest extends TestCase
{
    use CreatesMinimalSchema;

    protected function setUp(): void
    {
        parent::setUp();

        config()->set('services.whatsapp.driver', 'log');
        config()->set('services.whatsapp.token', null);
        config()->set('services.whatsapp.reset_link_base_url', 'http://localhost');
        config()->set('services.whatsapp.reset_link_ttl_minutes', 30);
        app()->forgetInstance(WhatsAppGateway::class);

        $this->buatSkemaMinimal();
    }

    public function test_pengurus_memverifikasi_nomor_whatsapp_dengan_otp(): void
    {
        $user = $this->buatPengurus('pengurus');

        $request = $this->loginSebagai($user)
            ->postJson('/api/profile/whatsapp/request', [
                'no_hp' => '0812-3456-7801',
            ]);

        $request->assertOk()
            ->assertJsonPath('delivery_status', 'simulated');

        $code = (string) $request->json('dev_code');
        $this->assertMatchesRegularExpression('/^\d{6}$/', $code);

        $confirm = $this->loginSebagai($user)
            ->patchJson('/api/profile/whatsapp', [
                'no_hp' => '081234567801',
                'code' => $code,
            ]);

        $confirm->assertOk()
            ->assertJsonPath('data.whatsapp', '081234567801')
            ->assertJsonPath('data.whatsapp_verified', true);

        $this->assertDatabaseHas('pengurus', [
            'id_user' => $user->id_user,
            'no_hp' => '081234567801',
        ]);

        $this->assertNotNull(
            Pengurus::where('id_user', $user->id_user)->value('whatsapp_verified_at'),
        );
    }

    public function test_ubs_memverifikasi_nomor_whatsapp_dengan_otp(): void
    {
        $user = $this->buatUbs('ubs');

        $request = $this->loginSebagai($user)
            ->postJson('/api/profile/whatsapp/request', ['no_hp' => '081234567802']);

        $request->assertOk();
        $code = (string) $request->json('dev_code');

        $this->loginSebagai($user)
            ->patchJson('/api/profile/whatsapp', [
                'no_hp' => '081234567802',
                'code' => $code,
            ])
            ->assertOk()
            ->assertJsonPath('data.whatsapp', '081234567802');

        $this->assertDatabaseHas('ubs', [
            'id_user' => $user->id_user,
            'no_hp' => '081234567802',
        ]);
    }

    public function test_nomor_yang_sudah_dipakai_akun_lain_ditolak(): void
    {
        $wargaUser = User::create([
            'username' => '081234567803',
            'password' => 'rahasia123',
            'role' => 'warga',
            'status' => 'aktif',
        ]);

        Warga::create([
            'id_user' => $wargaUser->id_user,
            'nama' => 'Warga Lain',
            'no_hp' => '081234567803',
            'status_verifikasi' => 'terverifikasi',
        ]);

        $pengurus = $this->buatPengurus('pengurus');

        $this->loginSebagai($pengurus)
            ->postJson('/api/profile/whatsapp/request', ['no_hp' => '081234567803'])
            ->assertStatus(422)
            ->assertJsonValidationErrors('no_hp');
    }

    public function test_tautan_reset_ditolak_bila_nomor_belum_terverifikasi(): void
    {
        $pengurus = $this->buatPengurus('pengurus');

        $this->loginSebagai($pengurus)
            ->postJson('/api/profile/password-reset-link')
            ->assertStatus(422)
            ->assertJsonValidationErrors('no_hp');
    }

    public function test_tautan_reset_dikirim_ke_whatsapp_setelah_nomor_terverifikasi(): void
    {
        $pengurus = $this->buatPengurus('pengurus');
        Pengurus::where('id_user', $pengurus->id_user)->update([
            'no_hp' => '081234567804',
            'whatsapp_verified_at' => now(),
        ]);
        $pengurus->refresh();

        $response = $this->loginSebagai($pengurus)
            ->postJson('/api/profile/password-reset-link');

        $response->assertOk()
            ->assertJsonPath('delivery_status', 'simulated');

        $link = (string) $response->json('dev_link');
        $this->assertStringContainsString('/reset-password/', $link);

        $path = parse_url($link, PHP_URL_PATH);
        $this->assertIsString($path);

        $this->get($path)
            ->assertOk()
            ->assertSee('Atur Kata Sandi Baru')
            ->assertSee('Pengurus');

        $this->assertDatabaseHas('password_reset_tokens', [
            'id_user' => $pengurus->id_user,
            'purpose' => 'reset_password_link',
            'destination' => '081234567804',
            'delivery_status' => 'simulated',
        ]);
    }

    private function buatPengurus(string $username, ?string $noHp = null): User
    {
        $user = User::create([
            'username' => $username,
            'password' => 'rahasia123',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        Pengurus::create([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus RW 08',
            'no_hp' => $noHp,
        ]);

        return $user;
    }

    private function buatUbs(string $username, ?string $noHp = null): User
    {
        $user = User::create([
            'username' => $username,
            'password' => 'rahasia123',
            'role' => 'ubs',
            'status' => 'aktif',
        ]);

        Ubs::create([
            'id_user' => $user->id_user,
            'nama' => 'UBS Baloi',
            'no_hp' => $noHp,
        ]);

        return $user;
    }

    private function loginSebagai(User $user): static
    {
        $token = $user->createToken('feature-test')->plainTextToken;

        return $this->withToken($token);
    }
}
