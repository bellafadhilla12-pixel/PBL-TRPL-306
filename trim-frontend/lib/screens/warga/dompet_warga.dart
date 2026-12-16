import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/laporan_export_service.dart';
import '../../widgets/tombol_ekspor.dart';
import 'beranda_warga_screen.dart';
import 'profil_warga.dart';

class DompetPage extends StatefulWidget {
  const DompetPage({super.key});

  @override
  State<DompetPage> createState() => _DompetPageState();
}

class _DompetPageState extends State<DompetPage> {
  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color btnGreen = Color(0xFF0F765F);
  static const Color mint = Color(0xFF5BCBAA);
  static const Color lime = Color(0xFFB9EF55);
  static const Color orange = Color(0xFFF0A02A);
  static const Color background = Color(0xFFF0EFE7);
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color grey = Color(0xFF6F6D66);

  // ====== DATA DARI BACKEND ======
  bool _memuat = true;
  int _saldo = 0;
  int _saldoTersedia = 0;
  double _totalBerat = 0;
  double _beratBulanIni = 0;
  String _nama = 'Warga';
  String _alamat = '-';

  List<_Setoran> _semuaSetoran = const [];
  List<_Pencairan> _semuaPencairan = const [];
  static const int _batasPreview = 5;
  int _bulanSetor = DateTime.now().month;
  int _tahunSetor = DateTime.now().year;
  int _bulanCair = DateTime.now().month;
  int _tahunCair = DateTime.now().year;
  bool _memuatSetoran = true;
  bool _memuatPencairan = true;
  String? _errorSetoran;
  String? _errorPencairan;
  int _permintaanSetoran = 0;
  int _permintaanPencairan = 0;
  _JadwalTimbang? _jadwalTimbang;
  Timer? _timerJadwal;
  bool _memuatJadwal = false;

