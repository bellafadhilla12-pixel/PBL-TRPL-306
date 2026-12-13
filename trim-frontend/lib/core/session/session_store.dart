/// Sumber tunggal data sesi login (token, role, nama pengguna).
///
/// Disimpan di memori; tidak ada dependency tambahan.
class SessionStore {
  SessionStore._();

  static String? _token;
  static String? role;
  static String? nama;

  static String? get token => _token;
  static bool get isLoggedIn => _token != null;
  static bool get isPengurus => role == 'pengurus';
  static bool get isUbs => role == 'ubs';
  static bool get isWarga => role == 'warga';

  static void set({
    required String? token,
    String? userRole,
    String? userNama,
  }) {
    _token = token;
    role = userRole ?? role;
    nama = userNama ?? nama;
  }

  static void clear() {
    _token = null;
    role = null;
    nama = null;
  }
}
