import 'package:material_ui/material_ui.dart';

/// Helper tampilan katalog sampah yang dipakai warga dan pengurus.
class KategoriSampahStyle {
  KategoriSampahStyle._();

  static const urutan = [
    'PLASTIK',
    'LOGAM',
    'KERTAS/KARDUS',
    'LIMBAH',
    'LAINNYA',
  ];

  static Color warna(String kategori) {
    switch (kategori.toUpperCase()) {
      case 'LOGAM':
        return const Color(0xFFE6A23C);
      case 'KERTAS/KARDUS':
        return const Color(0xFF7CB342);
      case 'LIMBAH':
        return const Color(0xFFD32F2F);
      case 'LAINNYA':
        return const Color(0xFFF57C00);
      default:
        return const Color(0xFF0F6E56);
    }
  }

  static String label(String kategori) {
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

  static int indeks(String kategori) {
    final index = urutan.indexOf(kategori);
    return index == -1 ? urutan.length : index;
  }

  /// Cadangan bila backend lama belum mengirim field `kelompok`.
  static String dariNama(String nama) {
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
}
