import 'package:material_ui/material_ui.dart';

/// Ringkasan berat/nilai per kategori sampah pada layar rekap.
class KategoriSampah {
  KategoriSampah({
    this.idKategori,
    required this.nama,
    required this.kode,
    this.kelompok = 'Lainnya',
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
