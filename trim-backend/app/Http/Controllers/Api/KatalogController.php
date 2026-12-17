<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KategoriSampah;
use App\Support\KategoriSampah as KelompokSampah;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class KatalogController extends Controller
{
    /**
     * GET /api/katalog
     * Pada trimset, harga ditetapkan per kategori sampah.
     */
    public function index(Request $request): JsonResponse
    {
        $items = KategoriSampah::query()
            ->when(! $request->boolean('semua'), fn ($q) => $q->where('status', 'aktif'))
            ->when($request->query('kategori'), function ($q, $nama) {
                $q->where('nama_kategori', 'like', "%{$nama}%");
            })
            ->orderBy('nama_kategori')
            ->get()
            ->map(fn (KategoriSampah $k) => $this->payload($k));

        return response()->json(['data' => $items]);
    }

    /**
     * GET /api/kategori
     */
    public function kategori(): JsonResponse
    {
        $items = KategoriSampah::where('status', 'aktif')
            ->orderBy('nama_kategori')
            ->get()
            ->map(fn (KategoriSampah $k) => [
                'id' => (int) $k->id_kategori,
                'id_kategori' => (int) $k->id_kategori,
                'nama' => $k->nama_kategori,
                'nama_kategori' => $k->nama_kategori,
                'deskripsi' => $k->deskripsi,
                'kelompok' => $k->kelompok,
                'kelompok_label' => KelompokSampah::label($k->kelompok),
                'warna' => $this->warna($k->nama_kategori),
                'harga_per_kg' => (float) $k->harga_per_kg,
                'jumlah_item' => 1,
            ]);

        return response()->json(['data' => $items]);
    }

    public function store(Request $request): JsonResponse
    {
        $nama = trim((string) (
            $request->input('nama_kategori')
            ?? $request->input('nama')
            ?? $request->input('nama_sampah')
            ?? ''
        ));

        $request->merge([
            'nama_kategori' => $nama,
            'status' => $request->input(
                'status',
                $request->has('is_active') && ! $request->boolean('is_active') ? 'nonaktif' : 'aktif'
            ),
        ]);

        $data = $request->validate([
            'nama_kategori' => ['required', 'string', 'max:100', 'unique:kategori_sampah,nama_kategori'],
            'deskripsi' => ['nullable', 'string'],
            'harga_per_kg' => ['required', 'numeric', 'min:0'],
            'status' => ['required', 'in:aktif,nonaktif'],
            'kelompok' => ['sometimes', 'required', 'string', Rule::in(KelompokSampah::urutan())],
        ]);

        $kategori = KategoriSampah::create($data + ['kelompok' => KelompokSampah::kelompok($data['nama_kategori'])]);

        return response()->json([
            'message' => 'Kategori sampah ditambahkan.',
            'data' => $this->payload($kategori),
        ], 201);
    }

    public function update(Request $request, KategoriSampah $katalog): JsonResponse
    {
        $nama = trim((string) (
            $request->input('nama_kategori')
            ?? $request->input('nama')
            ?? $request->input('nama_sampah')
            ?? $katalog->nama_kategori
        ));

        $request->merge([
            'nama_kategori' => $nama,
            'status' => $request->input(
                'status',
                $request->has('is_active')
                    ? ($request->boolean('is_active') ? 'aktif' : 'nonaktif')
                    : $katalog->status
            ),
        ]);

        $data = $request->validate([
            'nama_kategori' => [
                'required', 'string', 'max:100',
                'unique:kategori_sampah,nama_kategori,'.$katalog->id_kategori.',id_kategori',
            ],
            'deskripsi' => ['nullable', 'string'],
            'harga_per_kg' => ['sometimes', 'numeric', 'min:0'],
            'status' => ['required', 'in:aktif,nonaktif'],
            'kelompok' => ['sometimes', 'required', 'string', Rule::in(KelompokSampah::urutan())],
        ]);

        $katalog->update($data);

        return response()->json([
            'message' => 'Kategori sampah diperbarui.',
            'data' => $this->payload($katalog->fresh()),
        ]);
    }

    public function destroy(KategoriSampah $katalog): JsonResponse
    {
        $katalog->update(['status' => 'nonaktif']);

        return response()->json(['message' => 'Kategori sampah dinonaktifkan.']);
    }

    /**
     * POST /api/katalog/{katalog}/foto (pengurus)
     * Upload foto katalog; mengganti file lama.
     */
    public function uploadFoto(Request $request, KategoriSampah $katalog): JsonResponse
    {
        $request->validate([
            'foto' => ['required', 'image', 'mimes:jpeg,png,webp', 'max:2048'],
        ], [
            'foto.required' => 'File foto wajib dipilih.',
            'foto.image' => 'File harus berupa gambar.',
            'foto.mimes' => 'Format foto harus jpeg, png, atau webp.',
            'foto.max' => 'Ukuran foto maksimal 2 MB.',
        ]);

        $path = $request->file('foto')->store('katalog', 'public');
        abort_if(! $path, 500, 'Foto katalog gagal disimpan.');

        try {
            $lama = DB::transaction(function () use ($katalog, $path) {
                $item = KategoriSampah::whereKey($katalog->getKey())->lockForUpdate()->firstOrFail();
                $lama = $item->foto;
                $item->update(['foto' => $path]);

                return $lama;
            });
        } catch (\Throwable $e) {
            Storage::disk('public')->delete($path);
            throw $e;
        }

        if ($lama) {
            Storage::disk('public')->delete($lama);
        }

        return response()->json([
            'message' => 'Foto katalog berhasil diperbarui.',
            'data' => $this->payload($katalog->fresh()),
        ]);
    }

    /**
     * DELETE /api/katalog/{katalog}/foto (pengurus)
     * Hapus foto katalog.
     */
    public function hapusFoto(KategoriSampah $katalog): JsonResponse
    {
        $lama = DB::transaction(function () use ($katalog) {
            $item = KategoriSampah::whereKey($katalog->getKey())->lockForUpdate()->firstOrFail();
            $lama = $item->foto;
            $item->update(['foto' => null]);

            return $lama;
        });
        if ($lama) {
            Storage::disk('public')->delete($lama);
        }

        return response()->json(['message' => 'Foto katalog dihapus.']);
    }

    private function payload(KategoriSampah $k): array
    {
        $harga = (float) $k->harga_per_kg;

        return [
            'id' => (int) $k->id_kategori,
            'id_kategori' => (int) $k->id_kategori,
            'kategori_id' => (int) $k->id_kategori,
            'nama_kategori' => $k->nama_kategori,
            'nama' => $k->nama_kategori,
            'nama_sampah' => $k->nama_kategori,
            'kategori' => $k->nama_kategori,
            'kelompok' => $k->kelompok,
            'kelompok_label' => KelompokSampah::label($k->kelompok),
            'warna' => $this->warna($k->nama_kategori),
            'deskripsi' => $k->deskripsi,
            // Path relatif; frontend menyusun URL penuh dari baseUrl-nya sendiri
            // agar tetap benar untuk 127.0.0.1, 10.0.2.2, maupun IP LAN/ngrok.
            'foto' => $k->foto ? '/storage/'.$k->foto : null,
            'foto_url' => $k->foto ? '/storage/'.$k->foto : null,
            'harga_per_kg' => $harga,
            'harga' => 'Rp '.number_format($harga, 0, ',', '.').'/kg',
            'status' => $k->status,
            'is_active' => $k->status === 'aktif',
        ];
    }

    private function warna(string $nama): string
    {
        return match (strtolower($nama)) {
            'plastik' => '#2E7D32',
            'logam' => '#1565C0',
            'kertas', 'kertas/kardus', 'kertas & kardus' => '#EF6C00',
            'limbah' => '#C62828',
            default => '#6D4C41',
        };
    }
}