  @override
  void initState() {
    super.initState();
    _muatDompet();
    _muatSetoran();
    _muatPencairan();
    _muatJadwalTimbang();
    // Perubahan jadwal di perangkat pengurus ikut diperbarui selama halaman terbuka.
    _timerJadwal = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _muatJadwalTimbang(),
    );
  }

  @override
  void dispose() {
    _timerJadwal?.cancel();
    super.dispose();
  }

  Future<void> _muatJadwalTimbang() async {
    if (!mounted || _memuatJadwal) return;
    _memuatJadwal = true;
    _JadwalTimbang? jadwal;
    try {
      final res = await ApiClient.jadwal(jenis: 'timbangan', upcoming: true);
      if (res.isSuccess) {
        final sekarang = DateTime.now().toUtc();
        final daftar =
            res.dataList
                .map(_JadwalTimbang.fromJson)
                .whereType<_JadwalTimbang>()
                .where((item) => sekarang.isBefore(item.akhir))
                .toList()
              ..sort((a, b) => a.awal.compareTo(b.awal));
        if (daftar.isNotEmpty) jadwal = daftar.first;
      }
    } catch (_) {
      // Jangan tampilkan jadwal lama apabila data terbaru tidak dapat diperoleh.
    } finally {
      _memuatJadwal = false;
      if (mounted) setState(() => _jadwalTimbang = jadwal);
    }
  }

  Future<void> _muatDompet() async {
    try {
      final hasil = await Future.wait([
        ApiClient.dompet(),
        ApiClient.me(),
        ApiClient.transaksi(),
      ]);
      if (!mounted) return;

      final dompet = hasil[0];
      final me = hasil[1];
      final transaksi = hasil[2];

      var saldo = 0;
      var saldoTersedia = 0;
      var nama = _nama;
      var alamat = _alamat;

      if (dompet.isSuccess && dompet.data != null) {
        final data = dompet.data!;
        saldo = (data['saldo'] as num?)?.toInt() ?? 0;
        saldoTersedia = (data['saldo_tersedia'] as num?)?.toInt() ?? 0;
      }

      if (me.isSuccess && me.data != null) {
        final user = me.data!;
        nama = user['nama']?.toString() ?? nama;
        alamat = user['alamat']?.toString() ?? alamat;
        if (alamat.trim().isEmpty) alamat = '-';
      }

      var totalBerat = 0.0;
      var beratBulanIni = 0.0;
      final sekarang = DateTime.now();
      if (transaksi.isSuccess) {
        for (final item in transaksi.dataList) {
          final berat =
              (item['total_berat_kg'] as num?)?.toDouble() ??
              (item['total_berat'] as num?)?.toDouble() ??
              0;
          totalBerat += berat;

          final tanggal = DateTime.tryParse(
            item['tanggal']?.toString() ??
                item['tanggal_transaksi']?.toString() ??
                '',
          );
          if (tanggal != null &&
              tanggal.year == sekarang.year &&
              tanggal.month == sekarang.month) {
            beratBulanIni += berat;
          }
        }
      }

      setState(() {
        _saldo = saldo;
        _saldoTersedia = saldoTersedia;
        _totalBerat = totalBerat;
        _beratBulanIni = beratBulanIni;
        _nama = nama;
        _alamat = alamat;
      });
    } catch (_) {
      // Biarkan halaman tetap tampil bila server belum menyala.
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  static const List<String> _namaBulan = ['Semua Bulan', ..._namaBulanPanjang];

  String _labelPeriode(int bulan, int tahun) => '${_namaBulan[bulan]} $tahun';

  String get _labelSetor => _labelPeriode(_bulanSetor, _tahunSetor);
  String get _labelCair => _labelPeriode(_bulanCair, _tahunCair);

  bool _sesuaiPeriode(String label, int bulan, int tahun) {
    return bulan == 0
        ? label.endsWith(' $tahun')
        : label == _labelPeriode(bulan, tahun);
  }

  String _tanggalApi(DateTime date) => date.toIso8601String().split('T').first;

  // Gunakan endpoint daftar transaksi yang sudah mendukung pagination.
  // Endpoint tetap membatasi transaksi sesuai warga yang sedang login.
  Future<void> _muatSetoran() async {
    if (!mounted) return;
    final nomorPermintaan = ++_permintaanSetoran;
    final awal = DateTime(_tahunSetor, _bulanSetor == 0 ? 1 : _bulanSetor, 1);
    final akhir = _bulanSetor == 0
        ? DateTime(_tahunSetor, 12, 31)
        : DateTime(_tahunSetor, _bulanSetor + 1, 0);

    setState(() {
      _memuatSetoran = true;
      _errorSetoran = null;
      _semuaSetoran = [];
    });

    try {
      final res = await ApiClient.transaksiRekap(
        dari: _tanggalApi(awal),
        sampai: _tanggalApi(akhir),
      );
      if (!mounted || nomorPermintaan != _permintaanSetoran) return;
      if (!res.isSuccess) {
        setState(() => _errorSetoran = res.firstError);
        return;
      }

      // Sama seperti riwayat dompet sebelumnya: hanya setoran sukses.
      final setoran = res.dataList
          .where((t) => t['status']?.toString() == 'sukses')
          .map(_Setoran.fromTransaksi)
          .toList();
      setState(() => _semuaSetoran = setoran);
    } catch (_) {
      if (!mounted || nomorPermintaan != _permintaanSetoran) return;
      setState(() => _errorSetoran = 'Gagal memuat riwayat setoran.');
    } finally {
      if (mounted && nomorPermintaan == _permintaanSetoran) {
        setState(() => _memuatSetoran = false);
      }
    }
  }

  Future<void> _muatPencairan() async {
    if (!mounted) return;
    final nomorPermintaan = ++_permintaanPencairan;
    setState(() {
      _memuatPencairan = true;
      _errorPencairan = null;
      _semuaPencairan = [];
    });

    try {
      final res = await ApiClient.pencairan();
      if (!mounted || nomorPermintaan != _permintaanPencairan) return;
      if (!res.isSuccess) {
        setState(() => _errorPencairan = res.firstError);
        return;
      }
      final pencairan = res.dataList.map(_Pencairan.fromPencairan).toList()
        ..sort(
          (a, b) =>
              (b.waktu ?? DateTime(1900)).compareTo(a.waktu ?? DateTime(1900)),
        );
      setState(() => _semuaPencairan = pencairan);
    } catch (_) {
      if (!mounted || nomorPermintaan != _permintaanPencairan) return;
      setState(() => _errorPencairan = 'Gagal memuat riwayat pencairan.');
    } finally {
      if (mounted && nomorPermintaan == _permintaanPencairan) {
        setState(() => _memuatPencairan = false);
      }
    }
  }

  List<_Setoran> get _setoran => _semuaSetoran
      .where((e) => _sesuaiPeriode(e.bulan, _bulanSetor, _tahunSetor))
      .toList();

  List<_Pencairan> get _pencairan => _semuaPencairan
      .where((e) => _sesuaiPeriode(e.bulan, _bulanCair, _tahunCair))
      .toList();

  int get _totalSetoran => _setoran.fold(0, (s, e) => s + e.nilai);

  double? get _totalBeratSetoran {
    final data = _setoran;
    if (data.any((item) => item.beratKg == null)) return null;
    return data.fold<double>(0.0, (total, item) => total + item.beratKg!);
  }

  List<BoxShadow> _shadow([double alpha = 0.12]) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: alpha),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  String _angka(int nilai) {
    final s = nilai.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Widget _tombolCairkan() => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _saldoTersedia <= 0 ? null : _ajukanPencairan,
      icon: const Icon(Icons.payments_outlined, color: darkGreen, size: 20),
      label: const Text(
        'Ajukan Pencairan',
        style: TextStyle(
          color: darkGreen,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: cardWhite,
        disabledForegroundColor: Colors.black38,
        side: BorderSide(
          color: _saldoTersedia <= 0 ? Colors.black26 : darkGreen,
          width: 1.2,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );

  Future<void> _ajukanPencairan() async {
    final controller = TextEditingController();

    final nominal = await showDialog<num>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ajukan Pencairan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saldo tersedia: Rp ${_angka(_saldoTersedia)}',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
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
          ElevatedButton(
            onPressed: () {
              final value = num.tryParse(
                controller.text.replaceAll('.', '').replaceAll(',', '').trim(),
              );
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (nominal == null) return;

    if (nominal < 1000) {
      _pesan('Nominal pencairan minimal Rp 1.000.');
      return;
    }

    if (nominal > _saldoTersedia) {
      _pesan('Nominal melebihi saldo tersedia');
      return;
    }

    try {
      final res = await ApiClient.ajukanPencairan(nominal: nominal);
      if (!mounted) return;

      _pesan(res.isSuccess ? res.message : res.firstError);

      if (res.isSuccess) {
        await Future.wait([_muatDompet(), _muatSetoran(), _muatPencairan()]);
      }
    } catch (_) {
      _pesan('Gagal mengirim pengajuan. Cek koneksi server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _identitas(),
              if (_memuat) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(minHeight: 2),
              ],
              const SizedBox(height: 14),
              _saldoCard(),
              const SizedBox(height: 12),
              _tombolCairkan(),
              const SizedBox(height: 22),
              const Text(
                'Riwayat Setor Sampah',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _pemilihPeriode(
                bulan: _bulanSetor,
                tahun: _tahunSetor,
                memuat: _memuatSetoran,
                onBulan: (v) {
                  setState(() => _bulanSetor = v);
                  _muatSetoran();
                },
                onTahun: (v) {
                  setState(() => _tahunSetor = v);
                  _muatSetoran();
                },
              ),
              const SizedBox(height: 12),
              if (_memuatSetoran)
                const Center(child: CircularProgressIndicator(color: darkGreen))
              else if (_errorSetoran != null)
                _pesanRiwayat(_errorSetoran!, _muatSetoran)
              else ...[
                _totalBar(),
                const SizedBox(height: 10),
                if (_setoran.isEmpty)
                  _kosong('Belum ada setoran pada periode ini.')
                else
                  for (final s in _setoran.take(_batasPreview)) ...[
                    _itemSetoran(s),
                    const SizedBox(height: 10),
                  ],
                if (_setoran.length > _batasPreview)
                  _tombolLihatSemua(
                    _setoran.length,
                    () => _lihatSemua(
                      'Riwayat Setor Sampah',
                      _labelSetor,
                      _setoran,
                      _itemSetoran,
                    ),
                  ),
              ],
              if (!_memuatSetoran &&
                  !_memuatPencairan &&
                  _errorSetoran == null &&
                  _errorPencairan == null) ...[
                const SizedBox(height: 14),
                _tombolPdf(),
              ],
              const SizedBox(height: 26),
              const Text(
                'Riwayat Pencairan Dana',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _pemilihPeriode(
                bulan: _bulanCair,
                tahun: _tahunCair,
                memuat: _memuatPencairan,
                onBulan: (v) => setState(() => _bulanCair = v),
                onTahun: (v) => setState(() => _tahunCair = v),
              ),
              const SizedBox(height: 12),
              if (_memuatPencairan)
                const Center(child: CircularProgressIndicator(color: darkGreen))
              else if (_errorPencairan != null)
                _pesanRiwayat(_errorPencairan!, _muatPencairan)
              else ...[
                if (_pencairan.isEmpty)
                  _kosong('Belum ada pencairan dana pada periode ini.')
                else
                  for (final p in _pencairan.take(_batasPreview)) ...[
                    _itemPencairan(p),
                    const SizedBox(height: 10),
                  ],
                if (_pencairan.length > _batasPreview)
                  _tombolLihatSemua(
                    _pencairan.length,
                    () => _lihatSemua(
                      'Riwayat Pencairan Dana',
                      _labelCair,
                      _pencairan,
                      _itemPencairan,
                    ),
                  ),
              ],
              if (_jadwalTimbang != null &&
                  DateTime.now().toUtc().isBefore(_jadwalTimbang!.akhir)) ...[
                const SizedBox(height: 18),
                _jadwalCard(_jadwalTimbang!),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomNav(context),
    );
  }

  Widget _identitas() {
    final inisial = _nama
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: mint, shape: BoxShape.circle),
          child: Text(
            inisial.isEmpty ? '?' : inisial,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _nama,
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _alamat,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: lime,
            borderRadius: BorderRadius.circular(10),
            boxShadow: _shadow(0.10),
          ),
          child: const Text(
            'Warga Aktif',
            style: TextStyle(
              color: darkGreen,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Profil Warga',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfilWargaScreen(),
              ),
            );
          },
          icon: const Icon(
            Icons.account_circle_outlined,
            size: 32,
            color: darkGreen,
          ),
        ),
      ],
    );
  }

  // ====== KARTU TOTAL UANG ======
  Widget _saldoCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F6E56), Color(0xFF1ED3A3)],
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: _shadow(0.18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'TOTAL UANG TERKUMPUL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: mint,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _shadow(0.12),
              ),
              child: const Text(
                'SALDO',
                style: TextStyle(
                  color: Color(0xFF0D5A47),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Rp ${_angka(_saldo)}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Bisa diajukan: Rp ${_angka(_saldoTersedia)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: orange,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _shadow(0.16),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.recycling, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'BULAN INI',
                    style: TextStyle(
                      color: Color(0xFF7A4A00),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${_beratBulanIni.toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                '${_totalBerat.toStringAsFixed(1)} kg total',
                style: const TextStyle(
                  color: Color(0xFF7A4A00),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ====== FILTER BULAN DAN TAHUN ======
  Widget _pemilihPeriode({
    required int bulan,
    required int tahun,
    required bool memuat,
    required ValueChanged<int> onBulan,
    required ValueChanged<int> onTahun,
  }) {
    final tahunSekarang = DateTime.now().year;
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _kotakFilter(
            DropdownButton<int>(
              value: bulan,
              isExpanded: true,
              items: List.generate(
                _namaBulan.length,
                (i) => DropdownMenuItem<int>(
                  value: i,
                  child: Text(
                    _namaBulan[i],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              onChanged: memuat
                  ? null
                  : (v) {
                      if (v != null && v != bulan) onBulan(v);
                    },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: _kotakFilter(
            DropdownButton<int>(
              value: tahun,
              isExpanded: true,
              items: [
                for (int y = tahunSekarang; y >= 2000; y--)
                  DropdownMenuItem<int>(
                    value: y,
                    child: Text('$y', style: const TextStyle(fontSize: 13)),
                  ),
              ],
              onChanged: memuat
                  ? null
                  : (v) {
                      if (v != null && v != tahun) onTahun(v);
                    },
            ),
          ),
        ),
      ],
    );
  }

  Widget _kotakFilter(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(20),
      boxShadow: _shadow(0.08),
    ),
    child: DropdownButtonHideUnderline(child: child),
  );

  Widget _pesanRiwayat(String pesan, VoidCallback cobaLagi) => Center(
    child: Column(
      children: [
        Text(pesan, textAlign: TextAlign.center),
        TextButton(onPressed: cobaLagi, child: const Text('Coba Lagi')),
      ],
    ),
  );

  Widget _tombolLihatSemua(int jumlah, VoidCallback onPressed) => Center(
    child: TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.list_alt, size: 17),
      label: Text('Lihat Semua ($jumlah)'),
      style: TextButton.styleFrom(foregroundColor: darkGreen),
    ),
  );

  Future<void> _lihatSemua<T>(
    String judul,
    String periode,
    List<T> items,
    Widget Function(T) pembuatItem,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(judul),
        content: SizedBox(
          width: 460,
          height: MediaQuery.sizeOf(dialogContext).height * 0.48,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(periode, style: const TextStyle(fontSize: 12, color: grey)),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  itemBuilder: (_, index) => pembuatItem(items[index]),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                ),
              ),
            ],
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

  Widget _totalBar() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: mint.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      'Total: Rp ${_angka(_totalSetoran)}  |  Berat: ${_formatBeratKg(_totalBeratSetoran)}',
      style: const TextStyle(
        color: Color(0xFF0D5A47),
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  // ====== ITEM SETORAN ======
  Widget _itemSetoran(_Setoran s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(14),
      boxShadow: _shadow(0.10),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: mint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(s.ikon, color: Colors.black87, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.judul,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Berat: ${_formatBeratKg(s.beratKg)}',
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                s.kode.isEmpty ? s.tanggal : '${s.tanggal} • ${s.kode}',
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(12),
            boxShadow: _shadow(0.12),
          ),
          child: Text(
            'Rp ${_angka(s.nilai)}',
            style: const TextStyle(
              color: Color(0xFF0D5A47),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tombolPdf() =>
      TombolEkspor(color: btnGreen, onPdf: _cetakPdf, onExcel: _simpanExcel);

  Future<void> _cetakPdf() async {
    await LaporanExportService.cetakPdf(
      judul: 'Rekap Dompet Warga',
      periode: 'Setoran: $_labelSetor | Pencairan: $_labelCair',
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_Dompet_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Future<void> _simpanExcel() async {
    await LaporanExportService.simpanExcel(
      judul: 'Rekap Dompet Warga',
      periode: 'Setoran: $_labelSetor | Pencairan: $_labelCair',
      ringkasan: _ringkasanLaporan(),
      tabel: _tabelLaporan(),
      namaFile: 'TRIM_Dompet_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  List<String> _ringkasanLaporan() {
    return [
      'Nama: $_nama',
      'Saldo: Rp ${_angka(_saldo)}',
      'Saldo tersedia: Rp ${_angka(_saldoTersedia)}',
      'Periode setoran: $_labelSetor',
      'Total berat setoran periode: ${_formatBeratKg(_totalBeratSetoran)}',
      'Periode pencairan: $_labelCair',
    ];
  }

  List<LaporanTabel> _tabelLaporan() {
    return [
      LaporanTabel(
        judul: 'Riwayat Setoran',
        kolom: const [
          'Keterangan',
          'Tanggal',
          'Kode Transaksi',
          'Berat (kg)',
          'Nilai',
        ],
        baris: _setoran
            .map(
              (item) => [
                item.judul,
                item.tanggal,
                item.kode.isEmpty ? '-' : item.kode,
                _formatBeratKg(item.beratKg, satuan: false),
                'Rp ${_angka(item.nilai)}',
              ],
            )
            .toList(),
      ),
      LaporanTabel(
        judul: 'Riwayat Pencairan',
        kolom: const ['Nominal', 'Tanggal', 'Status'],
        baris: _pencairan
            .map((item) => [item.nominal, item.tanggal, item.status])
            .toList(),
      ),
    ];
  }

  // ====== ITEM PENCAIRAN ======
  Widget _itemPencairan(_Pencairan p) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(14),
      boxShadow: _shadow(0.10),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: mint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.check_circle_outline,
            color: darkGreen,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.nominal,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                p.tanggal,
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF6FBFA5),
            borderRadius: BorderRadius.circular(12),
            boxShadow: _shadow(0.12),
          ),
          child: Text(
            p.status,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  Widget _kosong(String teks) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 22),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(14),
      boxShadow: _shadow(0.08),
    ),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: darkGreen, size: 28),
        const SizedBox(height: 6),
        Text(teks, style: const TextStyle(fontSize: 11.5, color: grey)),
      ],
    ),
  );

  // ====== JADWAL TIMBANG ======
  Widget _jadwalCard(_JadwalTimbang jadwal) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: btnGreen,
      borderRadius: BorderRadius.circular(14),
      boxShadow: _shadow(0.18),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.history, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      jadwal.judul,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      DateTime.now().toUtc().isBefore(jadwal.awal)
                          ? 'Segera'
                          : 'Berlangsung',
                      style: const TextStyle(
                        color: Color(0xFF0D5A47),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                jadwal.labelWaktu,
                style: const TextStyle(color: Colors.white70, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ====== BOTTOM NAV ======
  Widget _bottomNav(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 1,
      selectedItemColor: darkGreen,
      unselectedItemColor: Colors.black45,
      type: BottomNavigationBarType.fixed,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const BerandaWargaScreen()),
          );
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ProfilWargaScreen()),
          );
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          label: 'Beranda',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet_outlined),
          label: 'Dompet',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Warga',
        ),
      ],
    );
  }
}

