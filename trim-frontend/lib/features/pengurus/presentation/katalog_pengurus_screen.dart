import 'dart:typed_data';

import 'package:trim_pbl306/core/config/api_config.dart';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'package:trim_pbl306/app/widgets/role_bottom_nav.dart';
import 'package:trim_pbl306/core/models/sampah_item.dart';
import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/utils/kategori_sampah_style.dart';
import 'package:trim_pbl306/core/widgets/sampah_card.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/profil_pengurus_screen.dart';

const _hijau = Color(0xFF0F6E56);
const _bg = Color(0xFFF4F1E8);
const _merah = Color(0xFFD32F2F);

final List<SampahItem> katalogAwal = [];

class KatalogPengurusScreen extends StatefulWidget {
  final bool showBottomBar;

  const KatalogPengurusScreen({super.key, this.showBottomBar = true});

  @override
  State<KatalogPengurusScreen> createState() => _KatalogPengurusScreenState();
}

class _KatalogPengurusScreenState extends State<KatalogPengurusScreen> {
  String _filter = 'Semua';
  String _query = '';
  bool _sedangSimpan = false;

  List<SampahItem> _daftar = List<SampahItem>.from(katalogAwal);

  /// Foto baru yang dipilih dari galeri pada dialog tambah/edit.
  /// Disimpan sebagai byte agar jalan di web, Android, dan desktop.
  Uint8List? _previewBytes;
  bool _hapusFotoSaatSimpan = false;
  String? _previewFilename;

  @override
  void initState() {
    super.initState();
    _muatKatalog();
  }

  Future<void> _muatKatalog() async {
    try {
      final katalogRes = await ApiClient.katalog();
      if (!mounted) return;
      if (!katalogRes.isSuccess) {
        _pesan(katalogRes.firstError);
        return;
      }

      final items = katalogRes.dataList.map((m) {
        final nama = m['nama_sampah']?.toString() ?? '-';
        final kelompok =
            (m['kelompok']?.toString() ?? KategoriSampahStyle.dariNama(nama))
                .toUpperCase();
        return SampahItem(
          id: (m['id'] as num?)?.toInt(),
          kode: 'S${m['id']}',
          kategori: kelompok,
          nama: nama,
          harga: m['harga']?.toString() ?? '-',
          hargaPerKg: num.tryParse(m['harga_per_kg']?.toString() ?? ''),
          badge:
              m['kelompok_label']?.toString() ??
              KategoriSampahStyle.label(kelompok),
          catatan: m['deskripsi']?.toString() ?? '',
          berbahaya: kelompok == 'LIMBAH',
          fotoUrl: m['foto_url']?.toString(),
        );
      }).toList();

      items.sort((a, b) {
        final banding = KategoriSampahStyle.indeks(a.kategori)
            .compareTo(KategoriSampahStyle.indeks(b.kategori));
        if (banding != 0) return banding;
        return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
      });

      setState(() {
        _daftar = items;
        if (_filter != 'Semua' &&
            !KategoriSampahStyle.urutan.contains(_filter)) {
          _filter = 'Semua';
        }
      });
    } catch (_) {
      if (!mounted) return;
      _pesan('Gagal memuat katalog. Periksa koneksi ke server.');
    }
  }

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
          ...KategoriSampahStyle.urutan.expand<Widget>((kategori) {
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

    // Mode tab: hanya konten katalog, tanpa Scaffold & bottom nav.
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
  Widget _menuPengelolaan() => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: _sedangSimpan ? null : () => _dialogSampah(),
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Tambah Kategori'),
      style: FilledButton.styleFrom(backgroundColor: _hijau),
    ),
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
    const filters = ['Semua', ...KategoriSampahStyle.urutan];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final aktif = _filter == f;
          final label = f == 'Semua' ? 'Semua' : KategoriSampahStyle.label(f);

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

  Widget _kartuSampah(SampahItem s) => SampahCard.pengurus(
    key: ValueKey(s.kode),
    item: s,
    onEdit: _sedangSimpan ? null : () => _dialogSampah(item: s),
    onDelete: _sedangSimpan ? null : () => _hapusSampah(s),
  );

  Widget _kategoriHeader(String kategori, int jumlah) {
    final warna = KategoriSampahStyle.warna(kategori);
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
            KategoriSampahStyle.label(kategori),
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
            text: 'Harga dapat berubah sewaktu-waktu mengikuti kondisi pengepul mitra Posko RT/RW Plamo Garden.',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      style: TextStyle(fontSize: 11, color: Colors.black87),
    ),
  );

