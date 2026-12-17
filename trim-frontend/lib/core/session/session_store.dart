import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sumber tunggal data sesi login (token, role, nama pengguna).
///
/// Di-persist pada penyimpanan lokal via `shared_preferences` agar sesi
/// bertahan saat refresh (web) maupun aplikasi dibuka ulang. [unauthorized]
/// menandakan token tidak lagi valid (401) agar lapisan UI bisa mengarahkan
/// ke halaman login.
class SessionStore {
  SessionStore._();

  static const _kToken = 'sess.token';
  static const _kRole = 'sess.role';
  static const _kNama = 'sess.nama';

  static String? _token;
  static String? role;
  static String? nama;

  /// Bertambah setiap kali ada respons 401/Unauthenticated terdeteksi.
  static final ValueNotifier<int> unauthorized = ValueNotifier<int>(0);

  static String? get token => _token;
  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  static bool get isPengurus => role == 'pengurus';
  static bool get isUbs => role == 'ubs';
  static bool get isWarga => role == 'warga';

  /// Muat sesi tersimpan sebelum aplikasi berjalan.
  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    // Token kosong (mis. sisa penulisan null lama) dianggap tidak login.
    final tersimpan = prefs.getString(_kToken);
    _token = (tersimpan == null || tersimpan.isEmpty) ? null : tersimpan;
    role = prefs.getString(_kRole);
    nama = prefs.getString(_kNama);
  }

  static void set({
    required String? token,
    String? userRole,
    String? userNama,
  }) {
    final tokenBaru = (token == null || token.isEmpty) ? null : token;
    if (tokenBaru == null) {
      // Jangan pernah menyimpan sesi tanpa token: restore() akan
      // menganggapnya login padahal semua request bakal ditolak.
      clear();
      return;
    }

    _token = tokenBaru;
    role = userRole ?? role;
    nama = userNama ?? nama;

    // Simpan asinkron; tidak memblokir alur login.
    SharedPreferences.getInstance().then((prefs) async {
      await prefs.setString(_kToken, tokenBaru);
      await prefs.setString(_kRole, role ?? '');
      await prefs.setString(_kNama, nama ?? '');
    });
  }

  /// Bersihkan sesi lokal dan beri sinyal bahwa sesi telah berakhir.
  static void clear({bool markUnauthorized = false}) {
    _token = null;
    role = null;
    nama = null;
    SharedPreferences.getInstance().then((prefs) async {
      await prefs.remove(_kToken);
      await prefs.remove(_kRole);
      await prefs.remove(_kNama);
    });
    if (markUnauthorized) unauthorized.value++;
  }
}
