/// Satu baris setoran sampah pada layar rekap.
class SetoranSampah {
  final int? id;
  final String nama;
  final String berat;
  final int nilai;
  final String kategori;
  final String status;

  SetoranSampah({
    this.id,
    required this.nama,
    required this.berat,
    required this.nilai,
    required this.kategori,
    this.status = 'sukses',
  });
}
