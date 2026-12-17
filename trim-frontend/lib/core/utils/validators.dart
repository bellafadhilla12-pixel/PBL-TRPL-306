/// Validasi input yang dipakai lintas layar.
class Validators {
  Validators._();

  /// Normalisasi nomor ke format 08xxxxxxxxxx.
  static String normalisasiNomor(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 9) return value.trim();
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    if (digits.startsWith('8')) return '0$digits';
    return digits;
  }

  static bool nomorHpValid(String value) {
    return RegExp(r'^08\d{8,11}$').hasMatch(normalisasiNomor(value));
  }
}
