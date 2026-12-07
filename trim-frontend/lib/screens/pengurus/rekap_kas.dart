import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/laporan_export_service.dart';
import '../../widgets/tombol_ekspor.dart';

const kasGreen = Color(0xFF0D735B);
const kasMint = Color(0xFF59CBA9);
const kasLime = Color(0xFFBAF451);
const kasCream = Color(0xFFF0F0E8);

String formatRupiah(int value) {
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

class TransaksiKas {
  final String nama;
  final String bulan;
  final String waktu;
  final int nominal;
  final bool disetujui;

  TransaksiKas({
    required this.nama,
    required this.bulan,
    required this.waktu,
    required this.nominal,
    required this.disetujui,
  });
}

class RekapKasPage extends StatefulWidget {
  final bool showBottomBar;

  const RekapKasPage({super.key, this.showBottomBar = true});

  @override
  State<RekapKasPage> createState() => _RekapKasPageState();
}

class _RekapKasPageState extends State<RekapKasPage> {
  String bulanDipilih = 'Semua Bulan';
  bool tampilSemua = false;

  List<TransaksiKas> transaksi = [];

  int _saldoKas = 0;

  List<String> daftarBulan = const [
    'Semua Bulan',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _muatKas();
  }

  Future<void> _muatKas() async {
    try {
      final hasil = await Future.wait([
        ApiClient.get('/pencairan'),
        ApiClient.rekapKas(),
      ]);
      if (!mounted) return;

      final res = hasil[0];
      if (res.isSuccess) {
        final items = res.dataList.map((p) {
          final waktu = DateTime.tryParse(p['diajukan_pada']?.toString() ?? '');
          final warga = p['warga'];
          return TransaksiKas(
            nama: warga is Map ? (warga['nama'] ?? '-').toString() : '-',
            bulan: _namaBulan(waktu?.month),
            waktu: waktu == null
                ? '-'
                : '${waktu.hour.toString().padLeft(2, '0')}:'
                      '${waktu.minute.toString().padLeft(2, '0')}',
            nominal: (p['nominal'] as num?)?.toInt() ?? 0,
            disetujui: [
              'disetujui',
              'selesai',
            ].contains(p['status']?.toString()),
          );
        }).toList();

        setState(() => transaksi = items);
      }

      final rekap = hasil[1];
      if (rekap.isSuccess) {
        final saldo = (rekap.data?['saldo'] as num?)?.toInt() ?? 0;
        setState(() => _saldoKas = saldo);
      }
    } catch (_) {
      // Biarkan kosong bila server tidak dapat dihubungi.
    }
  }

  String _namaBulan(int? bulan) {
    const nama = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    if (bulan == null || bulan < 1 || bulan > 12) return '-';
    return nama[bulan];
  }

  List<TransaksiKas> get transaksiDisetujui {
    return transaksi.where((item) {
      return item.disetujui &&
          (bulanDipilih == 'Semua Bulan' || item.bulan == bulanDipilih);
    }).toList();
  }

  int get totalPencairan {
    return transaksiDisetujui.fold(0, (total, item) => total + item.nominal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kasCream,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    kartuSaldo(),
                    const SizedBox(height: 20),
                    pemilihBulan(),
                    const SizedBox(height: 20),
                    kartuTotal(),
                    const SizedBox(height: 20),
                    judulRiwayat(),
                    const SizedBox(height: 8),

                    if (transaksiDisetujui.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Belum ada pencairan pada bulan ini.'),
                        ),
                      )
                    else
                      ...((tampilSemua
                              ? transaksiDisetujui
                              : transaksiDisetujui.take(5))
                          .map(kartuTransaksi)),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: tambahPencairan,
                        icon: const Icon(Icons.add),
                        label: const Text('Kelola Pengajuan Pencairan'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kasGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    TombolEkspor(
                      color: kasGreen,
                      onPdf: _cetakPdf,
                      onExcel: _simpanExcel,
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Saldo dihitung otomatis dari data penimbangan dan pencairan.',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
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

  // Kartu total tabungan kas
  Widget kartuSaldo() {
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
            formatRupiah(_saldoKas),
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

  // Filter berdasarkan bulan
  Widget pemilihBulan() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: bulanDipilih,
          isExpanded: true,
          items: daftarBulan.map((bulan) {
            return DropdownMenuItem(value: bulan, child: Text(bulan));
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                bulanDipilih = value;
                tampilSemua = false;
              });
            }
          },
        ),
      ),
    );
  }

  // Total pencairan sesuai bulan yang dipilih
  Widget kartuTotal() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFA),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Pencairan Dana',
                  style: TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${transaksiDisetujui.length} pencairan cash',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            formatRupiah(totalPencairan),
            style: const TextStyle(
              color: Color(0xFFFF6B65),
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // Judul riwayat pencairan
  Widget judulRiwayat() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 17,
          backgroundColor: Color(0xFFB7E8D8),
          child: Icon(Icons.receipt_long, color: kasGreen, size: 20),
        ),
        const SizedBox(width: 9),
        const Expanded(
          child: Text(
            'Riwayat Pencairan Dana',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              tampilSemua = !tampilSemua;
            });
          },
          child: Text(tampilSemua ? 'Lebih Sedikit' : 'Lihat Semua'),
        ),
      ],
    );
  }

  // Kartu transaksi pencairan
  Widget kartuTransaksi(TransaksiKas item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFA),
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 21,
            backgroundColor: Color(0xFFFFCB69),
            child: Icon(Icons.check_circle_outline, color: kasGreen, size: 29),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nama,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.waktu,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: kasLime,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              formatRupiah(item.nominal),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF46630E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Menampilkan pengajuan pencairan yang benar-benar menunggu di backend.
  Future<void> tambahPencairan() async {
    final res = await ApiClient.get('/pencairan?status=menunggu');
    if (!mounted) return;

    if (!res.isSuccess) {
      _pesanKas(res.firstError);
      return;
    }

    final pending = res.dataList;
    if (pending.isEmpty) {
      _pesanKas('Tidak ada pengajuan pencairan yang menunggu.');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Setujui Pencairan Dana'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: pending.map((p) {
                final warga = p['warga'];
                final nama = warga is Map
                    ? (warga['nama'] ?? '-').toString()
                    : '-';
                final nominal = (p['nominal'] as num?)?.toInt() ?? 0;
                final id = (p['id'] as num?)?.toInt();

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: kasMint,
                    child: Text(
                      nama.isEmpty ? '?' : nama[0].toUpperCase(),
                      style: const TextStyle(
                        color: kasGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    nama,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    formatRupiah(nominal),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Tindakan pencairan',
                    enabled: id != null,
                    onSelected: (value) {
                      Navigator.pop(dialogContext);
                      if (value == 'setujui') {
                        _setujuiDana(id, nama);
                      } else if (value == 'tolak') {
                        _tolakDana(id, nama);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'setujui',
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_outline, size: 20),
                            SizedBox(width: 10),
                            Text('Setujui'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'tolak',
                        child: Row(
                          children: [
                            Icon(
                              Icons.cancel_outlined,
                              size: 20,
                              color: Colors.red,
                            ),
                            SizedBox(width: 10),
                            Text('Tolak', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _setujuiDana(int? id, String nama) async {
    if (id == null) return;

    final approve = await ApiClient.patch('/pencairan/$id/setujui');
    if (!mounted) return;

    if (!approve.isSuccess) {
      _pesanKas(approve.firstError);
      return;
    }

    await _muatKas();
    if (!mounted) return;
    _pesanKas('Pencairan $nama disetujui.');
  }

  Future<void> _tolakDana(int? id, String nama) async {
    if (id == null) return;

    String catatanInput = '';
    final catatan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak Pencairan Dana?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pengajuan pencairan dari $nama akan ditolak. '
              'Saldo warga tidak berubah.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 3,
              onChanged: (v) => catatanInput = v,
              decoration: const InputDecoration(
                labelText: 'Alasan penolakan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, catatanInput.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    if (!mounted || catatan == null) return;

    final res = await ApiClient.tolakPencairan(
      id,
      catatan: catatan.isEmpty ? null : catatan,
    );
    if (!mounted) return;

    if (!res.isSuccess) {
      _pesanKas(res.firstError);
      return;
    }

    await _muatKas();
    if (!mounted) return;
    _pesanKas('Pencairan $nama ditolak.');
  }

  Future<void> _cetakPdf() async {
    await LaporanExportService.cetakPdf(
      judul: 'Rekap Pencairan Dana',
      periode: bulanDipilih,
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_RekapKas_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Future<void> _simpanExcel() async {
    await LaporanExportService.simpanExcel(
      judul: 'Rekap Pencairan Dana',
      periode: bulanDipilih,
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_RekapKas_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  List<String> _ringkasanLaporan() {
    return [
      'Total pencairan: ${formatRupiah(totalPencairan)}',
      'Jumlah pencairan: ${transaksiDisetujui.length}',
      'Bulan: $bulanDipilih',
    ];
  }

  List<LaporanTabel> _tabelLaporan() {
    return [
      LaporanTabel(
        judul: 'Riwayat Pencairan',
        kolom: const ['Nama Warga', 'Bulan', 'Waktu', 'Nominal'],
        baris: transaksiDisetujui
            .map(
              (item) => [
                item.nama,
                item.bulan,
                item.waktu,
                formatRupiah(item.nominal),
              ],
            )
            .toList(),
      ),
    ];
  }

  void _pesanKas(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Navigasi bawah jika halaman dibuka secara mandiri
  Widget bottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: kasCream,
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
        Icon(icon, color: kasGreen, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: kasGreen,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
