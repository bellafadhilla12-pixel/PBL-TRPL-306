import 'package:flutter/material.dart';

import '../../services/api_client.dart';

class KelolaPengumumanScreen extends StatefulWidget {
  const KelolaPengumumanScreen({super.key});

  @override
  State<KelolaPengumumanScreen> createState() => _KelolaPengumumanScreenState();
}

class _KelolaPengumumanScreenState extends State<KelolaPengumumanScreen> {
  static const Color bg = Color(0xFFF0F0E8);
  static const Color green = Color(0xFF1B8A6B);
  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color border = Color(0xFFE1E5DD);

  bool _memuat = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });

    try {
      final res = await ApiClient.pengumumanTeks();
      if (!mounted) return;

      if (!res.isSuccess) {
        setState(() => _error = res.firstError);
        return;
      }

      setState(() => _items = res.dataList);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa terhubung ke server.');
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      child: RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _banner(),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daftar Pengumuman',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _tambah,
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_memuat && _items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _items.isEmpty)
              _errorState()
            else if (_items.isEmpty)
              _emptyState()
            else
              ..._items.map(_kartu),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengumuman Teks',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Terbitkan informasi bebas untuk seluruh warga TRIM.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Icon(Icons.campaign_rounded, size: 46, color: Colors.white),
        ],
      ),
    );
  }

  Widget _kartu(Map<String, dynamic> item) {
    final aktif = item['status']?.toString() == 'aktif';
    final tanggal = _formatTanggal(item['tanggal']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item['judul']?.toString() ?? '-',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                    fontSize: 15,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Kelola pengumuman',
                icon: const Icon(Icons.more_vert_rounded, color: green),
                onSelected: (value) {
                  if (value == 'edit') _edit(item);
                  if (value == 'hapus') _hapus(item);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'hapus',
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 20,
                          color: Colors.red,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Nonaktifkan',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item['deskripsi']?.toString() ?? '-',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: aktif
                      ? const Color(0xFFE8EFE5)
                      : const Color(0xFFF3E5E5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  aktif ? 'Aktif' : 'Nonaktif',
                  style: TextStyle(
                    color: aktif ? green : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.event_outlined, size: 14, color: Colors.black45),
              const SizedBox(width: 4),
              Text(
                tanggal,
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: const Column(
        children: [
          Icon(Icons.campaign_outlined, size: 44, color: green),
          SizedBox(height: 12),
          Text(
            'Belum ada pengumuman',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: darkGreen,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tambahkan pengumuman agar informasi penting sampai ke warga.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 40, color: Colors.black26),
          const SizedBox(height: 10),
          Text(_error ?? 'Terjadi kesalahan.', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
        ],
      ),
    );
  }

  Future<void> _tambah() async {
    final hasil = await _form();
    if (!mounted || hasil == null) return;

    final res = await ApiClient.buatPengumuman(hasil);
    if (!mounted) return;

    if (!res.isSuccess) {
      _pesan(res.firstError);
      return;
    }

    await _muat();
    if (mounted) _pesan('Pengumuman berhasil diterbitkan.');
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final hasil = await _form(item: item);
    if (!mounted || hasil == null) return;

    final id = (item['id'] as num?)?.toInt();
    if (id == null) return;

    final res = await ApiClient.ubahPengumuman(id, hasil);
    if (!mounted) return;

    if (!res.isSuccess) {
      _pesan(res.firstError);
      return;
    }

    await _muat();
    if (mounted) _pesan('Pengumuman berhasil diperbarui.');
  }

  Future<void> _hapus(Map<String, dynamic> item) async {
    final id = (item['id'] as num?)?.toInt();
    if (id == null) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan Pengumuman?'),
        content: Text(
          'Pengumuman "${item['judul']}" tidak akan tampil lagi di beranda warga.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );

    if (!mounted || yakin != true) return;

    final res = await ApiClient.hapusPengumuman(id);
    if (!mounted) return;

    if (!res.isSuccess) {
      _pesan(res.firstError);
      return;
    }

    await _muat();
    if (mounted) _pesan('Pengumuman dinonaktifkan.');
  }

  Future<Map<String, dynamic>?> _form({Map<String, dynamic>? item}) async {
    final formKey = GlobalKey<FormState>();
    final judulController = TextEditingController(
      text: item?['judul']?.toString() ?? '',
    );
    final deskripsiController = TextEditingController(
      text: item?['deskripsi']?.toString() ?? '',
    );

    var tanggal =
        DateTime.tryParse(item?['tanggal']?.toString() ?? '') ?? DateTime.now();
    var status = item?['status']?.toString() ?? 'aktif';

    final hasil = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                item == null ? 'Tambah Pengumuman' : 'Edit Pengumuman',
                style: const TextStyle(
                  color: darkGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: judulController,
                        maxLength: 255,
                        decoration: _input('Judul pengumuman'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Judul wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: deskripsiController,
                        maxLines: 4,
                        decoration: _input('Isi pengumuman'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Isi pengumuman wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: tanggal,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 3650),
                            ),
                          );
                          if (picked != null) {
                            setDialogState(() => tanggal = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: _input('Tanggal pengumuman'),
                          child: Row(
                            children: [
                              Expanded(child: Text(_formatTanggalIso(tanggal))),
                              const Icon(Icons.calendar_month, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: _input('Status'),
                        items: const [
                          DropdownMenuItem(
                            value: 'aktif',
                            child: Text('Aktif'),
                          ),
                          DropdownMenuItem(
                            value: 'nonaktif',
                            child: Text('Nonaktif'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => status = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(dialogContext, <String, dynamic>{
                      'judul': judulController.text.trim(),
                      'deskripsi': deskripsiController.text.trim(),
                      'tanggal_pengumuman': tanggal
                          .toIso8601String()
                          .split('T')
                          .first,
                      'status': status,
                    });
                  },
                  child: Text(item == null ? 'Simpan' : 'Perbarui'),
                ),
              ],
            );
          },
        );
      },
    );

    judulController.dispose();
    deskripsiController.dispose();
    return hasil;
  }

  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      counterStyle: const TextStyle(fontSize: 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    );
  }

  String _formatTanggal(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final tanggal = DateTime.tryParse(iso);
    if (tanggal == null) return iso;
    return _formatTanggalIso(tanggal);
  }

  String _formatTanggalIso(DateTime tanggal) {
    const bulan = [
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
    return '${tanggal.day} ${bulan[tanggal.month - 1]} ${tanggal.year}';
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: green,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
