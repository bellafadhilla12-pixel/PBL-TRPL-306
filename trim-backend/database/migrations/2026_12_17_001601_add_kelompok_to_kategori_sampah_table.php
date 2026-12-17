<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kategori_sampah', function (Blueprint $table): void {
            $table->enum('kelompok', ['PLASTIK', 'LOGAM', 'KERTAS/KARDUS', 'LIMBAH', 'LAINNYA'])
                ->default('LAINNYA');
        });

        DB::table('kategori_sampah')->select('id_kategori', 'nama_kategori')->chunkById(100, function ($items): void {
            foreach ($items as $item) {
                DB::table('kategori_sampah')->where('id_kategori', $item->id_kategori)
                    ->update(['kelompok' => $this->kelompokLama($item->nama_kategori)]);
            }
        }, 'id_kategori');
    }

    public function down(): void
    {
        Schema::table('kategori_sampah', function (Blueprint $table): void {
            $table->dropColumn('kelompok');
        });
    }

    private function kelompokLama(string $nama): string
    {
        $nama = strtolower($nama);
        $kataKunci = [
            'LIMBAH' => ['aki', 'minyak', 'jelantah', 'limbah', 'oli', 'b3'],
            'LOGAM' => ['kaleng', 'besi', 'alma', 'aluminium', 'logam', 'tembaga', 'kuningan', 'seng'],
            'KERTAS/KARDUS' => ['karton', 'kardus', 'buku', 'hvs', 'kertas', 'koran', 'duplek'],
            'PLASTIK' => ['plastik', 'gelas', 'cup', 'botol', 'ember', 'tutup', 'kresek', 'kaset', 'hdpe', 'asoy'],
        ];

        foreach ($kataKunci as $kelompok => $daftarKata) {
            foreach ($daftarKata as $kata) {
                if (str_contains($nama, $kata)) {
                    return $kelompok;
                }
            }
        }

        return 'LAINNYA';
    }
};
