/// Detail satu jenis sampah dalam satu transaksi setoran.
class DetailSetoranSampah {
  const DetailSetoranSampah({
    this.idKategori,
    required this.nama,
    required this.berat,
    required this.hargaPerKg,
    required this.subtotal,
  });

  final int? idKategori;
  final String nama;
  final double? berat;
  final int? hargaPerKg;
  final int? subtotal;
}

/// Satu baris setoran sampah pada layar rekap.
class SetoranSampah {
  final int? id;
  final int? idKategori;
  final String nama;
  final String berat;
  final int nilai;
  final String kategori;
  final String status;
  final List<DetailSetoranSampah> rincian;

  SetoranSampah({
    this.id,
    this.idKategori,
    required this.nama,
    required this.berat,
    required this.nilai,
    required this.kategori,
    this.status = 'sukses',
    this.rincian = const [],
  });
}
