import 'package:flutter/material.dart';

import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/features/pengurus/presentation/rekap_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/verifikasi_warga_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_antrian_pengumuman_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/profil_pengurus_screen.dart';

// ====== MODEL DATA ======
class SampahItem {
  final int? id;
  final String kode;
  final String kategori;
  final String nama;
  final String harga;
  final String badge;
  final String catatan;
  final bool berbahaya;

  const SampahItem({
    this.id,
    required this.kode,
    required this.kategori,
    required this.nama,
    required this.harga,
    required this.badge,
    required this.catatan,
    this.berbahaya = false,
  });

  SampahItem copyWith({
    int? id,
    String? kode,
    String? kategori,
    String? nama,
    String? harga,
    String? badge,
    String? catatan,
    bool? berbahaya,
  }) {
    return SampahItem(
      id: id ?? this.id,
      kode: kode ?? this.kode,
      kategori: kategori ?? this.kategori,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      badge: badge ?? this.badge,
      catatan: catatan ?? this.catatan,
      berbahaya: berbahaya ?? this.berbahaya,
    );
  }
}

const _hijau = Color(0xFF0F6E56);
const _bg = Color(0xFFF4F1E8);
const _merah = Color(0xFFD32F2F);

Color _warnaKategori(String k) {
  switch (k.toUpperCase()) {
    case 'LOGAM':
      return const Color(0xFFE6A23C);
    case 'KERTAS/KARDUS':
      return const Color(0xFF7CB342);
    case 'LAINNYA':
      return const Color(0xFFF57C00);
    case 'LIMBAH':
      return _merah;
    default:
      return _hijau;
  }
}

// Urutan kelompok besar, sama dengan katalog warga.
const _urutanKategori = [
  'PLASTIK',
  'LOGAM',
  'KERTAS/KARDUS',
  'LIMBAH',
  'LAINNYA',
];

String _labelKategori(String kategori) {
  switch (kategori) {
    case 'PLASTIK':
      return 'Plastik';
    case 'LOGAM':
      return 'Logam';
    case 'KERTAS/KARDUS':
      return 'Kertas & Kardus';
    case 'LIMBAH':
      return 'Limbah';
    default:
      return 'Lainnya';
  }
}

int _indeksKategori(String kategori) {
  final index = _urutanKategori.indexOf(kategori);
  return index == -1 ? _urutanKategori.length : index;
}

/// Cadangan bila backend lama belum mengirim field `kelompok`.
String _kelompokDariNama(String nama) {
  final n = nama.toLowerCase();

  bool ada(List<String> kata) => kata.any(n.contains);

  if (ada(['aki', 'minyak', 'jelantah', 'limbah', 'oli', 'b3'])) {
    return 'LIMBAH';
  }
  if (ada([
    'kaleng',
    'besi',
    'alma',
    'aluminium',
    'logam',
    'tembaga',
    'kuningan',
    'seng',
  ])) {
    return 'LOGAM';
  }
  if (ada(['karton', 'kardus', 'buku', 'hvs', 'kertas', 'koran', 'duplek'])) {
    return 'KERTAS/KARDUS';
  }
  if (ada([
    'plastik',
    'gelas',
    'cup',
    'botol',
    'ember',
    'tutup',
    'kresek',
    'kaset',
    'hdpe',
    'asoy',
  ])) {
    return 'PLASTIK';
  }

  return 'LAINNYA';
}

// ====== DATA KATALOG AWAL ======
final List<SampahItem> katalogAwal = [];

// ====== HALAMAN KATALOG PENGURUS ======
class KatalogPengurusScreen extends StatefulWidget {
  final bool showBottomBar;

  const KatalogPengurusScreen({super.key, this.showBottomBar = true});

  @override
  State<KatalogPengurusScreen> createState() => _KatalogPengurusScreenState();
}

class _KatalogPengurusScreenState extends State<KatalogPengurusScreen> {
  String _filter = 'Semua';
  String _query = '';

  List<SampahItem> _daftar = List<SampahItem>.from(katalogAwal);
  final Map<String, int> _kategoriIds = {};

  @override
  void initState() {
    super.initState();
    _muatKatalog();
  }