// Jadwal ditampilkan dalam WIB, terlepas dari zona waktu perangkat warga.
class _JadwalTimbang {
  final String judul;
  final DateTime tanggal;
  final String mulai;
  final String selesai;
  final DateTime awal;
  final DateTime akhir;

  const _JadwalTimbang({
    required this.judul,
    required this.tanggal,
    required this.mulai,
    required this.selesai,
    required this.awal,
    required this.akhir,
  });

  static _JadwalTimbang? fromJson(Map<String, dynamic> json) {
    if (json['jenis'] != 'timbangan' || json['status'] != 'aktif') {
      return null;
    }
    final tanggal = DateTime.tryParse(json['tanggal']?.toString() ?? '');
    if (tanggal == null) return null;
    final mulai = _bacaJam(json['mulai'] ?? json['jam_mulai']);
    final selesai = _bacaJam(json['selesai'] ?? json['jam_selesai']);
    if (mulai == null || selesai == null) return null;

    DateTime waktuWib(String jam) {
      final bagian = jam.split(':');
      return DateTime.utc(
        tanggal.year,
        tanggal.month,
        tanggal.day,
        int.parse(bagian[0]) - 7,
        int.parse(bagian[1]),
      );
    }

    final awal = waktuWib(mulai);
    final akhir = waktuWib(selesai);
    if (!akhir.isAfter(awal)) return null;
    final judul = json['judul']?.toString().trim() ?? '';
    return _JadwalTimbang(
      judul: judul.isEmpty ? 'Jadwal Penimbangan Sampah' : judul,
      tanggal: tanggal,
      mulai: mulai,
      selesai: selesai,
      awal: awal,
      akhir: akhir,
    );
  }

