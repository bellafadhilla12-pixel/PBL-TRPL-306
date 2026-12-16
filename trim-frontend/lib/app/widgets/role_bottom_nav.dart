import 'package:material_ui/material_ui.dart';
import 'package:trim_pbl306/app/routes.dart';
import 'package:trim_pbl306/app/theme/app_colors.dart';

/// Bottom navigation bersama untuk role warga dan pengurus.
///
/// Label, ikon, dan tujuan menu disamakan dengan implementasi lama.
class RoleBottomNav extends StatelessWidget {
  final int currentIndex;
  final bool _pengurus;

  const RoleBottomNav.warga({super.key, required this.currentIndex})
      : _pengurus = false;

  const RoleBottomNav.pengurus({super.key, required this.currentIndex})
      : _pengurus = true;

  static const _wargaItems = [
    BottomNavigationBarItem(
      icon: Icon(Icons.home_outlined),
      label: 'Beranda',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.account_balance_wallet_outlined),
      label: 'Dompet',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.person_outline),
      label: 'Warga',
    ),
  ];

  static const _pengurusItems = [
    BottomNavigationBarItem(
      icon: Icon(Icons.check_circle_outline),
      label: 'Verifikasi',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.assignment_outlined),
      label: 'Kelola',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.groups_outlined),
      label: 'Antrian Warga',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.bar_chart),
      label: 'Rekap',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.person_outline),
      label: 'Pengurus',
    ),
  ];

  static const _wargaRoutes = [
    AppRoutes.berandaWarga,
    AppRoutes.dompetWarga,
    AppRoutes.profilWarga,
  ];

  static const _pengurusRoutes = [
    AppRoutes.verifikasiPengurus,
    AppRoutes.kelolaPengurus,
    AppRoutes.antrianPengurus,
    AppRoutes.rekapPengurus,
    AppRoutes.profilPengurus,
  ];

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      backgroundColor: _pengurus ? Colors.white : null,
      selectedItemColor: AppColors.hijau,
      unselectedItemColor: Colors.black45,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      onTap: (index) => _onTap(context, index),
      items: _pengurus ? _pengurusItems : _wargaItems,
    );
  }

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;

    final routes = _pengurus ? _pengurusRoutes : _wargaRoutes;
    if (index < 0 || index >= routes.length) return;

    Navigator.pushReplacementNamed(context, routes[index]);
  }
}
