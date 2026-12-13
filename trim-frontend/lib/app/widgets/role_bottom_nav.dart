import 'package:flutter/material.dart';
import 'package:trim_pbl306/app/theme/app_colors.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_antrian_pengumuman_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/kelola_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/profil_pengurus_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/rekap_gabungan_screen.dart';
import 'package:trim_pbl306/features/pengurus/presentation/verifikasi_warga_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/beranda_warga_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/dompet_warga_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/profil_warga_screen.dart';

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

    final Widget? tujuan = _pengurus
        ? switch (index) {
            0 => const VerifikasiWargaScreen(),
            1 => const KelolaGabunganScreen(),
            2 => const KelolaAntrianPengumumanScreen(),
            3 => const RekapGabunganScreen(),
            4 => const ProfilPengurusScreen(),
            _ => null,
          }
        : switch (index) {
            0 => const BerandaWargaScreen(),
            1 => const DompetPage(),
            2 => const ProfilWargaScreen(),
            _ => null,
          };

    if (tujuan == null) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => tujuan),
    );
  }
}