  static String? _bacaJam(dynamic value) {
    final cocok = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?(?:\s+WIB)?$')
        .firstMatch(value?.toString().trim() ?? '');
    if (cocok == null) return null;
    final jam = int.parse(cocok.group(1)!);
    final menit = int.parse(cocok.group(2)!);
    if (jam > 23 || menit > 59) return null;
    return '${jam.toString().padLeft(2, '0')}:${menit.toString().padLeft(2, '0')}';
  }

  String get labelWaktu {
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return '${hari[tanggal.weekday - 1]}, ${_formatTanggal(tanggal)} '
        '($mulai - $selesai WIB)';
  }
}

class _Setoran {
  final String judul;
  final String tanggal;
  final String kode;
  final double? beratKg;
  final int nilai;
  final IconData ikon;
  final String bulan;

  const _Setoran(
    this.judul,
    this.tanggal,
    this.nilai,
    this.ikon, {
    this.kode = '',
    this.beratKg,
    this.bulan = '',
  });

  factory _Setoran.fromTransaksi(Map<String, dynamic> transaksi) {
    final items = transaksi['items'];
    final detail = items is List ? items.whereType<Map>().toList() : <Map>[];
    final namaJenis = detail
        .map(
          (item) =>
              (item['kategori'] ?? item['nama_sampah'] ?? 'sampah').toString(),
        )
        .toSet()
        .toList();
    final nama = namaJenis.isEmpty ? 'sampah' : namaJenis.join(', ');

    // Gunakan total berat transaksi yang tercatat di backend.
    var berat =
        _bacaBerat(transaksi['total_berat_kg']) ??
        _bacaBerat(transaksi['total_berat']);
    if (berat == null && detail.isNotEmpty) {
      final beratDetail = detail
          .map((item) => _bacaBerat(item['berat_kg'] ?? item['berat']))
          .toList();
      if (beratDetail.every((nilai) => nilai != null)) {
        berat = beratDetail.fold<double>(0.0, (total, nilai) => total + nilai!);
      }
    }

    final tanggal = DateTime.tryParse(
      (transaksi['tanggal'] ?? transaksi['tanggal_transaksi'] ?? '').toString(),
    );
    return _Setoran(
      'Setoran $nama',
      _formatTanggal(tanggal),
      (transaksi['total_nilai'] as num?)?.toInt() ?? 0,
      Icons.recycling,
      kode: transaksi['kode_transaksi']?.toString() ?? '',
      beratKg: berat,
      bulan: _bulanLabel(tanggal),
    );
  }
}

