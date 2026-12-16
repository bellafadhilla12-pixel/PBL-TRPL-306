<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Edukasi;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class EdukasiController extends Controller
{
    /**
     * GET /api/edukasi?status=aktif
     */
    public function index(Request $request): JsonResponse
    {
        $status = $request->validate([
            'status' => ['nullable', 'in:aktif,nonaktif'],
        ])['status'] ?? ($request->boolean('semua') ? null : Edukasi::STATUS_AKTIF);

        $items = Edukasi::with('pengurus:id_pengurus,nama')
            ->when($status, fn ($q) => $q->where('status', $status))
            ->when($request->query('kategori'), fn ($q, $kategori) => $q->where('kategori', $kategori))
            ->orderByDesc('created_at')
            ->orderByDesc('id_edukasi')
            ->get()
            ->map(fn (Edukasi $e) => $this->payload($e));

        return response()->json(['data' => $items]);
    }

    /**
     * POST /api/edukasi (pengurus)
     */
    public function store(Request $request): JsonResponse
    {
        $pengurus = $request->user()->pengurus;
        abort_if(! $pengurus, 403, 'Akun pengurus belum memiliki profil.');

        $data = $this->validatePayload($request);

        $edukasi = Edukasi::create([
            'id_pengurus' => $pengurus->id_pengurus,
            'judul' => $data['judul'],
            'kategori' => $data['kategori'],
            'deskripsi' => $data['deskripsi'],
            'status' => $data['status'] ?? Edukasi::STATUS_AKTIF,
        ]);

        AuditLog::record(
            action: 'create',
            objectType: 'edukasi',
            objectId: (string) $edukasi->id_edukasi,
            newValues: ['judul' => $edukasi->judul, 'kategori' => $edukasi->kategori],
            httpStatus: 201,
        );

        return response()->json([
            'message' => 'Materi edukasi berhasil ditambahkan.',
            'data' => $this->payload($edukasi->load('pengurus')),
        ], 201);
    }

    /**
     * PATCH /api/edukasi/{edukasi} (pengurus)
     */
    public function update(Request $request, Edukasi $edukasi): JsonResponse
    {
        $data = $this->validatePayload($request, partial: true);

        $edukasi->update($data);

        AuditLog::record(
            action: 'update',
            objectType: 'edukasi',
            objectId: (string) $edukasi->id_edukasi,
            newValues: ['judul' => $edukasi->judul, 'kategori' => $edukasi->kategori],
            httpStatus: 200,
        );

        return response()->json([
            'message' => 'Materi edukasi berhasil diperbarui.',
            'data' => $this->payload($edukasi->fresh()->load('pengurus')),
        ]);
    }

    /**
     * DELETE /api/edukasi/{edukasi} (pengurus)
     */
    public function destroy(Edukasi $edukasi): JsonResponse
    {
        $edukasi->update(['status' => Edukasi::STATUS_NONAKTIF]);

        AuditLog::record(
            action: 'deactivate',
            objectType: 'edukasi',
            objectId: (string) $edukasi->id_edukasi,
            newValues: ['judul' => $edukasi->judul],
            httpStatus: 200,
        );

        return response()->json(['message' => 'Materi edukasi dinonaktifkan.']);
    }

    /**
     * @return array{judul: string, kategori: string, deskripsi: string, status?: string}
     */
    private function validatePayload(Request $request, bool $partial = false): array
    {
        $required = $partial ? 'sometimes' : 'required';

        return $request->validate([
            'judul' => [$required, 'string', 'max:255'],
            'kategori' => [$required, 'in:'.implode(',', Edukasi::KATEGORI)],
            'deskripsi' => [$required, 'string'],
            'status' => ['sometimes', 'in:aktif,nonaktif'],
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(Edukasi $edukasi): array
    {
        return [
            'id' => (int) $edukasi->id_edukasi,
            'id_edukasi' => (int) $edukasi->id_edukasi,
            'judul' => $edukasi->judul,
            'kategori' => $edukasi->kategori,
            'deskripsi' => $edukasi->deskripsi,
            'status' => $edukasi->status,
            'pengurus' => $edukasi->pengurus?->only(['id_pengurus', 'nama']),
            'created_at' => $edukasi->created_at?->toIso8601String(),
            'updated_at' => $edukasi->updated_at?->toIso8601String(),
        ];
    }
}
