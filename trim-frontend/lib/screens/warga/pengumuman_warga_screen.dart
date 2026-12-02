import 'package:flutter/material.dart';

import '../../services/api_client.dart';

class PengumumanWargaScreen extends StatefulWidget {
  const PengumumanWargaScreen({super.key});

  @override
  State<PengumumanWargaScreen> createState() => _PengumumanWargaScreenState();
}

class _PengumumanWargaScreenState extends State<PengumumanWargaScreen> {
  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color pageColor = Color(0xFFF1F0E8);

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
      final res = await ApiClient.pengumumanTeks(status: 'aktif');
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
    return Scaffold(
      backgroundColor: pageColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: darkGreen),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Pengumuman Warga',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang',
                    onPressed: _memuat ? null : _muat,
                    icon: const Icon(Icons.refresh, color: darkGreen),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_memuat && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 44, color: Colors.black26),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _muat, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada pengumuman aktif dari pengurus.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = _items[index];
          return _kartu(item);
        },
      ),
    );
  }

  Widget _kartu(Map<String, dynamic> item) {
    final judul = item['judul']?.toString() ?? 'Pengumuman';
    final deskripsi = item['deskripsi']?.toString() ?? '-';
    final tanggal = _formatTanggal(item['tanggal']?.toString());
    final pengurus = item['pengurus'];
    final namaPengurus = pengurus is Map ? pengurus['nama']?.toString() : null;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _detail(item),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDCE8E3)),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDFF2EA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.campaign_outlined,
                    color: darkGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: darkGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              deskripsi,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: Colors.black45,
                ),
                const SizedBox(width: 4),
                Text(
                  tanggal,
                  style: const TextStyle(fontSize: 10.5, color: Colors.black45),
                ),
                const Spacer(),
                if (namaPengurus != null && namaPengurus.isNotEmpty)
                  Flexible(
                    child: Text(
                      namaPengurus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Colors.black45,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _detail(Map<String, dynamic> item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          item['judul']?.toString() ?? 'Pengumuman',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatTanggal(item['tanggal']?.toString()),
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
              const SizedBox(height: 12),
              Text(
                item['deskripsi']?.toString() ?? '-',
                style: const TextStyle(height: 1.6),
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

  String _formatTanggal(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final tanggal = DateTime.tryParse(iso);
    if (tanggal == null) return iso;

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
}