double? _bacaBerat(dynamic nilai) {
  final berat = nilai is num ? nilai.toDouble() : double.tryParse('$nilai');
  return berat != null && berat.isFinite && berat >= 0 ? berat : null;
}

String _formatBeratKg(double? berat, {bool satuan = true}) {
  if (berat == null) return '-';
  final teks = berat
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .replaceAll('.', ',');
  return satuan ? '$teks kg' : teks;
}

class _Pencairan {
  final String nominal;
  final String tanggal;
  final String status;
  final String bulan;
  final DateTime? waktu;

  const _Pencairan(
    this.nominal,
    this.tanggal, {
    this.status = 'Berhasil',
    this.bulan = '',
    this.waktu,
  });

  factory _Pencairan.fromPencairan(Map<String, dynamic> json) {
    return _Pencairan.fromJson({
      'tanggal':
          json['tanggal_pencairan'] ??
          json['diproses_pada'] ??
          json['tanggal_pengajuan'] ??
          json['diajukan_pada'],
      'nominal': json['nominal'] ?? json['jumlah'],
      'status': json['status'],
    });
  }

  factory _Pencairan.fromJson(Map<String, dynamic> json) {
    final tanggal = DateTime.tryParse(json['tanggal']?.toString() ?? '')
        ?.toLocal();
    final status = json['status']?.toString() ?? '';
    final statusLabel = status.isEmpty
        ? 'Diajukan'
        : status[0].toUpperCase() + status.substring(1);
    return _Pencairan(
      _formatNominal((json['nominal'] as num?)?.toInt() ?? 0),
      _formatTanggal(tanggal),
      status: statusLabel,
      bulan: _bulanLabel(tanggal),
      waktu: tanggal,
    );
  }
}

const List<String> _namaBulanPanjang = [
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

String _formatNominal(int nilai) {
  final s = nilai.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _formatTanggal(DateTime? tanggal) {
  if (tanggal == null) return '-';
  return '${tanggal.day} ${_namaBulanPanjang[tanggal.month - 1]} ${tanggal.year}';
}

String _bulanLabel(DateTime? tanggal) {
  if (tanggal == null) return '';
  return '${_namaBulanPanjang[tanggal.month - 1]} ${tanggal.year}';
}
