<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pencairan;
use App\Models\TransaksiPenimbangan;
use App\Models\Warga;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class RekapController extends Controller
{
    public function sampah(Request $request): JsonResponse
    {
        [$awal, $akhir] = $this->periode($request);

        return response()->json([
            'data' => $this->sampahData($awal, $akhir),
        ]);
    }

    public function kas(Request $request): JsonResponse
    {
        [$awal, $akhir] = $this->periode($request);

        return response()->json([
            'data' => $this->kasData($awal, $akhir),
        ]);
    }

    public function gabungan(Request $request): JsonResponse
    {
        [$awal, $akhir] = $this->periode($request);

        $sampah = $this->sampahData($awal, $akhir);
        $kas = $this->kasData($awal, $akhir);

        $topWargaRows = TransaksiPenimbangan::query()
            ->join('antrian as a', 'a.id_antrian', '=', 'transaksi_penimbangan.id_antrian')
            ->join('warga as w', 'w.id_warga', '=', 'a.id_warga')
            ->where('transaksi_penimbangan.status', 'sukses')
            ->whereBetween('transaksi_penimbangan.tanggal_transaksi', [$awal, $akhir])
            ->groupBy('w.id_warga', 'w.nama')
            ->selectRaw('w.id_warga, w.nama,
                SUM(transaksi_penimbangan.total_nilai) as total_nilai,
                SUM(transaksi_penimbangan.total_berat) as total_berat_kg')
            ->orderByDesc('total_nilai')
            ->limit(5)
            ->get();

        // no_hp dienkripsi at-rest, jadi tidak boleh diambil lewat selectRaw
        // (hasilnya ciphertext). Ambil lewat model agar cast `encrypted` aktif.
        $phones = Warga::query()
            ->whereIn('id_warga', $topWargaRows->pluck('id_warga'))
            ->pluck('no_hp', 'id_warga');

        $topWarga = $topWargaRows
            ->map(fn ($row) => [
                'warga' => [
                    'id' => (int) $row->id_warga,
                    'id_warga' => (int) $row->id_warga,
                    'nama' => $row->nama,
                    'whatsapp' => $phones[(int) $row->id_warga] ?? null,
                ],
                'total_nilai' => (float) $row->total_nilai,
                'total_berat_kg' => (float) $row->total_berat_kg,
            ]);

        return response()->json([
            'data' => [
                'periode' => $sampah['periode'],
                'sampah' => $sampah,
                'kas' => $kas,
                'top_warga' => $topWarga,
            ],
        ]);
    }

    private function sampahData(Carbon $awal, Carbon $akhir): array
    {
        $rows = TransaksiPenimbangan::query()
            ->join('detail_transaksi as d', 'd.id_transaksi', '=', 'transaksi_penimbangan.id_transaksi')
            ->join('kategori_sampah as k', 'k.id_kategori', '=', 'd.id_kategori')
            ->where('transaksi_penimbangan.status', 'sukses')
            ->whereBetween('transaksi_penimbangan.tanggal_transaksi', [$awal, $akhir])
            ->groupBy('k.id_kategori', 'k.nama_kategori')
            ->selectRaw('k.id_kategori as kategori_id, k.nama_kategori as kategori,
                SUM(d.berat) as total_berat_kg,
                SUM(d.subtotal) as total_nilai')
            ->orderByDesc('total_nilai')
            ->get();

        $totalNilai = (float) $rows->sum('total_nilai');

        $items = $rows->map(fn ($r) => [
            'kategori_id' => (int) $r->kategori_id,
            'kategori' => $r->kategori,
            'kelompok' => $this->kelompokKategori((string) $r->kategori),
            'warna' => $this->warnaKategori((string) $r->kategori),
            'total_berat_kg' => (float) $r->total_berat_kg,
            'total_nilai' => (float) $r->total_nilai,
            'persentase' => $totalNilai > 0
                ? round((float) $r->total_nilai / $totalNilai * 100, 1)
                : 0,
        ]);

        return [
            'periode' => [
                'awal' => $awal->toDateString(),
                'akhir' => $akhir->toDateString(),
            ],
            'items' => $items,
            'total_berat_kg' => round((float) $rows->sum('total_berat_kg'), 2),
            'total_nilai' => round($totalNilai, 2),
        ];
    }

    private function kasData(Carbon $awal, Carbon $akhir): array
    {
        $pemasukan = (float) TransaksiPenimbangan::where('status', 'sukses')
            ->whereBetween('tanggal_transaksi', [$awal, $akhir])
            ->sum('total_nilai');

        $pengeluaran = (float) Pencairan::where('status', 'selesai')
            ->whereBetween('tanggal_pencairan', [$awal, $akhir])
            ->sum('jumlah');

        $menunggu = (float) Pencairan::whereIn('status', ['diajukan', 'disetujui'])
            ->whereBetween('tanggal_pengajuan', [$awal, $akhir])
            ->sum('jumlah');

        return [
            'periode' => [
                'awal' => $awal->toDateString(),
                'akhir' => $akhir->toDateString(),
            ],
            'pemasukan' => round($pemasukan, 2),
            'pengeluaran' => round($pengeluaran, 2),
            'saldo' => round($pemasukan - $pengeluaran, 2),
            'pencairan_menunggu' => round($menunggu, 2),
            'jumlah_transaksi' => TransaksiPenimbangan::where('status', 'sukses')
                ->whereBetween('tanggal_transaksi', [$awal, $akhir])
                ->count(),
        ];
    }

    /**
     * @return array{0: Carbon, 1: Carbon}
     */
    private function periode(Request $request): array
    {
        $request->validate([
            'periode_awal' => ['nullable', 'date'],
            'periode_akhir' => ['nullable', 'date', 'after_or_equal:periode_awal'],
            'awal' => ['nullable', 'date'],
            'akhir' => ['nullable', 'date', 'after_or_equal:awal'],
        ]);

        $awalInput = $request->query('periode_awal', $request->query('awal'));
        $akhirInput = $request->query('periode_akhir', $request->query('akhir'));

        $awal = $awalInput
            ? Carbon::parse($awalInput)->startOfDay()
            : now()->startOfMonth();

        $akhir = $akhirInput
            ? Carbon::parse($akhirInput)->endOfDay()
            : now()->endOfDay();

        return [$awal, $akhir];
    }

    private function kelompokKategori(string $nama): string
    {
        // Katalog saat ini menyimpan jenis sampah, bukan kolom kelompok induk.
        $nama = strtolower(trim($nama));

        // Cocokkan limbah khusus lebih dahulu, lalu logam, kertas, plastik.
        return match (true) {
            preg_match('/aki|baterai|jelantah|obat|limbah|elektronik/', $nama) === 1 => 'Limbah',
            preg_match('/logam|aluminium|alumunium|kaleng|besi|baja|tembaga|kuningan|seng|stainless|alumun|alma/', $nama) === 1 => 'Logam',
            preg_match('/kertas|kardus|karton|koran|buku|hvs|majalah/', $nama) === 1 => 'Kertas & Kardus',
            preg_match('/plastik|gelas cup|ember|galon|tutup botol|botol|kresek|kantong|kaset cd|hdpe|pet|pvc|polipropilen|sedotan|polypro/', $nama) === 1 => 'Plastik',
            // Kelompok tampilan untuk nama baru yang belum dikenali.
            default => 'Limbah',
        };
    }

    private function warnaKategori(string $nama): string
    {
        return match ($this->kelompokKategori($nama)) {
            'Plastik' => '#2E7D32',
            'Kertas & Kardus' => '#EF6C00',
            'Limbah' => '#C62828',
            'Logam' => '#1565C0',
        };
    }
}