  // ====== TAMBAH / EDIT KATALOG ======
  Future<void> _dialogSampah({SampahItem? item}) async {
    final isEdit = item != null;
    if (isEdit && item.id == null) {
      _pesan('ID katalog tidak ditemukan.');
      return;
    }

    _hapusFotoSaatSimpan = false;
    _previewBytes = null;
    _previewFilename = null;

    var kelompok = item?.kategori;
    var nama = item?.nama ?? '';
    var harga = item?.hargaPerKg?.toString() ?? '';
    var catatan = item?.catatan ?? '';

    final formKey = GlobalKey<FormState>();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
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
                      nama,
                      'Nama kategori sampah',
                      validator: _wajib,
                      onSaved: (v) => nama = v!,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: kelompok,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Kelompok',
                        border: OutlineInputBorder(),
                      ),
                      items: KategoriSampahStyle.urutan
                          .map(
                            (kode) => DropdownMenuItem(
                              value: kode,
                              child: Text(KategoriSampahStyle.label(kode)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => kelompok = value,
                      validator: _wajib,
                    ),
                    const SizedBox(height: 10),
                    _input(
                      harga,
                      'Harga per kg (contoh: 4500)',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) =>
                          _hargaAngka(v) == null ? 'Harga tidak valid.' : null,
                      onSaved: (v) => harga = v!,
                    ),
                    const SizedBox(height: 10),
                    _input(
                      catatan,
                      'Catatan / deskripsi',
                      onSaved: (v) => catatan = v!,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    _areaFoto(item, dialogContext, setDialogState),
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
                  formKey.currentState!.save();
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || simpan != true) return;

    final payload = <String, dynamic>{
      'nama_kategori': nama.trim(),
      'kelompok': kelompok,
      'harga_per_kg': _hargaAngka(harga),
      'deskripsi': catatan.trim(),
      'status': 'aktif',
    };

    final itemId = item?.id;
    setState(() => _sedangSimpan = true);
    final fotoBaru = _previewBytes;
    final namaFoto = _previewFilename ?? 'foto.png';

    try {
      final res = itemId != null
          ? await ApiClient.patch('/katalog/$itemId', payload)
          : await ApiClient.post('/katalog', payload);
      if (!mounted) return;
      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }
      final id = itemId ?? (res.data?['id'] as num?)?.toInt();
      if (id != null && (fotoBaru != null || _hapusFotoSaatSimpan)) {
        while (mounted) {
          final hasil = fotoBaru != null
              ? await ApiClient.uploadFotoKatalog(
                  id,
                  fotoBaru,
                  filename: namaFoto,
                )
              : await ApiClient.hapusFotoKatalog(id);
          if (!mounted) return;
          if (hasil.isSuccess) break;
          final ulang = await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: const Text('Kategori tersimpan, foto belum berubah'),
              content: Text(hasil.firstError),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Tutup'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          );
          if (ulang != true) {
            if (mounted) await _muatKatalog();
            return;
          }
        }
      }
      if (!mounted) return;
      await _muatKatalog();
      if (mounted) _pesan('Katalog berhasil disimpan.');
    } finally {
      _previewBytes = null;
      _previewFilename = null;
      _hapusFotoSaatSimpan = false;
      if (mounted) setState(() => _sedangSimpan = false);
    }
  }

  // ====== HAPUS KATALOG ======
  Future<void> _hapusSampah(SampahItem item) async {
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

    if (!mounted || yakin != true) return;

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

    if (_filter != 'Semua' && !KategoriSampahStyle.urutan.contains(_filter)) {
      setState(() => _filter = 'Semua');
    }

    _pesan('Katalog berhasil dinonaktifkan.');
  }

  // ====== AREA FOTO ======
  Widget _areaFoto(
    SampahItem? item,
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) {
    final urlLama = _hapusFotoSaatSimpan
        ? null
        : ApiConfig.fotoKatalogUrl(item?.fotoUrl);
    final adaFotoLama = urlLama != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Katalog',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            if (_previewBytes != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      _previewBytes!,
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, color: _merah, size: 18),
                        onPressed: () {
                          setDialogState(() {
                            _previewBytes = null;
                            _previewFilename = null;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (urlLama != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      urlLama,
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 88,
                        height: 88,
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, color: _merah, size: 18),
                        onPressed: () =>
                            setDialogState(() => _hapusFotoSaatSimpan = true),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                );
                if (picked != null && dialogContext.mounted) {
                  final bytes = await picked.readAsBytes();
                  if (!mounted) return;
                  setDialogState(() {
                    _previewBytes = bytes;
                    _previewFilename = picked.name;
                  });
                }
              },
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
              label: Text(
                (_previewBytes != null || adaFotoLama)
                    ? 'Ganti Foto'
                    : 'Tambah Foto',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _hijau,
                side: const BorderSide(color: _hijau),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ====== INPUT FORM ======
  Widget _input(
    String initialValue,
    String label, {
    required FormFieldSetter<String> onSaved,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      initialValue: initialValue,
      onSaved: onSaved,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  num? _hargaAngka(String? value) {
    final text = (value ?? '').trim();
    // Terima 4.500 sebagai ribuan; desimal dapat ditulis dengan koma.
    final normalized = RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(text)
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text.replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
    final harga = num.tryParse(normalized);
    return harga != null && harga.isFinite ? harga : null;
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
    return RoleBottomNav.pengurus(currentIndex: 1);
  }
}
