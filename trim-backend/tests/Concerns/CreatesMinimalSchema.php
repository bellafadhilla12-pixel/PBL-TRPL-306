<?php

namespace Tests\Concerns;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Proyek ini tidak menyimpan migrasi pembuatan tabel dasar (skema awal
 * berasal dari dump SQL), sehingga feature test membangun tabel minimal
 * yang dibutuhkan alur WhatsApp di sqlite in-memory.
 */
trait CreatesMinimalSchema
{
    protected function buatSkemaMinimal(): void
    {
        Schema::create('users', function (Blueprint $table): void {
            $table->increments('id_user');
            $table->string('username', 100)->unique();
            $table->string('password');
            $table->string('role', 20);
            $table->string('status', 20)->nullable()->default('aktif');
        });

        Schema::create('warga', function (Blueprint $table): void {
            $table->increments('id_warga');
            $table->unsignedInteger('id_user')->unique();
            $table->string('nama', 150);
            $table->text('no_hp')->nullable();
            $table->char('no_hp_hash', 64)->nullable()->unique();
            $table->text('alamat')->nullable();
            $table->string('status_verifikasi', 20)->nullable()->default('menunggu');
            $table->date('tanggal_gabung')->nullable();
            $table->timestamp('whatsapp_group_joined_at')->nullable();
        });

        Schema::create('pengurus', function (Blueprint $table): void {
            $table->increments('id_pengurus');
            $table->unsignedInteger('id_user')->unique();
            $table->string('nama', 150);
            $table->string('no_hp', 20)->nullable();
            $table->timestamp('whatsapp_verified_at')->nullable();
        });

        Schema::create('ubs', function (Blueprint $table): void {
            $table->increments('id_ubs');
            $table->unsignedInteger('id_user')->unique();
            $table->string('nama', 150);
            $table->string('no_hp', 20)->nullable();
            $table->timestamp('whatsapp_verified_at')->nullable();
        });

        Schema::create('password_reset_tokens', function (Blueprint $table): void {
            $table->increments('id_token');
            $table->unsignedInteger('id_user');
            $table->string('purpose', 30)->default('reset_password');
            $table->string('destination', 20)->nullable();
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamp('last_attempt_at')->nullable();
            $table->timestamp('sent_at')->nullable();
            $table->string('delivery_status', 20)->nullable();
            $table->text('delivery_error')->nullable();
            $table->string('provider_message_id', 100)->nullable();
            $table->string('token');
            $table->timestamp('created_at')->nullable();
            $table->timestamp('used_at')->nullable();
            $table->timestamp('expires_at')->nullable();
        });

        Schema::create('personal_access_tokens', function (Blueprint $table): void {
            $table->id();
            $table->morphs('tokenable');
            $table->string('name');
            $table->string('token', 64)->unique();
            $table->text('abilities')->nullable();
            $table->timestamp('last_used_at')->nullable();
            $table->timestamp('expires_at')->nullable();
            $table->timestamps();
        });

        Schema::create('audit_log', function (Blueprint $table): void {
            $table->bigIncrements('id_audit');
            $table->unsignedInteger('actor_user_id')->nullable();
            $table->string('actor_role', 20)->nullable();
            $table->string('action', 100);
            $table->string('object_type', 100);
            $table->string('object_id', 100)->nullable();
            $table->json('old_values')->nullable();
            $table->json('new_values')->nullable();
            $table->string('result', 20)->default('success');
            $table->string('http_method', 10)->nullable();
            $table->string('http_path', 255)->nullable();
            $table->smallInteger('http_status')->nullable();
            $table->string('ip_address', 45)->nullable();
            $table->string('user_agent', 255)->nullable();
            $table->timestamp('created_at')->nullable();
        });
    }
}
