/// Helper format angka, rupiah, dan tanggal.
///
/// Semua helper di sini murni (tanpa akses jaringan/state) sehingga bisa
/// dipakai lintas fitur dan mudah diuji.
class Formatters {
  Formatters._();

  static const bulanSingkat = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const bulanPanjang = [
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

  static const hariPanjang = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// 1234567 -> "1.234.567"
  static String angka(num value, {int desimal = 0}) {
    final teks = value.toStringAsFixed(desimal);
    final bagian = teks.split('.');
    final bulat = bagian[0];
    final hasil = StringBuffer();

    for (var i = 0; i < bulat.length; i++) {
      if (i > 0 && (bulat.length - i) % 3 == 0) hasil.write('.');
      hasil.write(bulat[i]);
    }

    return bagian.length > 1 ? '$hasil,${bagian[1]}' : hasil.toString();
  }

  /// 1234567 -> "Rp 1.234.567"
  static String rupiah(num value, {int desimal = 0}) =>
      'Rp ${angka(value, desimal: desimal)}';

  /// 2026-12-09 -> "9 Desember 2026"
  static String tanggalPanjang(DateTime? tanggal) {
    if (tanggal == null) return '-';
    return '${tanggal.day} ${bulanPanjang[tanggal.month - 1]} ${tanggal.year}';
  }

  /// 2026-12-09 -> "9 Des 2026"
  static String tanggalSingkat(DateTime? tanggal) {
    if (tanggal == null) return '-';
    return '${tanggal.day} ${bulanSingkat[tanggal.month - 1]} ${tanggal.year}';
  }

  /// 2026-12-09 -> "Selasa, 9 Desember 2026"
  static String tanggalLengkap(DateTime? tanggal) {
    if (tanggal == null) return '-';
    final hari = hariPanjang[tanggal.weekday - 1];
    return '$hari, ${tanggal.day} ${bulanPanjang[tanggal.month - 1]} '
        '${tanggal.year}';
  }

  /// Parse ISO string; kembalikan null bila tidak valid.
  static DateTime? parseIso(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  /// Parse ISO lalu format panjang; string asli dikembalikan bila gagal.
  static String isoPanjang(String? iso) {
    final tanggal = parseIso(iso);
    if (tanggal == null) return iso == null || iso.isEmpty ? '-' : iso;
    return tanggalPanjang(tanggal);
  }

  /// Parse ISO lalu format singkat; string asli dikembalikan bila gagal.
  static String isoSingkat(String? iso) {
    final tanggal = parseIso(iso);
    if (tanggal == null) return iso == null || iso.isEmpty ? '-' : iso;
    return tanggalSingkat(tanggal);
  }
}