  Future<void> _muatKatalog() async {
    try {
      final hasil = await Future.wait([
        ApiClient.katalog(),
        ApiClient.kategori(),
      ]);
      if (!mounted) return;

      final katalogRes = hasil[0];
      final kategoriRes = hasil[1];

      if (kategoriRes.isSuccess) {
        _kategoriIds.clear();
        for (final k in kategoriRes.dataList) {
          final nama = (k['nama']?.toString() ?? '').toUpperCase();
          final id = (k['id'] as num?)?.toInt();
          if (nama.isNotEmpty && id != null) _kategoriIds[nama] = id;
        }
        setState(() {});
      }

      if (katalogRes.isSuccess) {
        final items = katalogRes.dataList.map((m) {
          final nama = m['nama_sampah']?.toString() ?? '-';
          final kelompok =
              (m['kelompok']?.toString() ?? _kelompokDariNama(nama))
                  .toUpperCase();
          return SampahItem(
            id: (m['id'] as num?)?.toInt(),
            kode: 'S${m['id']}',
            kategori: kelompok,
            nama: nama,
            harga: m['harga']?.toString() ?? '-',
            badge: m['kelompok_label']?.toString() ?? _labelKategori(kelompok),
            catatan: m['deskripsi']?.toString() ?? '',
            berbahaya: kelompok == 'LIMBAH',
          );
        }).toList();

        items.sort((a, b) {
          final banding = _indeksKategori(a.kategori)
              .compareTo(_indeksKategori(b.kategori));
          if (banding != 0) return banding;
          return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
        });

        setState(() {
          _daftar = items;
          if (_filter != 'Semua' && !_urutanKategori.contains(_filter)) {
            _filter = 'Semua';
          }
        });
      } else {
        setState(() {});
      }
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal memuat katalog. Periksa koneksi ke server.');
    }
  }

  /// Daftar nama item kategori yang tersimpan di server (untuk edit/hapus).
  List<String> get _semuaKategori => _kategoriIds.keys.toList()..sort();

  bool _cocokKategori(SampahItem s, String f) =>
      f == 'Semua' || s.kategori == f;

  int _jumlah(String f) => f == 'Semua'
      ? _daftar.length
      : _daftar.where((s) => _cocokKategori(s, f)).length;

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase().trim();

    final hasil = _daftar.where((s) {
      final cocokFilter = _cocokKategori(s, _filter);

      final cocokCari =
          s.nama.toLowerCase().contains(q) ||
          s.kode.toLowerCase().contains(q) ||
          s.badge.toLowerCase().contains(q) ||
          s.kategori.toLowerCase().contains(q);

      return cocokFilter && cocokCari;
    }).toList();

    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header hanya muncul jika halaman dibuka secara mandiri.
        if (widget.showBottomBar) ...[_header(), const SizedBox(height: 12)],

        _menuPengelolaan(),
        const SizedBox(height: 12),

        _tipsCard(),
        const SizedBox(height: 12),

        _searchBar(),
        const SizedBox(height: 10),

        _filterChips(),
        const SizedBox(height: 8),

        _estimasiNote(),
        const SizedBox(height: 12),

