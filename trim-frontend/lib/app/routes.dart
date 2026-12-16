import 'package:material_ui/material_ui.dart';

import 'package:trim_pbl306/features/auth/presentation/login_warga_screen.dart';
import 'package:trim_pbl306/features/auth/presentation/whatsapp_gate_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_antrian_pengumuman_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/profil_pengurus_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/rekap_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/verifikasi_warga_screen.dart';
import 'package:trim_pbl306/features/ubs/presentation/profil_ubs_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/beranda_warga_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/dompet_warga_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/profil_warga_screen.dart';

/// Nama route terpusat.
///
/// Aturan: screen cukup memakai [AppNavigator] atau `Navigator` dengan nama
/// route dari kelas ini, bukan membuat `MaterialPageRoute` ke layar lain.
class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const whatsappGate = '/warga/whatsapp-gate';
  static const berandaWarga = '/warga/beranda';
  static const dompetWarga = '/warga/dompet';
  static const profilWarga = '/warga/profil';
  static const verifikasiPengurus = '/pengurus/verifikasi';
  static const kelolaPengurus = '/pengurus/kelola';
  static const antrianPengurus = '/pengurus/antrian';
  static const rekapPengurus = '/pengurus/rekap';
  static const profilPengurus = '/pengurus/profil';
  static const profilUbs = '/ubs/profil';

  static Map<String, WidgetBuilder> get table => {
        login: (_) => const LoginScreenWarga(),
        whatsappGate: (_) => const WhatsAppGatePage(),
        berandaWarga: (_) => const BerandaWargaScreen(),
        dompetWarga: (_) => const DompetPage(),
        profilWarga: (_) => const ProfilWargaScreen(),
        verifikasiPengurus: (_) => const VerifikasiWargaScreen(),
        kelolaPengurus: (_) => const KelolaGabunganScreen(),
        antrianPengurus: (_) => const KelolaAntrianPengumumanScreen(),
        rekapPengurus: (_) => const RekapGabunganScreen(),
        profilPengurus: (_) => const ProfilPengurusScreen(),
        profilUbs: (_) => const ProfileUbs(),
      };
}

/// Helper navigasi lintas role.
class AppNavigator {
  AppNavigator._();

  /// Tujuan setelah login berhasil untuk role warga.
  static void keBerandaWarga(BuildContext context, {required bool joined}) {
    Navigator.pushReplacementNamed(context, ruteWarga(joined: joined));
  }

  static String ruteWarga({required bool joined}) =>
      joined ? AppRoutes.berandaWarga : AppRoutes.whatsappGate;

  static String ruteUntukRole(String? role) {
    return switch (role) {
      'pengurus' => AppRoutes.verifikasiPengurus,
      'ubs' => AppRoutes.profilUbs,
      'warga' => AppRoutes.whatsappGate,
      _ => AppRoutes.login,
    };
  }

  /// Tujuan setelah login berhasil berdasarkan role backend.
  static void berdasarkanRole(BuildContext context, String role) {
    Navigator.pushReplacementNamed(context, ruteUntukRole(role));
  }

  /// Ganti seluruh riwayat navigasi (dipakai saat memulihkan sesi).
  static void bukaAwal(BuildContext context, String route) {
    Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false);
  }

  /// Kembali ke halaman login dan bersihkan seluruh riwayat navigasi.
  static void keLogin(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }
}
