import 'package:material_ui/material_ui.dart';
import 'package:trim_pbl306/app/theme/app_colors.dart';
import 'package:trim_pbl306/core/models/sampah_item.dart';
import 'package:trim_pbl306/core/config/api_config.dart';
import 'package:trim_pbl306/core/utils/kategori_sampah_style.dart';

/// Kartu item katalog sampah.
///
/// Dua varian tampilan dipertahankan agar perilaku visual tidak berubah:
/// - [SampahCard.warga]  : harga dan badge di kanan atas.
/// - [SampahCard.pengurus]: tombol edit/hapus, badge dan harga di baris bawah.
class SampahCard extends StatelessWidget {
  final SampahItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool _pengurus;

  const SampahCard.warga({super.key, required this.item})
    : onEdit = null,
      onDelete = null,
      _pengurus = false;

  const SampahCard.pengurus({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  }) : _pengurus = true;

  @override
  Widget build(BuildContext context) {
    final warna = KategoriSampahStyle.warna(item.kategori);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: item.berbahaya
            ? Border.all(color: AppColors.merah, width: 1.2)
            : null,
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
              _fotoAtauKode(context, warna),
              const SizedBox(width: 10),
              Expanded(child: _judul(warna)),
              const SizedBox(width: 8),
              if (_pengurus) _tombolAksi() else _hargaDanBadge(),
            ],
          ),
          const SizedBox(height: 8),
          if (_pengurus) ...[_barisBadgePengurus(), const SizedBox(height: 8)],
          _catatan(),
        ],
      ),
    );
  }

  Widget _fotoAtauKode(BuildContext context, Color warna) {
    final fotoUrl = ApiConfig.fotoKatalogUrl(item.fotoUrl);
    final thumbnail = _kode(warna, fotoUrl);
    if (_pengurus || fotoUrl == null) return thumbnail;

    return Tooltip(
      message: 'Lihat foto ${item.nama}',
      child: InkWell(
        onTap: () => _lihatFoto(context, fotoUrl),
        borderRadius: BorderRadius.circular(8),
        child: thumbnail,
      ),
    );
  }

  Future<void> _lihatFoto(BuildContext context, String url) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(item.nama),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                height: 220,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Text('Foto tidak dapat dimuat.')),
                ),
              ),
              Text(
                '${KategoriSampahStyle.label(item.kategori)} • ${item.harga}',
              ),
              if (item.catatan.isNotEmpty) Text(item.catatan),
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

  Widget _kode(Color warna, String? fotoUrl) {
    return Container(
      padding: fotoUrl != null && fotoUrl.isNotEmpty
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: fotoUrl != null && fotoUrl.isNotEmpty
          ? Clip.antiAlias
          : Clip.none,
      child: fotoUrl != null && fotoUrl.isNotEmpty
          ? Image.network(
              fotoUrl,
              width: 46,
              height: 46,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Text(
                  item.kode,
                  style: TextStyle(fontWeight: FontWeight.bold, color: warna),
                ),
              ),
            )
          : Text(
              item.kode,
              style: TextStyle(fontWeight: FontWeight.bold, color: warna),
            ),
    );
  }

  Widget _judul(Color warna) {
    final label = _pengurus
        ? item.kategori
        : KategoriSampahStyle.label(item.kategori);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'KATEGORI $label',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: warna,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          item.nama,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _chipB3({Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.merah,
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
    );
  }

  Widget _chipHarga() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE0A3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        item.harga,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _chipBadge({Key? key, EdgeInsets? padding}) {
    return Container(
      key: key,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(item.badge, style: const TextStyle(fontSize: 9)),
    );
  }

  Widget _hargaDanBadge() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.berbahaya) ...[_chipB3(), const SizedBox(width: 6)],
            _chipHarga(),
          ],
        ),
        const SizedBox(height: 4),
        _chipBadge(),
      ],
    );
  }

  Widget _tombolAksi() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit katalog',
          onPressed: onEdit,
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.edit_outlined,
            color: AppColors.hijau,
            size: 21,
          ),
        ),
        IconButton(
          tooltip: 'Hapus katalog',
          onPressed: onDelete,
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.delete_outline,
            color: AppColors.merah,
            size: 21,
          ),
        ),
      ],
    );
  }

  Widget _barisBadgePengurus() {
    return Row(
      children: [
        if (item.berbahaya) ...[
          _chipB3(key: const ValueKey('badge-b3')),
          const SizedBox(key: ValueKey('gap-b3'), width: 6),
        ],
        Expanded(
          key: const ValueKey('badge-kategori'),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _chipBadge(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _catatan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: item.berbahaya ? AppColors.merah : const Color(0xFFEFEFEF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Catatan Pemilahan: ${item.catatan}',
        style: TextStyle(
          fontSize: 11,
          color: item.berbahaya ? Colors.white : Colors.black54,
          fontWeight: item.berbahaya ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
