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
    this.idKategori,
    required this.nama,
    required this.kode,
    required this.kelompok,
    required this.warna,
    required this.nilai,
    required this.hargaPerKg,
    this.berat = 0,
  });

  final int? idKategori;
  final String nama;
  final String kode;
  final String kelompok;
  final Color warna;
  final int hargaPerKg;
  final double berat;
  int nilai;

  double persentase(int total) => total == 0 ? 0 : nilai / total * 100;
}

class DetailSetoranSampah {
  const DetailSetoranSampah({
    this.idKategori,
    required this.nama,
    required this.berat,
    required this.hargaPerKg,
    required this.subtotal,
  });

  final int? idKategori;
  final String nama;
  final double? berat;
  final int? hargaPerKg;
  final int? subtotal;
}

class SetoranSampah {
  final int? id;
  final int? idKategori;
  final String nama;
  final String berat;
  final int nilai;
  final String kategori;
  final String status;
  final List<DetailSetoranSampah> rincian;

  SetoranSampah({
    this.id,
    this.idKategori,
    required this.nama,
    required this.berat,
    required this.nilai,
    required this.kategori,
    this.status = 'sukses',
    this.rincian = const [],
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
  int _bulanDipilih = DateTime.now().month;
  int _tahunDipilih = DateTime.now().year;
  bool _memuat = false;
  String? _errorRekap;
  int _nomorPermintaan = 0;
  static const int _batasPreview = 5;
  static const Map<String, Color> _warnaKelompok = {
    'Plastik': Color(0xFF2E7D32),
    'Kertas & Kardus': Color(0xFFEF6C00),
    'Limbah': Color(0xFFC62828),
    'Logam': Color(0xFF1565C0),
  };

  static const List<String> _daftarBulan = [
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

  String get _labelPeriode => '${_daftarBulan[_bulanDipilih]} $_tahunDipilih';

  DateTime get _tanggalAwal =>
      DateTime(_tahunDipilih, _bulanDipilih == 0 ? 1 : _bulanDipilih, 1);

  DateTime get _tanggalAkhir => _bulanDipilih == 0
      ? DateTime(_tahunDipilih, 12, 31)
      : DateTime(_tahunDipilih, _bulanDipilih + 1, 0);

  String _formatTanggal(DateTime tanggal) =>
      tanggal.toIso8601String().split('T').first;

  int get totalNilai => kategori.fold(0, (total, item) => total + item.nilai);

  @override
  void initState() {
    super.initState();
    _muatRekap();
  }

  Future<void> _muatRekap() async {
    if (!mounted) return;
    final nomorPermintaan = ++_nomorPermintaan;
    final awal = _formatTanggal(_tanggalAwal);
    final akhir = _formatTanggal(_tanggalAkhir);

    setState(() {
      _memuat = true;
      _errorRekap = null;
    });

    try {
      final hasil = await Future.wait([
        ApiClient.rekapSampah(awal: awal, akhir: akhir),
        ApiClient.transaksiRekap(dari: awal, sampai: akhir),
        // Pertahankan periode dan perhitungan kartu saldo sebelumnya.
        ApiClient.rekapKas(),
      ]);
      if (!mounted || nomorPermintaan != _nomorPermintaan) return;

      final rekap = hasil[0];
      final trx = hasil[1];
      final kas = hasil[2];

      if (kas.isSuccess) {
        final saldo = (kas.data?['saldo'] as num?)?.toInt() ?? 0;
        setState(() => _saldoKas = saldo);
      }

      if (!rekap.isSuccess || !trx.isSuccess) {
        setState(() {
          kategori = [];
          setoran = [];
          _errorRekap = !rekap.isSuccess ? rekap.firstError : trx.firstError;
        });
        return;
      }

      final items = rekap.data?['items'];
      if (items is! List) {
        throw const FormatException('Format rekap sampah tidak valid.');
      }

      final kategoriBaru = items.whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        final berat = (m['total_berat_kg'] as num?)?.toDouble() ?? 0;
        final nilai = (m['total_nilai'] as num?)?.toInt() ?? 0;
        final idKategori = _bacaIdKategori(m);
        final nama = m['kategori']?.toString() ?? '-';
        final kelompok = _kelompokKategori(
          nama,
          kelompokApi: m['kelompok']?.toString(),
        );
        return KategoriSampah(
          idKategori: idKategori,
          nama: nama,
          kode: '',
          kelompok: kelompok,
          warna: _warnaKelompok[kelompok] ?? sampahGreen,
          nilai: nilai,
          hargaPerKg: berat > 0 ? (nilai / berat).round() : 0,
          berat: berat,
        );
      }).toList();

      final setoranBaru = trx.dataList.map((t) {
        final items = t['items'];
        final rincian = items is List
            ? items.whereType<Map>().map((e) {
                final p = Map<String, dynamic>.from(e);
                return DetailSetoranSampah(
                  idKategori: _bacaIdKategori(p),
                  nama: (p['nama_sampah'] ?? p['kategori'] ?? '-').toString(),
                  berat: _bacaAngka(p['berat_kg'] ?? p['berat']),
                  hargaPerKg: _bacaAngka(p['harga_per_kg'])?.toInt(),
                  subtotal: _bacaAngka(p['subtotal'])?.toInt(),
                );
              }).toList()
            : <DetailSetoranSampah>[];
        final pertama = rincian.firstOrNull;
        final warga = t['warga'];
        return SetoranSampah(
          id: (t['id'] as num?)?.toInt(),
          idKategori: pertama?.idKategori,
          nama: warga is Map ? (warga['nama'] ?? '-').toString() : '-',
          berat: '${t['total_berat_kg'] ?? 0} Kg',
          nilai: (t['total_nilai'] as num?)?.toInt() ?? 0,
          kategori: pertama?.nama ?? '-',
          status: t['status']?.toString() ?? 'sukses',
          rincian: rincian,
        );
      }).toList();

      setState(() {
        kategori = kategoriBaru;
        setoran = setoranBaru;
      });
    } catch (_) {
      if (!mounted || nomorPermintaan != _nomorPermintaan) return;

      setState(() {
        kategori = [];
        setoran = [];
        _errorRekap = 'Gagal memuat data rekap sampah.';
      });
    } finally {
      if (mounted && nomorPermintaan == _nomorPermintaan) {
        setState(() => _memuat = false);
      }
    }
  }

  int? _bacaIdKategori(Map<String, dynamic> data) {
    final nested = data['kategori'];
    final nilai =
        data['kategori_id'] ??
        data['id_kategori'] ??
        (nested is Map ? nested['id_kategori'] ?? nested['id'] : null);
    final id = nilai is num ? nilai.toInt() : int.tryParse('$nilai');
    return id != null && id > 0 ? id : null;
  }

  double? _bacaAngka(dynamic nilai) =>
      nilai is num ? nilai.toDouble() : double.tryParse('$nilai');

  // Cadangan untuk API lama dan riwayat setoran batal.
  String _kelompokKategori(String nama, {String? kelompokApi}) {
    if (kelompokApi != null && _warnaKelompok.containsKey(kelompokApi)) {
      return kelompokApi;
    }
    final teks = nama.trim().toLowerCase();
    if (RegExp(r'aki|baterai|jelantah|obat|limbah|elektronik').hasMatch(teks)) {
      return 'Limbah';
    }
    if (RegExp(
      r'logam|aluminium|alumunium|kaleng|besi|baja|tembaga|kuningan|seng|stainless|alumun|alma',
    ).hasMatch(teks)) {
      return 'Logam';
    }
    if (RegExp(r'kertas|kardus|karton|koran|buku|hvs|majalah').hasMatch(teks)) {
      return 'Kertas & Kardus';
    }
    if (RegExp(
      r'plastik|gelas cup|ember|galon|tutup botol|botol|kresek|kantong|kaset cd|hdpe|pet|pvc|polipropilen|sedotan|polypro',
    ).hasMatch(teks)) {
      return 'Plastik';
    }
    return 'Limbah';
  }

  Color _warnaSetoran(int? id, String nama) {
    final data = id != null
        ? kategori.where((k) => k.idKategori == id).firstOrNull
        : kategori.where((k) => k.nama == nama).firstOrNull;
    return data?.warna ??
        _warnaKelompok[_kelompokKategori(nama)] ??
        sampahGreen;
  }

  Map<String, int> get _totalPerKelompok {
    final hasil = <String, int>{
      for (final nama in _warnaKelompok.keys) nama: 0,
    };
    for (final item in kategori) {
      hasil[item.kelompok] = (hasil[item.kelompok] ?? 0) + item.nilai;
    }
    return hasil;
  }

  Widget pemilihPeriode() {
    final tahunSekarang = DateTime.now().year;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _kotakFilter(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _bulanDipilih,
              items: List.generate(
                _daftarBulan.length,
                (index) => DropdownMenuItem<int>(
                  value: index,
                  child: Text(
                    _daftarBulan[index],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              onChanged: _memuat
                  ? null
                  : (value) {
                      if (value == null || value == _bulanDipilih) return;
                      setState(() => _bulanDipilih = value);
                      _muatRekap();
                    },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: _kotakFilter(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _tahunDipilih,
              items: List.generate(
                tahunSekarang - 2000 + 1,
                (index) => DropdownMenuItem<int>(
                  value: tahunSekarang - index,
                  child: Text(
                    '${tahunSekarang - index}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              onChanged: _memuat
                  ? null
                  : (value) {
                      if (value == null || value == _tahunDipilih) return;
                      setState(() => _tahunDipilih = value);
                      _muatRekap();
                    },
            ),
          ),
        ),
      ],
    );
  }

  Widget _kotakFilter({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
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
                    pemilihPeriode(),
                    const SizedBox(height: 18),
                    if (_memuat)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(color: sampahGreen),
                        ),
                      )
                    else if (_errorRekap != null)
                      Center(
                        child: Column(
                          children: [
                            Text(_errorRekap!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: _muatRekap,
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    else ...[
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
                      'Belum ada data rekap sampah pada periode ini.',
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
                  children: _totalPerKelompok.entries
                      .where((item) => item.value > 0)
                      .map(
                        (item) => Expanded(
                          flex: item.value,
                          child: Tooltip(
                            message: '${item.key}: ${rupiahSampah(item.value)}',
                            child: Container(color: _warnaKelompok[item.key]),
                          ),
                        ),
                      )
                      .toList(),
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

            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: _warnaKelompok.entries
                  .map(
                    (item) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(radius: 5, backgroundColor: item.value),
                        const SizedBox(width: 5),
                        Text(item.key, style: const TextStyle(fontSize: 10)),
                      ],
                    ),
                  )
                  .toList(),
            ),
            ...kategori.take(_batasPreview).map(kartuKategori),
            if (kategori.length > _batasPreview)
              _tombolLihatSemua(kategori.length, _lihatSemuaKategori),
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
                  item.nama,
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
                      'Belum ada setoran sampah pada periode ini.',
                      style: TextStyle(fontSize: 12, color: Colors.black45),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ...setoran.take(_batasPreview).map(kartuSetoran),
            if (setoran.length > _batasPreview)
              _tombolLihatSemua(setoran.length, _lihatSemuaSetoran),
          ],
        ],
      ),
    );
  }

  Widget kartuSetoran(SetoranSampah item, {VoidCallback? sebelumBatal}) {
    final warna = _warnaSetoran(item.idKategori, item.kategori);
    final teksJenis = item.rincian.length > 1
        ? '${item.kategori} +${item.rincian.length - 1} lainnya'
        : item.kategori;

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
                  '${item.berat} • $teksJenis',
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
              if (item.status == 'batal')
                const Text(
                  'Dibatalkan',
                  style: TextStyle(fontSize: 10, color: Colors.red),
                ),
              TextButton(
                onPressed: () => _lihatRincianSetoran(item),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF526F16),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lihat rincian',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (item.id != null && item.status == 'sukses')
            IconButton(
              tooltip: 'Batalkan transaksi',
              onPressed: () {
                sebelumBatal?.call();
                _batalkanTransaksi(item);
              },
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

  Widget _tombolLihatSemua(int jumlah, VoidCallback onPressed) {
    return Center(
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.list_alt, size: 17),
        label: Text('Lihat Semua ($jumlah)'),
        style: TextButton.styleFrom(foregroundColor: sampahGreen),
      ),
    );
  }

  Future<void> _lihatSemuaKategori() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Penjualan per Kategori Sampah'),
        content: SizedBox(
          width: 460,
          height: MediaQuery.sizeOf(dialogContext).height * 0.48,
          child: ListView.builder(
            itemCount: kategori.length,
            itemBuilder: (_, index) => kartuKategori(kategori[index]),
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

  Future<void> _lihatSemuaSetoran() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rekap Setor Sampah'),
        content: SizedBox(
          width: 460,
          height: MediaQuery.sizeOf(dialogContext).height * 0.48,
          child: ListView.builder(
            itemCount: setoran.length,
            itemBuilder: (_, index) => kartuSetoran(
              setoran[index],
              sebelumBatal: () => Navigator.pop(dialogContext),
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

  Future<void> _lihatRincianSetoran(SetoranSampah item) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rincian Setoran Sampah'),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.nama,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text('Total berat: ${item.berat}'),
                if (item.status == 'batal')
                  const Text(
                    'Status: Dibatalkan',
                    style: TextStyle(color: Colors.red),
                  ),
                const Divider(),
                if (item.rincian.isEmpty)
                  const Text('Detail jenis sampah tidak tersedia.')
                else
                  ...item.rincian.map(
                    (detail) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 6,
                            backgroundColor: _warnaSetoran(
                              detail.idKategori,
                              detail.nama,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  detail.nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${detail.berat?.toStringAsFixed(2) ?? "-"} kg × '
                                  '${detail.hargaPerKg == null ? "-" : rupiahSampah(detail.hargaPerKg!)} /kg',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            detail.subtotal == null
                                ? '-'
                                : rupiahSampah(detail.subtotal!),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Divider(),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total transaksi',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      rupiahSampah(item.nilai),
                      style: const TextStyle(
                        color: sampahGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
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
      periode: _labelPeriode,
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_RekapSampah_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Future<void> _simpanExcel() async {
    await LaporanExportService.simpanExcel(
      judul: 'Rekap Penimbangan Sampah',
      periode: _labelPeriode,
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
