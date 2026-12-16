/// Model item katalog sampah.
///
/// Dipakai katalog warga (tanpa `id`) dan katalog pengurus (dengan `id`).
class SampahItem {
  final int? id;
  final String kode;
  final String kategori; // PLASTIK, LOGAM, KERTAS/KARDUS, LIMBAH, LAINNYA
  final String nama;
  final String harga;
  final num? hargaPerKg;
  final String badge;
  final String catatan;
  final bool berbahaya;
  final String? fotoUrl; // path relatif dari API, mis. /storage/katalog/xx.jpg

  const SampahItem({
    this.id,
    required this.kode,
    required this.kategori,
    required this.nama,
    required this.harga,
    this.hargaPerKg,
    required this.badge,
    required this.catatan,
    this.berbahaya = false,
    this.fotoUrl,
  });

  SampahItem copyWith({
    int? id,
    String? kode,
    String? kategori,
    String? nama,
    String? harga,
    num? hargaPerKg,
    String? badge,
    String? catatan,
    bool? berbahaya,
    String? fotoUrl,
  }) {
    return SampahItem(
      id: id ?? this.id,
      kode: kode ?? this.kode,
      kategori: kategori ?? this.kategori,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      hargaPerKg: hargaPerKg ?? this.hargaPerKg,
      badge: badge ?? this.badge,
      catatan: catatan ?? this.catatan,
      berbahaya: berbahaya ?? this.berbahaya,
      fotoUrl: fotoUrl ?? this.fotoUrl,
    );
  }
}
