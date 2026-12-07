import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/laporan_export_service.dart';
import '../../widgets/tombol_ekspor.dart';

const sampahGreen = Color(0xFF0D735B);
const sampahMint = Color(0xFF59CBA9);
const sampahCream = Color(0xFFF0F0E8);

String rupiahSampah(int value) {
  final text = value.toString();
  final result = StringBuffer();

  for (int i = 0; i < text.length; i++) {
    result.write(text[i]);
    final remaining = text.length - i - 1;

    if (remaining > 0 && remaining % 3 == 0) {
      result.write('.');
    }
  }

  return 'Rp $result';
}

class KategoriSampah {
  KategoriSampah({
    required this.nama,
    required this.kode,
    required this.warna,
    required this.nilai,
    required this.hargaPerKg,
    this.berat = 0,
  });

  final String nama;
  final String kode;
  final Color warna;
  final int hargaPerKg;
  final double berat;
  int nilai;

  double persentase(int total) => total == 0 ? 0 : nilai / total * 100;
}

class SetoranSampah {
  final int? id;
  final String nama;
  final String berat;
  final int nilai;
  final String kategori;
  final String status;

  SetoranSampah({
    this.id,
    required this.nama,
    required this.berat,
    required this.nilai,
    required this.kategori,
    this.status = 'sukses',
  });
}

class RekapSampahPage extends StatefulWidget {
  final bool showBottomBar;

  const RekapSampahPage({super.key, this.showBottomBar = true});

  @override
  State<RekapSampahPage> createState() => _RekapSampahPageState();
}

class _RekapSampahPageState extends State<RekapSampahPage> {
  List<KategoriSampah> kategori = [];

  List<SetoranSampah> setoran = [];

  int _saldoKas = 0;

  int get totalNilai => kategori.fold(0, (total, item) => total + item.nilai);

  @override
  void initState() {
    super.initState();
    _muatRekap();
  }

  Future<void> _muatRekap() async {
    try {
      final hasil = await Future.wait([
        ApiClient.rekapSampah(),
        ApiClient.transaksi(),
        ApiClient.rekapKas(),
      ]);
      if (!mounted) return;

      final rekap = hasil[0];
      final trx = hasil[1];
      final kas = hasil[2];

      if (rekap.isSuccess) {
        final items = rekap.data?['items'];
        if (items is List) {
          setState(() {
            kategori = items.whereType<Map>().map((e) {
              final m = Map<String, dynamic>.from(e);
              final berat = (m['total_berat_kg'] as num?)?.toDouble() ?? 0;
              final nilai = (m['total_nilai'] as num?)?.toInt() ?? 0;
              return KategoriSampah(
                nama: m['kategori']?.toString() ?? '-',
                kode: '',
                warna: _warnaDari(m['warna']?.toString()),
                nilai: nilai,
                hargaPerKg: berat > 0 ? (nilai / berat).round() : 0,
                berat: berat,
              );
            }).toList();
          });
        }
      }

      if (trx.isSuccess) {
        setState(() {
          setoran = trx.dataList.map((t) {
            final items = t['items'] as List? ?? [];
            final pertama = items.isNotEmpty && items.first is Map
                ? Map<String, dynamic>.from(items.first as Map)
                : <String, dynamic>{};
            final warga = t['warga'];
            return SetoranSampah(
              id: (t['id'] as num?)?.toInt(),
              nama: warga is Map ? (warga['nama'] ?? '-').toString() : '-',
              berat: '${t['total_berat_kg'] ?? 0} Kg',
              nilai: (t['total_nilai'] as num?)?.toInt() ?? 0,
              kategori: pertama['kategori']?.toString() ?? '-',
              status: t['status']?.toString() ?? 'sukses',
            );
          }).toList();
        });
      }

      if (kas.isSuccess) {
        final saldo = (kas.data?['saldo'] as num?)?.toInt() ?? 0;
        setState(() => _saldoKas = saldo);
      }
    } catch (_) {
      // Biarkan kosong bila server tidak dapat dihubungi.
    }
  }

