<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('edukasi', function (Blueprint $table) {
            $table->increments('id_edukasi');
            $table->integer('id_pengurus');
            $table->string('judul', 255);
            $table->enum('kategori', ['Organik', 'Anorganik']);
            $table->text('deskripsi');
            $table->enum('status', ['aktif', 'nonaktif'])->default('aktif');
            $table->timestamps();

            $table->foreign('id_pengurus')
                ->references('id_pengurus')
                ->on('pengurus')
                ->cascadeOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('edukasi');
    }
};
