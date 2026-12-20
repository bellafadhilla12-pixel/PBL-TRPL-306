import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:trim_pbl306/app/widgets/role_bottom_nav.dart';
import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/stores/announcement_store.dart';
import 'package:trim_pbl306/core/utils/formatters.dart';
import 'package:trim_pbl306/features/pengurus/presentation/input_timbang_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/profil_pengurus_screen.dart';

class KelolaAntrianPengumumanScreen extends StatefulWidget {
  const KelolaAntrianPengumumanScreen({super.key});

  @override
  State<KelolaAntrianPengumumanScreen> createState() =>
      _KelolaAntrianPengumumanScreenState();
}

class _KelolaAntrianPengumumanScreenState
    extends State<KelolaAntrianPengumumanScreen> {
  static const bg = Color(0xFFF3F1E9);
  static const green = Color(0xFF0F765F);
  static const mint = Color(0xFF5BCBAA);
  static const lime = Color(0xFFB9EF55);
  static const card = Color(0xFFFFFCFC);
  static const panel = Color(0xFFE2E0DA);
  static const grey = Color(0xFF777777);

  bool timbangan = true;
  DateTime tanggal = DateTime.now();
  String mulai = '09:00 WIB';
  String selesai = '12:00 WIB';
  int? _jadwalTimbangDipilih;
  int? _jadwalDanaDipilih;
  int _generasiAntrean = 0;
  String? _errorTimbang;
  String? _errorDana;
  int kuotaPencairan = 0;
  final _kuotaController = TextEditingController(text: '0');
  bool _memuatJadwal = false;
  bool _mutasiJadwal = false;
  String? _errorJadwal;
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    // Refresh status automatically while this screen is open.
    _statusTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        _muatJadwal();
      }
    });
    _muatJadwal();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _kuotaController.dispose();
    super.dispose();
  }

  // Pilihan waktu tersedia setiap 30 menit, dari pukul 06.00 sampai 18.00.
  // Total ada 25 pilihan waktu, termasuk 06.00 dan 18.00.
  final List<String> waktuOptions = List.generate(
    25,
    (index) => _formatTime(6 * 60 + index * 30),
  );

  // Waktu mulai harus menyisakan setidaknya satu slot 30 menit.
  List<String> get waktuMulaiOptions =>
      waktuOptions.where((waktu) => _parseTime(waktu) < 18 * 60).toList();

  // Waktu selesai harus selalu lebih akhir daripada waktu mulai.
  List<String> get waktuSelesaiOptions => waktuOptions
      .where((waktu) => _parseTime(waktu) > _parseTime(mulai))
      .toList();

  DateTime get waktuSelesaiSesi {
    final time = _parseTime(selesai);
    return DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      time ~/ 60,
      time % 60,
    );
  }

  List<AnnouncementData> _jadwalAktif(bool untukTimbang) {
    final data = AnnouncementStore.jadwalPengurus.value
        .where(
          (j) =>
              j.isTimbangan == untukTimbang &&
              j.statusJadwal == 'aktif' &&
              j.id != null,
        )
        .toList();
    data.sort((a, b) => b.id!.compareTo(a.id!));
    return data;
  }

  AnnouncementData? _jadwalPilihan(bool untukTimbang) {
    final data = _jadwalAktif(untukTimbang);
    final id = untukTimbang ? _jadwalTimbangDipilih : _jadwalDanaDipilih;
    for (final j in data) {
      if (j.id == id) return j;
    }
    return data.isEmpty ? null : data.first;
  }

  String get statusSesiOtomatis {
    final jadwal = _jadwalPilihan(timbangan);
    if (jadwal == null) return 'Belum Dijadwalkan';
    if (jadwal.kuota > 0 && jadwal.terdaftar >= jadwal.kuota) {
      return 'Kuota Penuh';
    }
    final status = jadwal.status;
    return status == 'Dibuka' || status == 'Pendaftaran Dibuka'
        ? 'Sesi Dibuka'
        : status;
  }

  int get jumlahSlot {
    final start = _parseTime(mulai);
    final end = _parseTime(selesai);
    if (end <= start) return 0;
    return (end - start) ~/ 30;
  }

  int get kapasitasWarga => jumlahSlot * 5;

  static int _parseTime(String value) {
    final clean = value.replaceAll(' WIB', '');
    final parts = clean.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static String _formatClock(int totalMinutes) {
    final hour = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minute = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String _formatTime(int totalMinutes) =>
      '${_formatClock(totalMinutes)} WIB';

  String _formatTanggal(DateTime date) => Formatters.tanggalPanjang(date);

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      ),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Pilih tanggal pelaksanaan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (picked != null) {
      setState(() {
        tanggal = picked;
      });
    }
  }

  void _ubahMulai(String value) {
    final selectedStart = _parseTime(value);
    if (selectedStart >= 18 * 60) {
      _message('Waktu mulai harus sebelum pukul 18:00 WIB.');
      return;
    }

    setState(() {
      mulai = value;

      if (_parseTime(selesai) <= selectedStart) {
        selesai = _formatTime(selectedStart + 30);
      }
    });
  }

  void _ubahSelesai(String value) {
    if (_parseTime(value) <= _parseTime(mulai)) {
      _message('Waktu selesai harus setelah waktu mulai.');
      return;
    }

    setState(() {
      selesai = value;
    });
  }

  List<Map<String, String>> antreanTimbang = [];
  List<Map<String, String>> antreanDana = [];

  List<Map<String, String>> get _antreanTerpilih {
    final id = _jadwalPilihan(timbangan)?.id?.toString();
    if (id == null) return [];
    return (timbangan ? antreanTimbang : antreanDana)
        .where((a) => a['id_jadwal'] == id)
        .toList();
  }

  Future<void> _muatAntrean() async {
    final generasi = ++_generasiAntrean;
    final idTimbang = _jadwalPilihan(true)?.id;
    final idDana = _jadwalPilihan(false)?.id;
    try {
      final hasil = await Future.wait<ApiResponse?>([
        if (idTimbang == null)
          Future<ApiResponse?>.value(null)
        else
          ApiClient.get(
            '/antrean?id_jadwal=$idTimbang&status=menunggu&aktif=1',
          ),
        if (idDana == null)
          Future<ApiResponse?>.value(null)
        else
          ApiClient.get('/pencairan?status=diajukan'),
      ]);
      if (!mounted || generasi != _generasiAntrean) return;
      if (_jadwalPilihan(true)?.id != idTimbang ||
          _jadwalPilihan(false)?.id != idDana) {
        return;
      }

      final timbang = hasil[0];
      final dana = hasil[1];
      final daftarTimbang = <Map<String, String>>[];
      final daftarDana = <Map<String, String>>[];
      if (timbang != null && timbang.isSuccess) {
        for (final a in timbang.dataList) {
          if (a['status']?.toString() != 'menunggu' ||
              a['id_jadwal']?.toString() != idTimbang.toString()) {
            continue;
          }
          final warga = a['warga'];
          final w = warga is Map
              ? Map<String, dynamic>.from(warga)
              : <String, dynamic>{};
          daftarTimbang.add({
            'id': (a['id_antrian'] ?? a['id'] ?? '').toString(),
            'id_jadwal': idTimbang.toString(),
            'user_id': (w['id_warga'] ?? w['id'] ?? '').toString(),
            'nama': (w['nama'] ?? '-').toString(),
            'telp': (w['whatsapp'] ?? '-').toString(),
            'alamat': (w['alamat'] ?? '-').toString(),
            'kode': (a['kode'] ?? '-').toString(),
            'status': 'menunggu',
          });
        }
      }
      if (dana != null && dana.isSuccess) {
        for (final p in dana.dataList) {
          final jadwal = p['jadwal'];
          final id =
              p['id_jadwal_pencairan'] ??
              (jadwal is Map ? jadwal['id_jadwal_pencairan'] : null);
          if (id?.toString() != idDana.toString() ||
              p['status']?.toString() != 'diajukan') {
            continue;
          }
          final warga = p['warga'];
          final w = warga is Map
              ? Map<String, dynamic>.from(warga)
              : <String, dynamic>{};
          daftarDana.add({
            'pencairan_id': (p['id_pencairan'] ?? p['id'] ?? '').toString(),
            'id_jadwal': idDana.toString(),
            'nama': (w['nama'] ?? '-').toString(),
            'telp': (w['whatsapp'] ?? '-').toString(),
            'alamat': (w['alamat'] ?? '-').toString(),
            'nominal':
                'Rp ${_formatAngka((p['nominal'] as num?)?.toInt() ?? 0)}',
            'boleh_bayar': (p['boleh_bayar'] == true).toString(),
            'status': 'Diajukan',
          });
        }
      }
      setState(() {
        antreanTimbang = daftarTimbang;
        antreanDana = daftarDana;
        _errorTimbang = timbang != null && !timbang.isSuccess
            ? timbang.firstError
            : null;
        _errorDana = dana != null && !dana.isSuccess ? dana.firstError : null;
      });
    } catch (_) {
      if (!mounted || generasi != _generasiAntrean) return;
      setState(() {
        antreanTimbang = [];
        antreanDana = [];
        _errorTimbang = 'Gagal memuat antrean.';
        _errorDana = 'Gagal memuat pencairan.';
      });
    }
  }

  String _formatAngka(int value) {
    final text = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buf.write('.');
      buf.write(text[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final count = _antreanTerpilih.length;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            _headerRekap(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _banner(count),
                    const SizedBox(height: 16),
                    _tabs(),
                    const SizedBox(height: 14),
                    _formSesi(),
                    _daftarJadwal(),
                    if (_jadwalPilihan(timbangan) != null) ...[
                      const SizedBox(height: 24),
                      Text(
                        timbangan
                            ? 'Daftar Antrian Penimbangan Sampah'
                            : 'Daftar Antrian Pencairan Dana',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 13),
                      _filterSlot(),
                      const SizedBox(height: 12),
                      _listAntrean(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  // ====== HEADER (sama dengan Rekap) ======
  Widget _headerRekap() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF59CBA9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '● PANEL BENDAHARA RW 08 PLAMO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF0D735B),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfilPengurusScreen(),
                  ),
                );
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: const Icon(
                Icons.account_circle_outlined,
                color: Color(0xFF0D735B),
                size: 32,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Kelola Antrian & Pengumuman',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Atur sesi penimbangan sampah dan pencairan dana '
          'serta pantau Antrian Warga.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
      ],
    ),
  );

  Widget _banner(int count) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF106D58), Color(0xFF12B995)],
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.16),
          blurRadius: 9,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusSesiOtomatis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bank Sampah RW 08',
                style: TextStyle(fontSize: 11, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                '$count Warga Menunggu ${timbangan ? 'Timbangan Sampah' : 'Pencairan Dana'}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.balance_rounded,
            color: Color(0xFFB6F2DF),
            size: 29,
          ),
        ),
      ],
    ),
  );

  Widget _tabs() => Row(
    children: [
      Expanded(
        child: _tabButton('Timbangan Sampah', timbangan, () {
          if (timbangan) return;
          setState(() {
            timbangan = true;
          });
        }),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _tabButton('Pencairan Dana', !timbangan, () {
          if (!timbangan) return;
          setState(() {
            timbangan = false;
          });
        }),
      ),
    ],
  );

  Widget _tabButton(String label, bool selected, VoidCallback onTap) =>
      Material(
        color: selected ? mint : card,
        borderRadius: BorderRadius.circular(12),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 43,
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _formSesi() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: panel,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.11),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                timbangan
                    ? 'Buka Sesi Penimbangan Sampah'
                    : 'Buka Sesi Pencairan Dana',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _field(
          'Tanggal Pelaksanaan',
          InkWell(
            onTap: _pilihTanggal,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(11),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    timbangan
                        ? Icons.calendar_month_outlined
                        : Icons.event_outlined,
                    color: green,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _formatTanggal(tanggal),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: green,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (timbangan) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _field(
                  'Waktu Mulai',
                  _dropdown(mulai, waktuMulaiOptions, (v) {
                    if (v != null) _ubahMulai(v);
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                  'Waktu Selesai',
                  _dropdown(selesai, waktuSelesaiOptions, (v) {
                    if (v != null) _ubahSelesai(v);
                  }),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        timbangan ? _kuotaTimbang() : _kuotaDana(),
        const SizedBox(height: 10),
        Text(
          'Status otomatis: $statusSesiOtomatis',
          style: const TextStyle(
            fontSize: 10,
            color: grey,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 18),
        ValueListenableBuilder<List<AnnouncementData>>(
          valueListenable: AnnouncementStore.jadwalPengurus,
          builder: (context, data, _) {
            final adaJadwal = data.any((j) => j.isTimbangan == timbangan);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (adaJadwal) ...[
                  const Text(
                    'Hapus jadwal terbaru terlebih dahulu.',
                    style: TextStyle(
                      fontSize: 11,
                      color: grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 126,
                    height: 42,
                    child: ElevatedButton(
                      onPressed:
                          adaJadwal ||
                              _mutasiJadwal ||
                              _memuatJadwal ||
                              _errorJadwal != null
                          ? null
                          : _kirimSesi,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade400,
                        disabledForegroundColor: Colors.white,
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Kirim',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );

  Future<void> _muatJadwal() async {
    if (!mounted || _memuatJadwal || _mutasiJadwal) return;
    setState(() => _memuatJadwal = true);
    String? error;
    try {
      error = await AnnouncementStore.loadPengurus();
    } catch (_) {
      error = 'Daftar jadwal gagal dimuat.';
    } finally {
      if (mounted) {
        setState(() {
          _memuatJadwal = false;
          _errorJadwal = error;
          if (error != null) {
            ++_generasiAntrean;
            antreanTimbang = [];
            antreanDana = [];
          }
        });
        if (error == null) await _muatAntrean();
      }
    }
  }

  Widget _daftarJadwal() => ValueListenableBuilder<List<AnnouncementData>>(
    valueListenable: AnnouncementStore.jadwalPengurus,
    builder: (context, data, _) {
      final jadwal = data.where((j) => j.isTimbangan == timbangan).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorJadwal != null)
            TextButton(
              onPressed: _memuatJadwal || _mutasiJadwal ? null : _muatJadwal,
              child: const Text('Gagal memuat jadwal. Coba lagi.'),
            ),
          if (_memuatJadwal && jadwal.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(color: green),
            ),
          for (final j in jadwal) ...[
            const SizedBox(height: 12),
            _cardJadwal(j),
          ],
        ],
      );
    },
  );

  String _jamCard(String jam) {
    final value = jam.replaceAll(' WIB', '').trim();
    if (value.isEmpty) return 'Tidak tersedia';
    return '$value WIB';
  }

  Widget _infoJadwal(
    String label,
    String value, {
    Color color = Colors.black87,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 10, color: grey)),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    ],
  );

  Widget _cardJadwal(AnnouncementData jadwal) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _infoJadwal(
                'Tanggal Pelaksanaan',
                _formatTanggal(jadwal.tanggal),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _infoJadwal(
                'Kuota',
                '${jadwal.kuota} Warga',
                color: green,
              ),
            ),
            IconButton(
              tooltip: 'Tutup sesi',
              onPressed: _mutasiJadwal || _memuatJadwal || jadwal.id == null
                  ? null
                  : () => _tutupSesi(jadwal),
              icon: const Icon(Icons.lock_clock, color: green),
            ),
            IconButton(
              tooltip: 'Hapus jadwal',
              onPressed: _mutasiJadwal || _memuatJadwal || jadwal.id == null
                  ? null
                  : () => _hapusJadwal(jadwal),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ],
        ),
        if (jadwal.isTimbangan) ...[
          const Divider(height: 20),
          Row(
            children: [
              Expanded(child: _infoJadwal('Waktu Mulai', _jamCard(jadwal.mulai))),
              Expanded(
                child: _infoJadwal('Waktu Selesai', _jamCard(jadwal.selesai)),
              ),
            ],
          ),
        ],
      ],
    ),
  );

  /// Tutup sesi tanpa menghapus riwayat: PATCH status=selesai.
  ///
  /// Backend menolak (422) bila masih ada antrean/pencairan yang belum
  /// selesai; pesan dari server ditampilkan apa adanya.
  Future<void> _tutupSesi(AnnouncementData jadwal) async {
    if (_mutasiJadwal || _memuatJadwal) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tutup Sesi?'),
        content: Text(
          'Sesi ${jadwal.isTimbangan ? 'penimbangan' : 'pencairan'} tanggal '
          '${_formatTanggal(jadwal.tanggal)} akan ditutup (selesai). '
          'Riwayat antrean tetap tersimpan.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    if (!mounted || yakin != true) return;

    setState(() => _mutasiJadwal = true);
    try {
      final res = await ApiClient.patch(
        '/jadwal/${jadwal.jenis}/${jadwal.id}',
        {'status': 'selesai'},
      );
      if (!mounted) return;
      if (!res.isSuccess) {
        _message(res.firstError);
        return;
      }
      _message('Sesi berhasil ditutup.');
    } finally {
      if (mounted) {
        setState(() => _mutasiJadwal = false);
        await _muatJadwal();
        if (mounted) await _muatAntrean();
      }
    }
  }

  Future<void> _hapusJadwal(AnnouncementData jadwal) async {
    if (_mutasiJadwal || _memuatJadwal) return;
    setState(() => _mutasiJadwal = true);
    try {
      final konfirmasi = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Hapus Jadwal?'),
          content: Text(
            'Jadwal ${jadwal.isTimbangan ? 'penimbangan sampah' : 'pencairan dana'} '
            'tanggal ${_formatTanggal(jadwal.tanggal)} akan dibatalkan. '
            'Pendaftaran yang masih menunggu juga akan dibatalkan. '
            'Warga perlu mendaftar ulang pada jadwal baru. Informasikan perubahan melalui WhatsApp.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (!mounted || konfirmasi != true) return;
      // Backend memeriksa kuota dan transaksi terkini, bukan data card yang mungkin sudah lama.
      final error = await AnnouncementStore.hapus(jadwal);
      if (!mounted) return;
      if (error != null) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Jadwal Tidak Dapat Dihapus'),
            content: Text(error),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }
      await _muatAntrean();
      _message('Jadwal berhasil dibatalkan.');
    } catch (_) {
      _message(
        'Gagal memastikan hasil pembatalan. Periksa kembali daftar jadwal.',
      );
    } finally {
      if (mounted) setState(() => _mutasiJadwal = false);
    }
  }

  Widget _field(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );

  Widget _dropdown(
    String value,
    List<String> options,
    ValueChanged<String?> onChanged, {
    bool compact = false,
  }) => Container(
    height: 40,
    padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(11),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: green,
          size: 20,
        ),
        items: options
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(
                  item,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9 : 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    ),
  );

  Widget _kuotaTimbang() => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            _roundIcon(Icons.access_time_filled),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                'Batas Kuota Kehadiran',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
            const Icon(Icons.auto_awesome, color: green, size: 20),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Kapasitas Warga:',
                style: TextStyle(fontSize: 10, color: grey),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '$kapasitasWarga Warga ($jumlahSlot slot × 5)',
                style: const TextStyle(
                  fontSize: 9,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _kuotaDana() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: Row(
      children: [
        _roundIcon(Icons.access_time_filled),
        const SizedBox(width: 9),
        const Expanded(
          child: Text(
            'Batas Kuota Kehadiran',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        _counter(Icons.remove, () {
          if (kuotaPencairan > 0) _ubahKuotaDana(kuotaPencairan - 1);
        }),
        Container(
          width: 58,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _kuotaController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            ),
            onChanged: (value) => setState(() {
              kuotaPencairan = int.tryParse(value) ?? 0;
            }),
          ),
        ),
        _counter(Icons.add, () => _ubahKuotaDana(kuotaPencairan + 1)),
      ],
    ),
  );

  void _ubahKuotaDana(int value) {
    if (value < 0) return;
    setState(() {
      kuotaPencairan = value;

      _kuotaController.text = value.toString();
      _kuotaController.selection = TextSelection.collapsed(
        offset: _kuotaController.text.length,
      );
    });
  }

  Widget _roundIcon(IconData icon) => Container(
    width: 28,
    height: 28,
    decoration: const BoxDecoration(color: mint, shape: BoxShape.circle),
    child: Icon(icon, color: green, size: 17),
  );

  Widget _counter(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 25,
      height: 25,
      decoration: const BoxDecoration(color: green, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: 15),
    ),
  );

  Widget _filterSlot() {
    final jadwal = _jadwalAktif(timbangan);
    final selectedId = _jadwalPilihan(timbangan)?.id;

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time_outlined, color: green, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: selectedId,
                isExpanded: true,
                hint: const Text(
                  'Pilih Jadwal',
                  style: TextStyle(fontSize: 10),
                ),
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: green,
                ),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
                items: jadwal
                    .map(
                      (j) => DropdownMenuItem<int>(
                        value: j.id,
                        child: SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${_formatTanggal(j.tanggal)}${j.mulai.isNotEmpty && j.selesai.isNotEmpty ? ' • ${_jamCard(j.mulai)} – ${_jamCard(j.selesai)}' : ''}',
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    if (timbangan) {
                      _jadwalTimbangDipilih = v;
                      antreanTimbang = [];
                    } else {
                      _jadwalDanaDipilih = v;
                      antreanDana = [];
                    }
                  });
                  _muatAntrean();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listAntrean() {
    final data = _antreanTerpilih;
    final error = _errorJadwal ?? (timbangan ? _errorTimbang : _errorDana);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 7),
            child: Text(
              'Daftar Antrian',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          if (error != null)
            TextButton(
              onPressed: _muatJadwal,
              child: const Text('Gagal memuat antrean. Coba lagi.'),
            )
          else if (data.isEmpty)
            const Center(child: Text('Belum ada warga dalam antrean.')),
          ...List.generate(
            data.length,
            (i) => Column(
              children: [
                _itemAntrean(data[i]),
                if (i != data.length - 1)
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 9),
                    height: 1,
                    color: Colors.black26,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemAntrean(Map<String, String> item) {
    final nama = item['nama'] ?? '';
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: mint, shape: BoxShape.circle),
          child: Text(
            nama.isEmpty ? '?' : nama[0].toUpperCase(),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '☎ ${item['telp'] ?? '-'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 8.5, color: grey),
              ),
              Text(
                item['alamat'] ?? '-',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 8, color: grey),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        if (timbangan) ...[
          _infoChip(item['kode'] ?? '-'),
          const SizedBox(width: 5),
          _action('Input', () => _bukaInputTimbang(item)),
          IconButton(
            tooltip: 'Batalkan antrean',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.close, size: 16, color: Colors.red),
            onPressed: () => _batalkanAntrean(item),
          ),
        ] else ...[
          _moneyChip(item['nominal'] ?? '-'),
          const SizedBox(width: 5),
          PopupMenuButton<String>(
            tooltip: 'Tindakan pencairan',
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_horiz,
              color: Color(0xFF0F6E56),
              size: 20,
            ),
            onSelected: (value) {
              if (value == 'setujui') {
                _selesaikanDana(item);
              } else if (value == 'tolak') {
                _tolakDana(item);
              }
            },
            itemBuilder: (context) => [
              if (item['boleh_bayar'] == 'true')
                const PopupMenuItem(
                  value: 'setujui',
                  child: Row(
                    children: [
                      Icon(Icons.payments_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Bayar & Selesaikan'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'tolak',
                child: Row(
                  children: [
                    Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Tolak', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _infoChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: BoxDecoration(
      color: mint,
      borderRadius: BorderRadius.circular(5),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 2)),
      ],
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800),
    ),
  );

  Widget _moneyChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(10),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
      ],
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800),
    ),
  );

  Widget _action(String label, VoidCallback onTap) => SizedBox(
    width: 58,
    height: 32,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: lime,
        foregroundColor: Colors.black87,
        elevation: 2,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
    ),
  );

  Widget _bottomNav() {
    return RoleBottomNav.pengurus(currentIndex: 2);
  }

  Future<void> _kirimSesi() async {
    if (_mutasiJadwal || _memuatJadwal || _errorJadwal != null) return;
    if (AnnouncementStore.jadwalPengurus.value.any(
      (j) => j.isTimbangan == timbangan,
    )) {
      _message('Hapus jadwal terbaru terlebih dahulu.');
      return;
    }
    if (!timbangan && kuotaPencairan < 1) {
      _message('Kuota pencairan minimal 1 warga.');
      return;
    }
    if (timbangan) {
      final start = _parseTime(mulai);
      final end = _parseTime(selesai);

      if (end <= start) {
        _message('Waktu selesai harus setelah waktu mulai.');
        return;
      }

      if ((end - start) % 30 != 0) {
        _message('Durasi sesi harus kelipatan 30 menit.');
        return;
      }

      if (waktuSelesaiSesi.isBefore(DateTime.now())) {
        _message(
          'Waktu sesi sudah lewat. Pilih tanggal atau waktu yang akan datang.',
        );
        return;
      }
    } else {
      final now = DateTime.now();
      final hariIni = DateTime(now.year, now.month, now.day);
      final hariJadwal = DateTime(tanggal.year, tanggal.month, tanggal.day);
      if (hariJadwal.isBefore(hariIni)) {
        _message('Pilih tanggal pelaksanaan hari ini atau setelahnya.');
        return;
      }
    }

    final pengumuman = AnnouncementData(
      jenis: timbangan ? 'timbangan' : 'pencairan',
      tanggal: tanggal,
      mulai: timbangan ? mulai : '',
      selesai: timbangan ? selesai : '',
      kuota: timbangan ? kapasitasWarga : kuotaPencairan,
      batasPendaftaran: tanggal,
      diterbitkanPada: DateTime.now(),
    );

    setState(() => _mutasiJadwal = true);
    try {
      // Periksa ulang daftar dari server sebelum mengirim jadwal baru.
      final errorMuat = await AnnouncementStore.loadPengurus();
      if (!mounted) return;
      setState(() => _errorJadwal = errorMuat);
      if (errorMuat != null) {
        _message('Gagal memeriksa jadwal. Coba muat ulang terlebih dahulu.');
        return;
      }
      if (AnnouncementStore.jadwalPengurus.value.any(
        (j) => j.jenis == pengumuman.jenis,
      )) {
        _message('Hapus jadwal terbaru terlebih dahulu.');
        return;
      }
      final error = await AnnouncementStore.publish(pengumuman);
      if (!mounted) return;
      if (error != null) {
        _message(error);
        return;
      }
      setState(() {
        _errorJadwal = null;
        if (pengumuman.isTimbangan) {
          _jadwalTimbangDipilih = null;
        } else {
          _jadwalDanaDipilih = null;
        }
      });
      final infoJam = pengumuman.isTimbangan
          ? ', pukul ${pengumuman.mulai}–${pengumuman.selesai}'
          : '';
      _message(
        'Pengumuman ${pengumuman.isTimbangan ? 'penimbangan sampah' : 'pencairan dana'} '
        'berhasil dikirim untuk ${_formatTanggal(pengumuman.tanggal)}$infoJam.',
      );
      await _muatAntrean();
    } catch (_) {
      _message(
        'Gagal memastikan hasil pengiriman. Periksa daftar jadwal sebelum mengirim ulang.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _mutasiJadwal = false;
          _errorJadwal = 'Daftar jadwal perlu diperbarui.';
        });
        await _muatJadwal();
      }
    }
  }

  Future<void> _bukaInputTimbang(Map<String, String> item) async {
    final idAntrian = int.tryParse(item['id'] ?? '');
    final idWarga = int.tryParse(item['user_id'] ?? '');
    if (idAntrian == null ||
        idAntrian <= 0 ||
        idWarga == null ||
        idWarga <= 0) {
      _message('Data antrean tidak lengkap. Muat ulang daftar antrean.');
      return;
    }
    if (item['id_jadwal'] != _jadwalPilihan(true)?.id?.toString()) {
      _message('Jadwal antrean sudah berubah. Muat ulang daftar antrean.');
      return;
    }
    final selesaiInput = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InputTimbangScreen(
          nama: item['nama'] ?? '',
          alamat: item['alamat'] ?? '',
          kode: item['kode'] ?? '-',
          wargaId: idWarga,
          antrianId: idAntrian,
        ),
      ),
    );

    if (!mounted) return;
    if (selesaiInput == true) {
      // Hilangkan tepat antrean yang dikonfirmasi berhasil, bukan semua antrean warga.
      ++_generasiAntrean;
      setState(() => antreanTimbang.removeWhere((a) => a['id'] == item['id']));
    }
    // Bahkan bila layar input tidak mengembalikan true, status server yang menentukan.
    await _muatAntrean();
    await _muatJadwal();
  }

  /// Batalkan satu antrean menunggu (PATCH /antrean/{id}/status batal).
  Future<void> _batalkanAntrean(Map<String, String> item) async {
    final id = int.tryParse(item['id'] ?? '');
    if (id == null || id <= 0) {
      _message('ID antrean tidak tersedia.');
      return;
    }

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Antrean?'),
        content: Text(
          'Antrean ${item['kode'] ?? ''} atas nama ${item['nama']} akan '
          'dibatalkan. Warga dapat mendaftar ulang selama sesi masih aktif.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (!mounted || yakin != true) return;

    final res = await ApiClient.patch('/antrean/$id/status', {
      'status': 'batal',
    });
    if (!mounted) return;
    if (!res.isSuccess) {
      _message(res.firstError);
      return;
    }

    ++_generasiAntrean;
    setState(() => antreanTimbang.removeWhere((a) => a['id'] == item['id']));
    await _muatAntrean();
    _message('Antrean ${item['nama']} dibatalkan.');
  }

  Future<void> _selesaikanDana(Map<String, String> item) async {
    final id = int.tryParse(item['pencairan_id'] ?? '');

    if (id != null) {
      final res = await ApiClient.patch('/pencairan/$id/setujui');
      if (!mounted) return;

      if (!res.isSuccess) {
        _message(res.firstError);
        return;
      }

      ++_generasiAntrean;
      setState(
        () => antreanDana.removeWhere(
          (p) => p['pencairan_id'] == item['pencairan_id'],
        ),
      );
      await _muatAntrean();
      await _muatJadwal();
    } else {
      _message('ID pencairan tidak tersedia.');
      return;
    }

    _message('Pencairan ${item['nama']} dibayar dan selesai.');
  }

  Future<void> _tolakDana(Map<String, String> item) async {
    final id = int.tryParse(item['pencairan_id'] ?? '');
    if (id == null) return;

    String catatanInput = '';
    final catatan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak Pencairan?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pengajuan dari ${item['nama']} akan ditolak dan saldo warga '
              'tidak berubah.',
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
      _message(res.firstError);
      return;
    }

    await _muatAntrean();
    await _muatJadwal();
    if (!mounted) return;
    _message('Pencairan ${item['nama']} ditolak.');
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}
