<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\JadwalPencairan;
use App\Models\JadwalPenimbangan;
use App\Models\Pencairan;
use App\Support\DatabaseError;
use Carbon\CarbonImmutable;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class JadwalController extends Controller
{
    /**
     * GET /api/jadwal?jenis=timbangan|pencairan&upcoming=1
     * Satu jadwal = satu sesi. Tidak ada lagi slot 30 menit.
     */
    public function index(Request $request): JsonResponse
    {
        $jenis = $request->query('jenis');
        $upcoming = $request->boolean('upcoming');
        $status = $request->query('status');

        $items = collect();

        if (! $jenis || $jenis === 'timbangan') {
            $items = $items->concat($this->penimbanganItems($upcoming, $status));
        }

        if (! $jenis || $jenis === 'pencairan') {
            $items = $items->concat($this->pencairanItems($upcoming, $status));
        }

        $items = $items
            ->sortBy(fn (array $item) => $item['tanggal'].' '.($item['mulai'] ?? '00:00'))
            ->values();

        return response()->json(['data' => $items]);
    }

    /**
     * GET /api/jadwal/{id}/slot
     * Dipertahankan agar layar antrean Flutter tetap mendapat satu pilihan
     * slot yang mewakili seluruh sesi penimbangan.
     */
    public function slot(int $id): JsonResponse
    {
        $jadwal = JadwalPenimbangan::withCount([
            'antrian as terdaftar' => fn ($q) => $q->where('status', '!=', 'batal'),
        ])->findOrFail($id);

        $terdaftar = (int) $jadwal->terdaftar;
        $mulai = substr((string) $jadwal->waktu_mulai, 0, 5);
        $selesai = substr((string) $jadwal->waktu_selesai, 0, 5);

        return response()->json([
            'data' => [
                'pengumuman_id' => (int) $jadwal->id_jadwal,
                'jadwal_id' => (int) $jadwal->id_jadwal,
                'jenis' => 'timbangan',
                'tanggal' => $jadwal->tanggal_penimbangan?->toDateString(),
                'kuota' => (int) $jadwal->kuota,
                'kuota_per_slot' => (int) $jadwal->kuota,
                'slots' => [[
                    'mulai' => $mulai,
                    'selesai' => $selesai,
                    'terdaftar' => $terdaftar,
                    'kuota' => (int) $jadwal->kuota,
                    'tersedia' => $jadwal->status === 'aktif' && $jadwal->tanggal_penimbangan?->gte(today()) && $terdaftar < (int) $jadwal->kuota,
                ]],
            ],
        ]);
    }

    /**
     * POST /api/jadwal
     * Body memakai nama field lama (tanggal, jam_mulai, jam_selesai, kuota)
     * agar form Flutter tidak perlu berubah banyak.
     */
    public function store(Request $request): JsonResponse
    {
        $pengurus = $request->user()->pengurus;
        abort_if(! $pengurus, 403, 'Akun pengurus belum memiliki profil.');

        $data = $request->validate([
            'jenis' => ['required', 'in:timbangan,pencairan'],
            'judul' => ['nullable', 'string', 'max:255'],
            'tanggal' => ['required', 'date'],
            'jam_mulai' => ['nullable', 'date_format:H:i'],
            'jam_selesai' => ['nullable', 'date_format:H:i', 'after:jam_mulai'],
            'batas_pendaftaran' => ['nullable', 'date', 'before_or_equal:tanggal'],
            'kuota' => ['required', 'integer', 'min:1'],
        ]);

        try {
            $payload = $this->denganKunciJadwal($data['jenis'], function () use ($data, $pengurus) {
                $this->pastikanTidakAdaJadwalAktif($data['jenis']);

                if ($data['jenis'] === 'timbangan') {
                    if (empty($data['jam_mulai']) || empty($data['jam_selesai'])) {
                        throw ValidationException::withMessages([
                            'jam_mulai' => ['Jam mulai dan selesai wajib diisi untuk penimbangan.'],
                        ]);
                    }

                    $jadwal = JadwalPenimbangan::create([
                        'id_pengurus' => $pengurus->id_pengurus,
                        'tanggal_penimbangan' => $data['tanggal'],
                        'waktu_mulai' => $data['jam_mulai'],
                        'waktu_selesai' => $data['jam_selesai'],
                        'kuota' => $data['kuota'],
                        'status' => 'aktif',
                    ]);

                    $payload = $this->penimbanganPayload($jadwal->loadCount([
                        'antrian as terdaftar' => fn ($q) => $q->where('status', '!=', 'batal'),
                    ]));
                } else {
                    $batas = $data['tanggal'];

                    $jadwal = JadwalPencairan::create([
                        'id_pengurus' => $pengurus->id_pengurus,
                        'tanggal_pencairan' => $data['tanggal'],
                        'batas_pendaftaran' => $batas,
                        'kuota' => $data['kuota'],
                        'status' => 'aktif',
                    ]);

                    $payload = $this->pencairanPayload($jadwal->loadCount([
                        'pencairan as terdaftar' => fn ($q) => $q->whereNotIn('status', ['ditolak', 'batal']),
                    ]));
                }

                return $payload;
            });
        } catch (QueryException $e) {
            if ($message = DatabaseError::triggerMessage($e)) {
                return response()->json(['message' => $message], 422);
            }

            throw $e;
        }

        return response()->json([
            'message' => 'Jadwal berhasil diterbitkan.',
            'data' => $payload,
        ], 201);
    }

    public function update(Request $request, string $jenis, int $id): JsonResponse
    {
        $data = $request->validate([
            'tanggal' => ['sometimes', 'date'],
            'jam_mulai' => ['sometimes', 'date_format:H:i'],
            'jam_selesai' => ['sometimes', 'date_format:H:i'],
            'batas_pendaftaran' => ['sometimes', 'date'],
            'kuota' => ['sometimes', 'integer', 'min:1'],
            'status' => ['sometimes', 'in:aktif,selesai,batal'],
        ]);

        abort_unless(in_array($jenis, ['timbangan', 'pencairan'], true), 404);

        if (($data['status'] ?? null) === 'selesai') {
            abort_if(! $request->user()->pengurus, 403, 'Akun pengurus belum memiliki profil.');
            if (count($data) !== 1) {
                throw ValidationException::withMessages([
                    'jadwal' => ['Penyelesaian jadwal harus dilakukan tanpa mengubah data jadwal lainnya.'],
                ]);
            }
        }

        $payload = $this->denganKunciJadwal($jenis, function () use ($jenis, $id, $data) {
            if ($jenis === 'timbangan') {
                $jadwal = JadwalPenimbangan::whereKey($id)->lockForUpdate()->firstOrFail();
                if (($data['status'] ?? null) === 'selesai') {
                    $this->pastikanJadwalBolehSelesai($jadwal);
                }
                if (($data['status'] ?? null) === 'aktif' && $jadwal->status !== 'aktif') {
                    $this->pastikanTidakAdaJadwalAktif($jenis);
                }
                $jadwal->update(array_filter([
                    'tanggal_penimbangan' => $data['tanggal'] ?? null,
                    'waktu_mulai' => $data['jam_mulai'] ?? null,
                    'waktu_selesai' => $data['jam_selesai'] ?? null,
                    'kuota' => $data['kuota'] ?? null,
                    'status' => $data['status'] ?? null,
                ], fn ($v) => $v !== null));

                $payload = $this->penimbanganPayload($jadwal->fresh()->loadCount([
                    'antrian as terdaftar' => fn ($q) => $q->where('status', '!=', 'batal'),
                ]));
            } elseif ($jenis === 'pencairan') {
                $jadwal = JadwalPencairan::whereKey($id)->lockForUpdate()->firstOrFail();
                if (($data['status'] ?? null) === 'selesai') {
                    $this->pastikanJadwalBolehSelesai($jadwal);
                }
                if (($data['status'] ?? null) === 'aktif' && $jadwal->status !== 'aktif') {
                    $this->pastikanTidakAdaJadwalAktif($jenis);
                }
                $jadwal->update(array_filter([
                    'tanggal_pencairan' => $data['tanggal'] ?? null,
                    'batas_pendaftaran' => $data['tanggal'] ?? null,
                    'kuota' => $data['kuota'] ?? null,
                    'status' => $data['status'] ?? null,
                ], fn ($v) => $v !== null));

                $payload = $this->pencairanPayload($jadwal->fresh()->loadCount([
                    'pencairan as terdaftar' => fn ($q) => $q->whereNotIn('status', ['ditolak', 'batal']),
                ]));
            } else {
                abort(404);
            }

            return $payload;
        });

        return response()->json([
            'message' => 'Jadwal diperbarui.',
            'data' => $payload,
        ]);
    }

    public function destroy(Request $request, string $jenis, int $id): JsonResponse
    {
        $pengurus = $request->user()->pengurus;

        abort_if(! $pengurus, 403, 'Akun pengurus belum memiliki profil.');

        try {
            DB::transaction(function () use ($jenis, $id, $pengurus) {
                if ($jenis === 'timbangan') {
                    $jadwal = JadwalPenimbangan::whereKey($id)
                        ->lockForUpdate()
                        ->firstOrFail();

                    if ($jadwal->status === 'batal') {
                        return;
                    }

                    if ($jadwal->status !== 'aktif') {
                        throw ValidationException::withMessages([
                            'jadwal' => ['Jadwal tidak dapat dibatalkan.'],
                        ]);
                    }

                    $antrean = $jadwal->antrian()
                        ->lockForUpdate()
                        ->get();

                    $terdaftar = $antrean
                        ->where('status', '!=', 'batal')
                        ->count();

                    if ($terdaftar >= $jadwal->kuota) {
                        throw ValidationException::withMessages([
                            'kuota' => ['Jadwal tidak dapat dihapus karena kuota sudah penuh.'],
                        ]);
                    }

                    if (
                        $antrean->contains('status', 'selesai')
                        || $jadwal->antrian()->whereHas('transaksi')->exists()
                    ) {
                        throw ValidationException::withMessages([
                            'jadwal' => ['Jadwal sudah memiliki riwayat transaksi penimbangan.'],
                        ]);
                    }

                    $jadwal->antrian()
                        ->where('status', 'menunggu')
                        ->update(['status' => 'batal']);

                    $jadwal->update(['status' => 'batal']);
                } elseif ($jenis === 'pencairan') {
                    $jadwal = JadwalPencairan::whereKey($id)
                        ->lockForUpdate()
                        ->firstOrFail();

                    if ($jadwal->status === 'batal') {
                        return;
                    }

                    if ($jadwal->status !== 'aktif') {
                        throw ValidationException::withMessages([
                            'jadwal' => ['Jadwal tidak dapat dibatalkan.'],
                        ]);
                    }

                    $pencairan = $jadwal->pencairan()
                        ->lockForUpdate()
                        ->get();

                    $terdaftar = $pencairan
                        ->whereNotIn('status', ['ditolak', 'batal'])
                        ->count();

                    if ($terdaftar >= $jadwal->kuota) {
                        throw ValidationException::withMessages([
                            'kuota' => ['Jadwal tidak dapat dihapus karena kuota sudah penuh.'],
                        ]);
                    }

                    if (
                        $pencairan->whereIn(
                            'status', ['disetujui', 'selesai']
                        )->isNotEmpty()
                    ) {
                        throw ValidationException::withMessages([
                            'jadwal' => ['Jadwal sudah memiliki pencairan yang diproses.'],
                        ]);
                    }

                    // Simpan per model agar cast `encrypted` pada catatan
                    // tetap diterapkan (query builder melewati cast).
                    $pencairan
                        ->where('status', 'diajukan')
                        ->each(function (Pencairan $item) use ($pengurus) {
                            $item->status = 'ditolak';
                            $item->id_pengurus = $pengurus->id_pengurus;
                            $item->catatan = 'Jadwal pencairan dibatalkan oleh pengurus.';
                            $item->save();
                        });

                    $jadwal->update(['status' => 'batal']);
                } else {
                    abort(404);
                }
            });
        } catch (QueryException $e) {
            if ($message = DatabaseError::triggerMessage($e)) {
                return response()->json(['message' => $message], 422);
            }

            throw $e;
        }

        return response()->json([
            'message' => 'Jadwal berhasil dibatalkan.',
        ]);
    }

    /** Dipanggil di dalam transaksi setelah baris jadwal dikunci. */
    private function pastikanJadwalBolehSelesai(JadwalPenimbangan|JadwalPencairan $jadwal): void
    {
        if ($jadwal->status === 'selesai') {
            return;
        }

        if ($jadwal->status !== 'aktif') {
            throw ValidationException::withMessages([
                'jadwal' => ['Hanya jadwal aktif yang dapat diselesaikan.'],
            ]);
        }

        $sekarang = CarbonImmutable::now('Asia/Jakarta');

        if ($jadwal instanceof JadwalPenimbangan) {
            $akhir = CarbonImmutable::parse(
                $jadwal->tanggal_penimbangan->toDateString().' '.$jadwal->waktu_selesai,
                'Asia/Jakarta'
            );
            $pendaftaran = $jadwal->antrian()->lockForUpdate()->get();
            $masihMenunggu = $pendaftaran->whereNotIn('status', ['selesai', 'batal'])->isNotEmpty();
        } else {
            // Pencairan tidak mempunyai kolom jam; selesai setelah hari pelaksanaan.
            $akhir = CarbonImmutable::parse(
                $jadwal->tanggal_pencairan->toDateString(), 'Asia/Jakarta'
            )->endOfDay();
            $pendaftaran = $jadwal->pencairan()->lockForUpdate()->get();
            $masihMenunggu = $pendaftaran->whereNotIn('status', ['selesai', 'ditolak', 'batal'])->isNotEmpty();
        }

        // Pembatalan/penolakan tidak memenuhi kuota transaksi selesai.
        $kuotaSelesai = $jadwal->kuota > 0
            && $pendaftaran->where('status', 'selesai')->count() >= $jadwal->kuota;

        if ($masihMenunggu || (! $kuotaSelesai && $sekarang->lessThanOrEqualTo($akhir))) {
            throw ValidationException::withMessages([
                'jadwal' => ['Jadwal belum berakhir dan kuota belum selesai, atau masih memiliki pendaftaran yang belum diselesaikan.'],
            ]);
        }
    }

    private function pastikanTidakAdaJadwalAktif(string $jenis): void
    {
        $query = $jenis === 'timbangan'
            ? JadwalPenimbangan::query()
            : JadwalPencairan::query();

        if ($query->where('status', 'aktif')->exists()) {
            throw ValidationException::withMessages([
                'jadwal' => ['Hapus jadwal terbaru terlebih dahulu.'],
            ]);
        }
    }

    private function denganKunciJadwal(string $jenis, callable $callback): mixed
    {
        $connection = DB::connection();
        $driver = $connection->getDriverName();

        // SQLite in-memory hanya untuk pengujian logika, bukan pengujian konkurensi.
        if ($driver === 'sqlite' && app()->environment('testing') && $connection->getDatabaseName() === ':memory:') {
            return $connection->transaction($callback);
        }

        abort_unless(in_array($driver, ['mysql', 'mariadb'], true), 503, 'Penguncian jadwal tidak tersedia.');

        // Kunci bersama seluruh pengurus, terpisah per database dan jenis jadwal.
        $nama = 'trim:jadwal:'.sha1($connection->getDatabaseName().':'.$jenis);
        $lock = $connection->selectOne('SELECT GET_LOCK(?, ?) AS acquired', [$nama, 5], false);
        abort_unless((int) ($lock->acquired ?? 0) === 1, 503, 'Jadwal sedang diproses. Coba lagi.');

        try {
            return $connection->transaction($callback);
        } finally {
            // Kunci dilepas setelah transaksi commit atau rollback.
            $connection->selectOne('SELECT RELEASE_LOCK(?) AS released', [$nama], false);
        }
    }

    private function penimbanganItems(bool $upcoming, ?string $status): Collection
    {
        return JadwalPenimbangan::withCount([
            'antrian as terdaftar' => fn ($q) => $q->where('status', '!=', 'batal'),
        ])
            ->when($upcoming, fn ($q) => $q->where('status', 'aktif')->whereDate('tanggal_penimbangan', '>=', today()))
            ->when($status, fn ($q, $status) => $q->where('status', $status))
            ->orderBy('tanggal_penimbangan')
            ->orderBy('waktu_mulai')
            ->get()
            ->map(fn (JadwalPenimbangan $j) => $this->penimbanganPayload($j));
    }

    private function pencairanItems(bool $upcoming, ?string $status): Collection
    {
        // Warga hanya boleh satu pengajuan per jadwal (termasuk yang sudah
        // dibatalkan) karena unique key (id_warga, id_jadwal_pencairan).
        // Kirim statusnya agar UI tidak menawarkan tombol yang pasti gagal.
        //
        // Endpoint ini publik; guard 'sanctum' membaca bearer token bila ada
        // sehingga warga yang login tetap dikenali tanpa middleware auth.
        $wargaId = Auth::guard('sanctum')->user()?->warga?->id_warga;
        $sudahDiajukan = $wargaId
            ? Pencairan::where('id_warga', $wargaId)
                ->pluck('id_jadwal_pencairan')
                ->map(fn ($id) => (int) $id)
                ->all()
            : [];

        return JadwalPencairan::withCount([
            'pencairan as terdaftar' => fn ($q) => $q->whereNotIn('status', ['ditolak', 'batal']),
        ])
            ->when($upcoming, fn ($q) => $q->where('status', 'aktif')->whereDate('tanggal_pencairan', '>=', today()))
            ->when($status, fn ($q, $status) => $q->where('status', $status))
            ->orderBy('tanggal_pencairan')
            ->get()
            ->map(fn (JadwalPencairan $j) => $this->pencairanPayload(
                $j,
                in_array((int) $j->id_jadwal_pencairan, $sudahDiajukan, true),
            ));
    }

    private function penimbanganPayload(JadwalPenimbangan $j): array
    {
        $terdaftar = (int) ($j->terdaftar ?? $j->antrian()->where('status', '!=', 'batal')->count());
        $mulai = substr((string) $j->waktu_mulai, 0, 5);
        $selesai = substr((string) $j->waktu_selesai, 0, 5);

        return [
            'id' => (int) $j->id_jadwal,
            'id_jadwal' => (int) $j->id_jadwal,
            'jenis' => 'timbangan',
            'judul' => 'Jadwal Penimbangan Sampah',
            'tanggal' => $j->tanggal_penimbangan?->toDateString(),
            'mulai' => $mulai,
            'selesai' => $selesai,
            'jam_mulai' => $mulai,
            'jam_selesai' => $selesai,
            'kuota' => (int) $j->kuota,
            'terdaftar' => $terdaftar,
            'tersedia' => $j->status === 'aktif' && $j->tanggal_penimbangan?->gte(today()) && $terdaftar < (int) $j->kuota,
            'status' => $j->status,
            'batas_pendaftaran' => null,
            'diterbitkanPada' => ($j->tanggal_penimbangan?->toDateString() ?? '').'T00:00:00+07:00',
            'pengurus' => $j->pengurus?->only(['id_pengurus', 'nama']),
        ];
    }

    private function pencairanPayload(JadwalPencairan $j, bool $sudahMengajukan = false): array
    {
        $terdaftar = (int) ($j->terdaftar ?? $j->pencairan()->whereNotIn('status', ['ditolak', 'batal'])->count());

        return [
            'id' => (int) $j->id_jadwal_pencairan,
            'id_jadwal_pencairan' => (int) $j->id_jadwal_pencairan,
            'jenis' => 'pencairan',
            'judul' => 'Pencairan Dana Cash Bank Sampah',
            'tanggal' => $j->tanggal_pencairan?->toDateString(),
            'mulai' => null,
            'selesai' => null,
            'jam_mulai' => null,
            'jam_selesai' => null,
            'kuota' => (int) $j->kuota,
            'terdaftar' => $terdaftar,
            'tersedia' => $j->status === 'aktif' && $j->tanggal_pencairan?->isSameDay(today()) && $terdaftar < (int) $j->kuota,
            'sudah_mengajukan' => $sudahMengajukan,
            'status' => $j->status,
            'batas_pendaftaran' => $j->tanggal_pencairan?->toDateString(),
            'diterbitkanPada' => ($j->tanggal_pencairan?->toDateString() ?? '').'T00:00:00+07:00',
            'pengurus' => $j->pengurus?->only(['id_pengurus', 'nama']),
        ];
    }
}