  Color _warnaDari(String? hex) {
    if (hex != null && hex.startsWith('#') && hex.length == 7) {
      return Color(int.parse('FF${hex.substring(1)}', radix: 16));
    }
    return sampahGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: sampahCream,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    saldoCard(),
                    const SizedBox(height: 20),
                    panelBarKategori(),
                    const SizedBox(height: 18),
                    panelSetoran(),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: TombolEkspor(
                        color: sampahGreen,
                        onPdf: _cetakPdf,
                        onExcel: _simpanExcel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.showBottomBar) bottomBar(),
          ],
        ),
      ),
    );
  }

  // Kartu saldo kas
  Widget saldoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C725B), Color(0xFF19B88E)],
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_outlined, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Total Tabungan Kas Posko Aktif',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            rupiahSampah(_saldoKas),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Text(
            'Pemasukan penimbangan dikurangi pencairan selesai',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // Rekap penjualan berdasarkan kategori sampah
  Widget panelBarKategori() {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFFB7E8D8),
                child: Icon(Icons.bar_chart, color: sampahGreen),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Penjualan per Kategori Sampah',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Text('Bulan Ini', style: TextStyle(fontSize: 10)),
            ],
          ),
          const SizedBox(height: 16),

          if (kategori.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 40, color: Colors.black26),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada data rekap sampah bulan ini.',
                      style: TextStyle(fontSize: 12, color: Colors.black45),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 19,
                child: Row(
                  children: kategori.where((item) => item.nilai > 0).map((
                    item,
                  ) {
                    return Expanded(
                      flex: item.nilai,
                      child: Tooltip(
                        message:
                            '${item.nama}: ${rupiahSampah(item.nilai)} '
                            '(${item.persentase(totalNilai).toStringAsFixed(1)}%)',
                        child: Container(color: item.warna),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Total: ${rupiahSampah(totalNilai)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
            const SizedBox(height: 8),

            ...kategori.map(kartuKategori),
          ],
        ],
      ),
    );
  }

  Widget kartuKategori(KategoriSampah item) {
    final persen = item.persentase(totalNilai);

    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFE1E0DA),
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(
              color: item.warna,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.nama} (${item.kode})',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${persen.toStringAsFixed(1)}% dari total',
                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rupiahSampah(item.nilai),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${rupiahSampah(item.hargaPerKg)}/kg',
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF526F16),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Riwayat setoran sampah
  Widget panelSetoran() {
    return panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFFB7E8D8),
                child: Icon(Icons.receipt_long, color: sampahGreen),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rekap Setor Sampah',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Text('Bulan Ini', style: TextStyle(fontSize: 11)),
            ],
          ),
          const SizedBox(height: 14),
          if (setoran.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 40, color: Colors.black26),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada setoran sampah bulan ini.',
                      style: TextStyle(fontSize: 12, color: Colors.black45),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...setoran.map(kartuSetoran),
        ],
      ),
    );
  }

  Widget kartuSetoran(SetoranSampah item) {
    final warna =
        kategori.where((k) => k.nama == item.kategori).firstOrNull?.warna ??
        sampahGreen;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFE1E0DA),
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nama,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.berat} • ${item.kategori}',
                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+ ${rupiahSampah(item.nilai)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.status == 'batal' ? 'Dibatalkan' : 'Lihat rincian',
                style: TextStyle(
                  fontSize: 10,
                  color: item.status == 'batal'
                      ? Colors.red
                      : const Color(0xFF526F16),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (item.id != null && item.status == 'sukses')
            IconButton(
              tooltip: 'Batalkan transaksi',
              onPressed: () => _batalkanTransaksi(item),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              icon: const Icon(
                Icons.cancel_outlined,
                size: 19,
                color: Colors.red,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _batalkanTransaksi(SetoranSampah item) async {
    final id = item.id;
    if (id == null) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Transaksi?'),
        content: Text(
          'Transaksi ${item.nama} senilai ${rupiahSampah(item.nilai)} akan '
          'dibatalkan dan saldo warga disesuaikan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    final res = await ApiClient.batalkanTransaksi(id);
    if (!mounted) return;

    if (!res.isSuccess) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.firstError)));
      return;
    }

    await _muatRekap();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Transaksi dibatalkan.')));
  }

  Widget panel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1DCD8)),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }

  Future<void> _cetakPdf() async {
    await LaporanExportService.cetakPdf(
      judul: 'Rekap Penimbangan Sampah',
      periode: 'Semua data',
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_RekapSampah_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Future<void> _simpanExcel() async {
    await LaporanExportService.simpanExcel(
      judul: 'Rekap Penimbangan Sampah',
      periode: 'Semua data',
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_RekapSampah_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  List<String> _ringkasanLaporan() {
    return [
      'Total nilai sampah: ${rupiahSampah(totalNilai)}',
      'Jumlah kategori: ${kategori.length}',
      'Jumlah transaksi: ${setoran.length}',
    ];
  }

  List<LaporanTabel> _tabelLaporan() {
    return [
      LaporanTabel(
        judul: 'Rekap per Kategori',
        kolom: const ['Kategori', 'Berat (kg)', 'Nilai', 'Harga/kg'],
        baris: kategori
            .map(
              (item) => [
                item.nama,
                item.berat.toStringAsFixed(2),
                rupiahSampah(item.nilai),
                rupiahSampah(item.hargaPerKg),
              ],
            )
            .toList(),
      ),
      LaporanTabel(
        judul: 'Riwayat Setoran',
        kolom: const ['Nama Warga', 'Berat', 'Kategori', 'Nilai', 'Status'],
        baris: setoran
            .map(
              (item) => [
                item.nama,
                item.berat,
                item.kategori,
                rupiahSampah(item.nilai),
                item.status == 'batal' ? 'Dibatalkan' : 'Sukses',
              ],
            )
            .toList(),
      ),
    ];
  }

  Widget bottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: sampahCream,
        border: Border(top: BorderSide(color: Color(0xFFE5E4DC))),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _NavItem(Icons.verified_user_outlined, 'Verifikasi'),
          _NavItem(Icons.assignment_outlined, 'Katalog'),
          _NavItem(Icons.groups_2_outlined, 'Antrean'),
          _NavItem(Icons.bar_chart, 'Rekap'),
          _NavItem(Icons.person_outline, 'Pengurus'),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _NavItem(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: sampahGreen, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: sampahGreen,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