        if (hasil.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.search_off_rounded, size: 38, color: _hijau),
                SizedBox(height: 8),
                Text('Data katalog tidak ditemukan.'),
              ],
            ),
          )
        else if (_filter == 'Semua')
          ..._urutanKategori.expand<Widget>((kategori) {
            final items = hasil.where((s) => s.kategori == kategori).toList();
            if (items.isEmpty) return const <Widget>[];

            return <Widget>[
              _kategoriHeader(kategori, items.length),
              ...items.map(_kartuSampah),
            ];
          })
        else
          ...hasil.map(_kartuSampah),
      ],
    );

    // Mode tab: hanya tampilkan konten katalog, tanpa Scaffold
    // dan tanpa bottom navigation tambahan.
    if (!widget.showBottomBar) {
      return Container(color: _bg, child: content);
    }

    // Mode halaman mandiri.
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(child: content),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ====== HEADER ======
  Widget _header() => Row(
    children: [
      IconButton(
        tooltip: 'Kembali',
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const KelolaGabunganScreen()),
          );
        },
        icon: const Icon(Icons.arrow_back_rounded, color: _hijau),
      ),
      const Expanded(
        child: Text(
          'Katalog & Kategori Sampah',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
      IconButton(
        tooltip: 'Profil Pengurus',
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ProfilPengurusScreen()),
          );
        },
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        icon: const Icon(
          Icons.account_circle_outlined,
          color: _hijau,
          size: 30,
        ),
      ),
    ],
  );

  // ====== MENU PENGELOLAAN ======
  Widget _menuPengelolaan() => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: _dialogSampah,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah Kategori', textAlign: TextAlign.center),
          style: FilledButton.styleFrom(
            backgroundColor: _hijau,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            textStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: _kelolaKategori,
          icon: const Icon(Icons.category_outlined, size: 18),
          label: const Text('Kelola Kategori', textAlign: TextAlign.center),
          style: OutlinedButton.styleFrom(
            foregroundColor: _hijau,
            side: const BorderSide(color: _hijau),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            textStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ],
  );

  // ====== TIPS ======
  Widget _tipsCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF2E7D4F), Color(0xFF1FA67A)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.lightbulb_outline, color: Colors.amber),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tips Sukses Setor Sampah',
                style: TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Kenapa Harus Dipilah Sesuai Kategori? ',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: 'Sampah yang bersih dan dipilah tepat sesuai kategori mempermudah timbang posko dan mendapatkan estimasi nilai Rupiah terbaik!',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ====== PENCARIAN ======
  Widget _searchBar() => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: TextField(
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Cari nama kategori sampah, contoh: plastik, logam',
        hintStyle: const TextStyle(fontSize: 13),
        prefixIcon: const Icon(Icons.search, color: _hijau),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );

  // ====== FILTER KATEGORI ======
  Widget _filterChips() {
    const filters = ['Semua', ..._urutanKategori];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final aktif = _filter == f;
          final label = f == 'Semua' ? 'Semua' : _labelKategori(f);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$label (${_jumlah(f)})'),
              selected: aktif,
              selectedColor: _hijau,
              showCheckmark: false,
              labelStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: aktif ? Colors.white : _hijau,
              ),
              onSelected: (_) => setState(() => _filter = f),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _kartuSampah(SampahItem s) => SampahCard(
    key: ValueKey(s.kode),
    item: s,
    onEdit: () => _dialogSampah(index: _daftar.indexOf(s)),
    onDelete: () => _hapusSampah(_daftar.indexOf(s)),
  );

  Widget _kategoriHeader(String kategori, int jumlah) {
    final warna = _warnaKategori(kategori);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            _labelKategori(kategori),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: warna,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '($jumlah)',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // ====== CATATAN HARGA ======
  Widget _estimasiNote() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFFFE9B8),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'Estimasi Nilai Setor: '),
          TextSpan(
            text: 'Harga dapat berubah sewaktu-waktu mengikuti kondisi pengepul mitra Posko RT/RW.',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      style: TextStyle(fontSize: 11, color: Colors.black87),
    ),
  );

  // ====== TAMBAH / EDIT KATALOG ======
  Future<void> _dialogSampah({int? index}) async {
    final isEdit = index != null;
    final item = isEdit ? _daftar[index] : null;

    final namaController = TextEditingController(text: item?.nama ?? '');
    final hargaController = TextEditingController(
      text: item == null ? '' : item.harga.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final catatanController = TextEditingController(text: item?.catatan ?? '');

    final formKey = GlobalKey<FormState>();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEdit ? 'Edit Kategori Harga' : 'Tambah Kategori Harga'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _input(
                    namaController,
                    'Nama kategori sampah (contoh: Plastik)',
                    validator: _wajib,
                  ),
                  const SizedBox(height: 10),
                  _input(
                    hargaController,
                    'Harga per kg (contoh: 4.500)',
                    validator: _wajib,
                  ),
                  const SizedBox(height: 10),
                  _input(
                    catatanController,
                    'Catatan / deskripsi',
                    validator: _wajib,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan == true && mounted) {
      final hargaAngka = int.tryParse(
        hargaController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      );

      if (hargaAngka == null || hargaAngka <= 0) {
        _pesan('Harga tidak valid.');
      } else {
        final payload = <String, dynamic>{
          'nama_kategori': namaController.text.trim(),
          'harga_per_kg': hargaAngka,
          'deskripsi': catatanController.text.trim(),
          'status': 'aktif',
        };

        final itemId = isEdit ? item?.id : null;
        final res = isEdit && itemId != null
            ? await ApiClient.patch('/katalog/$itemId', payload)
            : await ApiClient.post('/katalog', payload);

        if (!mounted) return;

        if (!res.isSuccess) {
          _pesan(res.firstError);
        } else {
          await _muatKatalog();
          if (!mounted) return;
          _pesan(
            isEdit
                ? 'Katalog berhasil diubah.'
                : 'Katalog berhasil ditambahkan.',
          );
        }
      }
    }

    namaController.dispose();
    hargaController.dispose();
    catatanController.dispose();
  }

  // ====== HAPUS KATALOG ======
  Future<void> _hapusSampah(int index) async {
    final item = _daftar[index];

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Katalog'),
        content: Text('Hapus katalog "${item.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: _merah),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && mounted) {
      if (item.id != null) {
        final res = await ApiClient.delete('/katalog/${item.id}');
        if (!mounted) return;

        if (!res.isSuccess) {
          _pesan(res.firstError);
          return;
        }
      }

      await _muatKatalog();
      if (!mounted) return;

      if (_filter != 'Semua' && !_urutanKategori.contains(_filter)) {
        setState(() => _filter = 'Semua');
      }

      _pesan('Katalog berhasil dinonaktifkan.');
    }
  }

  // ====== TAMBAH / EDIT / HAPUS KATEGORI ======
  Future<void> _kelolaKategori() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Kelola Kategori Sampah'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await _formKategori();
                      setDialogState(() {});
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Kategori'),
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: _urutanKategori.expand<Widget>((kelompok) {
                      final items =
                          _daftar.where((s) => s.kategori == kelompok).toList()
                            ..sort(
                              (a, b) => a.nama.toLowerCase().compareTo(
                                b.nama.toLowerCase(),
                              ),
                            );
                      if (items.isEmpty) return const <Widget>[];

                      return <Widget>[
                        _kategoriHeader(kelompok, items.length),
                        ...items.map(
                          (item) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: _warnaKategori(kelompok)
                                  .withValues(alpha: .15),
                              child: Icon(
                                Icons.category_outlined,
                                color: _warnaKategori(kelompok),
                              ),
                            ),
                            title: Text(item.nama),
                            subtitle: Text(item.harga),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit kategori',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: _hijau,
                                  ),
                                  onPressed: () async {
                                    await _formKategori(
                                      kategoriLama: item.nama,
                                    );
                                    setDialogState(() {});
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Hapus kategori',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: _merah,
                                  ),
                                  onPressed: () async {
                                    await _hapusKategori(item.nama);
                                    setDialogState(() {});
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ];
                    }).toList(),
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
      ),
    );
  }

  Future<void> _formKategori({String? kategoriLama}) async {
    final controller = TextEditingController(text: kategoriLama ?? '');

    var hargaAwal = '';
    for (final item in _daftar) {
      if (item.nama.toUpperCase() == kategoriLama?.toUpperCase()) {
        hargaAwal = item.harga.replaceAll(RegExp(r'[^0-9]'), '');
        break;
      }
    }
    final hargaController = TextEditingController(text: hargaAwal);

    final formKey = GlobalKey<FormState>();

    final namaBaru = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(kategoriLama == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama kategori',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama kategori wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: hargaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga per kg',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final angka = int.tryParse(
                    (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                  );
                  return angka == null || angka <= 0
                      ? 'Harga wajib diisi dengan angka.'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();
    final hargaInput = hargaController.text;
    hargaController.dispose();

    if (namaBaru == null || !mounted) return;

    final normalized = _normalisasiKategori(namaBaru);

    final bentrok = _semuaKategori.any(
      (k) =>
          k.toLowerCase() == normalized.toLowerCase() &&
          k.toUpperCase() != kategoriLama?.toUpperCase(),
    );

    if (bentrok) {
      _pesan('Kategori tersebut sudah ada.');
      return;
    }

    final kategoriId = kategoriLama == null
        ? null
        : (_kategoriIds[kategoriLama.toUpperCase()] ??
              _kategoriIds[kategoriLama]);

    if (kategoriLama != null && kategoriId == null) {
      _pesan('Kategori tidak ditemukan di server.');
      return;
    }

    final harga = int.tryParse(hargaInput.replaceAll(RegExp(r'[^0-9]'), ''));
    if (harga == null || harga <= 0) {
      _pesan('Harga tidak valid.');
      return;
    }

    final payload = <String, dynamic>{
      'nama_kategori': normalized,
      'harga_per_kg': harga,
      'status': 'aktif',
    };
    final res = kategoriLama == null
        ? await ApiClient.post('/katalog', payload)
        : await ApiClient.patch('/katalog/$kategoriId', payload);

    if (!mounted) return;

    if (!res.isSuccess) {
      _pesan(res.firstError);
      return;
    }

    await _muatKatalog();
    if (!mounted) return;

    _pesan(
      kategoriLama == null
          ? 'Kategori berhasil ditambahkan.'
          : 'Kategori berhasil diubah.',
    );
  }

  String _normalisasiKategori(String nama) {
    final trimmed = nama.trim();

    switch (trimmed.toLowerCase()) {
      case 'plastik':
        return 'PLASTIK';
      case 'logam':
        return 'LOGAM';
      case 'limbah':
        return 'LIMBAH';
      case 'lainnya':
        return 'LAINNYA';
      case 'kertas & kardus':
      case 'kertas/kardus':
        return 'KERTAS/KARDUS';
      default:
        return trimmed.toUpperCase();
    }
  }

  Future<void> _hapusKategori(String kategori) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Hapus kategori "$kategori"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: _merah),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && mounted) {
      final kategoriId =
          _kategoriIds[kategori.toUpperCase()] ?? _kategoriIds[kategori];

      if (kategoriId == null) {
        _pesan('Kategori tidak ditemukan di server.');
        return;
      }

      final res = await ApiClient.delete('/katalog/$kategoriId');
      if (!mounted) return;

      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }

      await _muatKatalog();
      if (!mounted) return;

      _pesan('Kategori berhasil dihapus.');
    }
  }

  // ====== INPUT FORM ======
  Widget _input(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  String? _wajib(String? value) {
    return value == null || value.trim().isEmpty
        ? 'Bagian ini wajib diisi.'
        : null;
  }

  void _pesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  // ====== BOTTOM NAVIGATION PENGURUS ======
  Widget _buildBottomNav() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: 1,
      backgroundColor: Colors.white,
      selectedItemColor: _hijau,
      unselectedItemColor: Colors.black45,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      onTap: (index) {
        // Menu Kelola selalu membuka halaman gabungan.
        if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const KelolaGabunganScreen()),
          );
          return;
        }

        late final Widget tujuan;

        switch (index) {
          case 0:
            tujuan = const VerifikasiWargaScreen();
            break;
          case 2:
            tujuan = const KelolaAntrianPengumumanScreen();
            break;
          case 3:
            tujuan = const RekapGabunganScreen();
            break;
          case 4:
            tujuan = const ProfilPengurusScreen();
            break;
          default:
            return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => tujuan),
        );
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.check_circle_outline),
          label: 'Verifikasi',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assignment_outlined),
          label: 'Kelola',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.groups_outlined),
          label: 'Antrian Warga',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Rekap'),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Pengurus',
        ),
      ],
    );
  }
}

// ====== KARTU ITEM SAMPAH ======
class SampahCard extends StatelessWidget {
  final SampahItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SampahCard({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final warna = _warnaKategori(item.kategori);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: item.berbahaya ? Border.all(color: _merah, width: 1.2) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.kode,
                  style: TextStyle(fontWeight: FontWeight.bold, color: warna),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KATEGORI ${item.kategori}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: warna,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.nama,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit katalog',
                    onPressed: onEdit,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: _hijau,
                      size: 21,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus katalog',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: _merah,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (item.berbahaya) ...[
                Container(
                  key: const ValueKey('badge-b3'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _merah,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'B3 BERBAHAYA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(key: ValueKey('gap-b3'), width: 6),
              ],
              Expanded(
                key: const ValueKey('badge-kategori'),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.badge,
                      style: const TextStyle(fontSize: 9),
                    ),
                  ),
                ),
              ),
              Container(
                key: const ValueKey('harga'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE0A3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.harga,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: item.berbahaya ? _merah : const Color(0xFFEFEFEF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Catatan Pemilahan: ${item.catatan}',
              style: TextStyle(
                fontSize: 11,
                color: item.berbahaya ? Colors.white : Colors.black54,
                fontWeight: item.berbahaya
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
