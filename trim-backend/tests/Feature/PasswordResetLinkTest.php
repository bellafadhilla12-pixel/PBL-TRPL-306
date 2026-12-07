<?php

namespace Tests\Feature;

use App\Models\Pengurus;
use App\Models\User;
use App\Services\PasswordResetLinkIssued;
use App\Services\PasswordResetLinkService;
use App\Services\WhatsApp\WhatsAppGateway;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\Concerns\CreatesMinimalSchema;
use Tests\TestCase;

class PasswordResetLinkTest extends TestCase
{
    use CreatesMinimalSchema;

    protected function setUp(): void
    {
        parent::setUp();

        config()->set('services.whatsapp.reset_link_base_url', 'http://localhost');
        config()->set('services.whatsapp.reset_link_ttl_minutes', 30);
        app()->forgetInstance(WhatsAppGateway::class);

        $this->buatSkemaMinimal();
    }

    public function test_halaman_form_sandi_baru_tampil_untuk_tautan_valid(): void
    {
        $user = $this->buatPengurus();
        $issued = $this->tautanUntuk($user);

        $this->get($this->path($issued))
            ->assertOk()
            ->assertSee('Atur Kata Sandi Baru')
            ->assertSee('Pengurus')
            ->assertSee('Konfirmasi Kata Sandi Baru');
    }

    public function test_reset_sandi_mengubah_password_dan_mencabut_semua_token(): void
    {
        $user = $this->buatPengurus();
        $user->createToken('perangkat-lama');
        $issued = $this->tautanUntuk($user);

        $response = $this->post($this->path($issued), [
            'password' => 'sandiBaru9',
            'password_confirmation' => 'sandiBaru9',
        ]);

        $response->assertOk()->assertSee('Kata Sandi Diperbarui');

        $this->assertTrue(Hash::check('sandiBaru9', (string) $user->fresh()->password));

        $this->assertNotNull(
            DB::table('password_reset_tokens')
                ->where('id_token', $issued->idToken)
                ->value('used_at'),
        );

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_tautan_kedaluwarsa_ditolak(): void
    {
        $user = $this->buatPengurus();
        $issued = $this->tautanUntuk($user);

        DB::table('password_reset_tokens')
            ->where('id_token', $issued->idToken)
            ->update(['expires_at' => now()->subMinute()]);

        $this->get($this->path($issued))
            ->assertStatus(410)
            ->assertSee('Tautan Tidak Berlaku');
    }

    public function test_tautan_hanya_dapat_dipakai_sekali(): void
    {
        $user = $this->buatPengurus();
        $issued = $this->tautanUntuk($user);

        app(PasswordResetLinkService::class)->consume($issued->idToken);

        $this->get($this->path($issued))
            ->assertStatus(410);

        $this->post($this->path($issued), [
            'password' => 'sandiBaru9',
            'password_confirmation' => 'sandiBaru9',
        ])->assertStatus(410);
    }

    public function test_token_yang_salah_ditolak(): void
    {
        $user = $this->buatPengurus();
        $issued = $this->tautanUntuk($user);

        $this->get('/reset-password/'.$issued->idToken.'/token-palsu')
            ->assertStatus(410);
    }

    public function test_sandi_lemah_ditolak_dan_tidak_mengubah_password(): void
    {
        $user = $this->buatPengurus();
        $passwordLama = (string) $user->password;
        $issued = $this->tautanUntuk($user);

        $response = $this->post($this->path($issued), [
            'password' => 'hanyahuruf',
            'password_confirmation' => 'hanyahuruf',
        ]);

        $response->assertSessionHasErrors('password');

        $this->assertSame($passwordLama, (string) $user->fresh()->password);
        $this->assertNull(
            DB::table('password_reset_tokens')
                ->where('id_token', $issued->idToken)
                ->value('used_at'),
        );
    }

    private function buatPengurus(): User
    {
        $user = User::create([
            'username' => 'pengurus',
            'password' => 'rahasia123',
            'role' => 'pengurus',
            'status' => 'aktif',
        ]);

        Pengurus::create([
            'id_user' => $user->id_user,
            'nama' => 'Pengurus RW 08',
            'no_hp' => '081234567805',
            'whatsapp_verified_at' => now(),
        ]);

        return $user;
    }

    private function tautanUntuk(User $user): PasswordResetLinkIssued
    {
        return app(PasswordResetLinkService::class)
            ->issue($user, '081234567805');
    }

    private function path(PasswordResetLinkIssued $issued): string
    {
        return '/reset-password/'.$issued->idToken.'/'.$issued->token;
    }
}
