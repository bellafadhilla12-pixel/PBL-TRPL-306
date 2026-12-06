import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_client.dart';
import '../../services/profile_store.dart';
import 'login_warga_screen.dart';
import 'dompet_warga.dart' show DompetPage;
import 'beranda_warga_screen.dart';

class ProfilWargaScreen extends StatefulWidget {
  const ProfilWargaScreen({super.key});

  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color mint = Color(0xFF59C8A8);
  static const Color orange = Color(0xFFFFCA72);
  static const Color orangeDark = Color(0xFFEF9F27);
  static const Color background = Color(0xFFEFEDE3);
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color greyTile = Color(0xFFE3E1DA);
  static const Color greyText = Color(0xFF7A7870);
  static const Color merah = Color(0xFFE8412F);

  @override
  State<ProfilWargaScreen> createState() => _ProfilWargaScreenState();
}

class _ProfilWargaScreenState extends State<ProfilWargaScreen> {
  static const Color darkGreen = ProfilWargaScreen.darkGreen;
  static const Color mint = ProfilWargaScreen.mint;
  static const Color orange = ProfilWargaScreen.orange;
  static const Color orangeDark = ProfilWargaScreen.orangeDark;
  static const Color background = ProfilWargaScreen.background;
  static const Color cardWhite = ProfilWargaScreen.cardWhite;
  static const Color greyTile = ProfilWargaScreen.greyTile;
  static const Color greyText = ProfilWargaScreen.greyText;
  static const Color merah = ProfilWargaScreen.merah;

  @override
  void initState() {
    super.initState();
    ProfileStore.load();
  }

  List<BoxShadow> _shadow([double alpha = 0.12]) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: alpha),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  Future<void> _gantiNomor(ProfilWarga profil) async {
    String? errorAwal;
    String? nomorBaru;

    while (true) {
      if (!mounted) return;

      nomorBaru = await showDialog<String>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.45),
        builder: (_) => _GantiNomorDialog(
          nomorAwal: profil.noHp,
          errorAwal: errorAwal,
        ),
      );
      if (nomorBaru == null || !mounted) return;

      final normal = ProfileStore.normalisasiNomor(nomorBaru);
      if (normal == ProfileStore.normalisasiNomor(profil.noHp)) {
        errorAwal = 'Nomor baru sama dengan nomor saat ini.';
        continue;
      }

      late final ApiResponse request;
      try {
        request = await ApiClient.requestPhoneChange(normal);
      } catch (_) {
        errorAwal = 'Tidak bisa terhubung ke server. Coba lagi.';
        continue;
      }
      if (!mounted) return;
      if (!request.isSuccess) {
        errorAwal = request.firstError;
        continue;
      }

      final devCode = request.body['dev_code']?.toString();
      final kode = await showDialog<String>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.45),
        builder: (_) => _OtpDialog(nomor: normal, devCode: devCode),
      );
      if (kode == null || !mounted) return;

      late final ApiResponse konfirmasi;
      try {
        konfirmasi = await ApiClient.confirmPhoneChange(
          noHp: normal,
          code: kode,
        );
      } catch (_) {
        _pesan('Tidak bisa terhubung ke server. Coba lagi.');
        return;
      }
      if (!mounted) return;

      if (!konfirmasi.isSuccess) {
        _pesan(konfirmasi.firstError);
        return;
      }

      await ProfileStore.refresh();
      if (!mounted) return;
      _pesan('Nomor WhatsApp berhasil diperbarui.');
      return;
    }
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _keluar(ProfilWarga profil) async {
    try {
      await ApiClient.logout();
    } catch (_) {
      // Tetap keluar secara lokal bila server tidak terjangkau.
    }

    ProfileStore.clear();
    ApiClient.clearSession();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreenWarga()),
      (route) => false,
    );
  }

  void _konfirmasiLogout(ProfilWarga profil) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFFFFFBFA),
        insetPadding: const EdgeInsets.symmetric(horizontal: 30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9A9A3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFE53935),
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Apakah Anda yakin ingin keluar?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                  children: [
                    const TextSpan(text: 'Sesi akun nasabah '),
                    TextSpan(
                      text: profil.nama,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(
                      text:
                          ' akan diakhiri. Anda perlu masuk kembali untuk mengakses beranda dan dompet.',
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE0E0E0),
                        foregroundColor: Colors.black,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Tidak',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 50),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        _keluar(profil);
                      },
                      icon: const Icon(Icons.check, size: 14),
                      label: const Text(
                        'Ya',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF04B42),
                        foregroundColor: Colors.white,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: ValueListenableBuilder<ProfilWarga?>(
          valueListenable: ProfileStore.profile,
          builder: (context, profil, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: ProfileStore.loading,
              builder: (context, loading, _) {
                if (profil == null) {
                  return loading ? _loadingView() : _errorView();
                }

                return RefreshIndicator(
                  color: darkGreen,
                  onRefresh: ProfileStore.refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      children: [
                        _profileCard(profil),
                        const SizedBox(height: 20),
                        _aksesCard(profil),
                        const SizedBox(height: 20),
                        _domisiliCard(profil),
                        const SizedBox(height: 20),
                        _logoutButton(profil),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar: _bottomNav(context),
    );
  }

  Widget _loadingView() => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(color: darkGreen),
        SizedBox(height: 14),
        Text('Memuat profil warga...'),
      ],
    ),
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 52, color: greyText),
          const SizedBox(height: 14),
          ValueListenableBuilder<String?>(
            valueListenable: ProfileStore.error,
            builder: (_, error, _) => Text(
              error ?? 'Profil belum dapat dimuat.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: greyText),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: ProfileStore.refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkGreen,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );

  // ====== KARTU PROFIL (GRADASI HIJAU) ======
  Widget _profileCard(ProfilWarga profil) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1ED3A3), Color(0xFF0F6E56)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: _shadow(0.18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFF8FE0C4),
                shape: BoxShape.circle,
              ),
              child: Text(
                profil.inisial,
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          profil.nama,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: orangeDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Nasabah',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(255, 0, 0, 0),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    profil.rtRw,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Nasabah ${profil.statusLabel} ${profil.rtRw}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: orangeDark,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.stars, size: 13, color: Colors.black87),
                const SizedBox(width: 5),
                Text(
                  profil.terverifikasi
                      ? 'Warga Terverifikasi'
                      : 'Menunggu Verifikasi Pengurus',
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Divider(color: Colors.white.withValues(alpha: 0.35), height: 1),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'Total Setoran',
                value: '${profil.totalSetoran}x',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'Lama Gabung',
                value: profil.lamaGabungLabel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'Status Verif',
                value: profil.terverifikasi
                    ? 'Sah'
                    : (profil.statusVerifikasi == 'ditolak'
                          ? 'Ditolak'
                          : 'Menunggu'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _sectionHeader({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 17, color: darkGreen),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 10.5, color: Colors.black87),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 8), trailing],
    ],
  );

  Widget _whiteCard({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(20),
      boxShadow: _shadow(0.10),
    ),
    child: child,
  );

  // ====== AKSES LOGIN & KEAMANAN ======
  Widget _aksesCard(ProfilWarga profil) => _whiteCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          icon: Icons.shield_outlined,
          iconBg: orange,
          title: 'Akses Login & Keamanan',
          subtitle: 'Kredensial akun nasabah warga',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: mint.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 11, color: darkGreen),
                SizedBox(width: 4),
                Text(
                  'Aman',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: greyTile,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _shadow(0.12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: mint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.phone, color: Colors.black87),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Flexible(
                              child: Text(
                                'Nomor WhatsApp Utama',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: mint,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'OTP',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: darkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profil.nomorFormatted,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _gantiNomor(profil),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      elevation: 1,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Ganti',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.only(left: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: darkGreen,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Terverifikasi untuk Login Instan & Pemberitahuan Timbangan',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: greyTile,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _shadow(0.12),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: mint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.devices, color: Colors.black87),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sesi Login Aktif',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: greyText,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Perangkat ini terhubung ke server TRIM',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: mint,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _shadow(0.12),
                ),
                child: const Text(
                  'Perangkat Ini',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
    ),
  );

  // ====== DATA DOMISILI & WARGA ======
  Widget _domisiliCard(ProfilWarga profil) => _whiteCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          icon: Icons.location_on,
          iconBg: mint,
          title: 'Data Domisili & Warga',
          subtitle: 'Sesuai catatan RT/RW Plamo Garden',
        ),
        const SizedBox(height: 14),
        _infoTile(
          icon: Icons.home,
          label: 'Blok & Nomor Rumah',
          value: profil.blokNomor,
        ),
        const SizedBox(height: 10),
        _infoTile(
          icon: Icons.groups,
          label: 'Rukun Tetangga & Rukun Warga',
          value: profil.rtRw,
          sub: profil.alamat,
        ),
        const SizedBox(height: 10),
        _infoTile(
          icon: Icons.map_outlined,
          label: 'Kelurahan & Kecamatan',
          value: profil.kelurahan == null
              ? 'Belum diisi'
              : 'Kel. ${profil.kelurahan}',
          sub: [
            if (profil.kecamatan != null) 'Kecamatan ${profil.kecamatan}',
            if (profil.kota != null) profil.kota,
          ].join(', '),
        ),
        const SizedBox(height: 10),
        _infoTile(
          icon: Icons.holiday_village_outlined,
          label: 'Status Tempat Tinggal',
          value: profil.statusTempatTinggal ?? 'Belum diisi',
          sub: [
            if (profil.keteranganTempatTinggal != null)
              profil.keteranganTempatTinggal!,
            if (profil.detailTempatTinggal != null) profil.detailTempatTinggal!,
          ].join(' · '),
        ),
      ],
    ),
  );

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    String? sub,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: greyTile,
      borderRadius: BorderRadius.circular(14),
      boxShadow: _shadow(0.12),
    ),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Colors.black87),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: greyText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (sub != null && sub.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: greyText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _logoutButton(ProfilWarga profil) => Material(
    color: cardWhite,
    elevation: 3,
    shadowColor: Colors.black.withValues(alpha: 0.25),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _konfirmasiLogout(profil),
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, color: merah, size: 28),
            SizedBox(width: 10),
            Text(
              'Keluar Akun Nasabah',
              style: TextStyle(
                color: merah,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _bottomNav(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 2,
      selectedItemColor: const Color(0xFF0F6E56),
      unselectedItemColor: Colors.black45,
      type: BottomNavigationBarType.fixed,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const BerandaWargaScreen()),
          );
        } else if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DompetPage()),
          );
        }
      },
      items: const [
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
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: ProfilWargaScreen.orange,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B6508),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog input nomor baru. Mengembalikan nomor mentah yang sudah
/// divalidasi; penyimpanan tetap menunggu OTP dari server.
class _GantiNomorDialog extends StatefulWidget {
  final String nomorAwal;
  final String? errorAwal;
  const _GantiNomorDialog({required this.nomorAwal, this.errorAwal});

  @override
  State<_GantiNomorDialog> createState() => _GantiNomorDialogState();
}

class _GantiNomorDialogState extends State<_GantiNomorDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.errorAwal;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final digits = _controller.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      setState(() => _error = 'Nomor WhatsApp wajib diisi');
      return;
    }
    if (!ProfileStore.nomorValid(digits)) {
      setState(() => _error = 'Nomor harus diawali 08 dan 10–13 digit');
      return;
    }

    Navigator.pop(context, digits);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFFFFBFA),
      insetPadding: const EdgeInsets.symmetric(horizontal: 30),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: ProfilWargaScreen.mint.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.phone_iphone,
                  color: ProfilWargaScreen.darkGreen,
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Ganti Nomor WhatsApp',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                  children: [
                    const TextSpan(text: 'Nomor saat ini: '),
                    TextSpan(
                      text: widget.nomorAwal,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(
                      text:
                          '\nMasukkan nomor baru. Kode OTP akan diminta untuk verifikasi.',
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(15),
                ],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _simpan(),
                style: const TextStyle(fontSize: 14, letterSpacing: 0.5),
                decoration: InputDecoration(
                  hintText: 'Contoh: 081234567890',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: ProfilWargaScreen.greyText,
                  ),
                  errorText: _error,
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: ProfilWargaScreen.darkGreen,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: ProfilWargaScreen.greyTile,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: ProfilWargaScreen.darkGreen,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: ProfilWargaScreen.merah,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: ProfilWargaScreen.merah,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE0E0E0),
                        foregroundColor: Colors.black,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _simpan,
                      icon: const Icon(Icons.send, size: 14),
                      label: const Text(
                        'Kirim OTP',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ProfilWargaScreen.darkGreen,
                        foregroundColor: Colors.white,
                        elevation: 3,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog verifikasi OTP 6 digit.
class _OtpDialog extends StatefulWidget {
  final String nomor;
  final String? devCode;
  const _OtpDialog({required this.nomor, this.devCode});

  @override
  State<_OtpDialog> createState() => _OtpDialogState();
}

class _OtpDialogState extends State<_OtpDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;
  String? _devCode;
  Timer? _timer;
  int _cooldown = 0;
  bool _mengirimUlang = false;

  @override
  void initState() {
    super.initState();
    _devCode = widget.devCode;
    if (_devCode != null) {
      _controller.text = _devCode!;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _mulaiCooldown() {
    _timer?.cancel();
    _cooldown = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cooldown--;
        if (_cooldown <= 0) timer.cancel();
      });
    });
  }

  Future<void> _kirimUlang() async {
    if (_cooldown > 0 || _mengirimUlang) return;

    setState(() {
      _mengirimUlang = true;
      _error = null;
    });

    try {
      final res = await ApiClient.requestPhoneChange(widget.nomor);
      if (!mounted) return;

      if (!res.isSuccess) {
        setState(() => _error = res.firstError);
        return;
      }

      final devCode = res.body['dev_code']?.toString();
      setState(() {
        _devCode = devCode;
        if (devCode != null) _controller.text = devCode;
      });
      _mulaiCooldown();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _mengirimUlang = false);
    }
  }

  void _verifikasi() {
    final kode = _controller.text.trim();
    if (kode.length != 6) {
      setState(() => _error = 'Kode OTP harus 6 digit');
      return;
    }
    Navigator.pop(context, kode);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFFFFBFA),
      insetPadding: const EdgeInsets.symmetric(horizontal: 30),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: ProfilWargaScreen.mint.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: ProfilWargaScreen.darkGreen,
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Verifikasi Kode OTP',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'Masukkan 6 digit kode untuk nomor ${widget.nomor}.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: Colors.black87),
              ),
              if (_devCode != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ProfilWargaScreen.orange.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Mode demo: kode OTP $_devCode',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _verifikasi(),
                style: const TextStyle(
                  fontSize: 22,
                  letterSpacing: 8,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '000000',
                  errorText: _error,
                  filled: true,
                  fillColor: ProfilWargaScreen.greyTile,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed:
                    _cooldown > 0 || _mengirimUlang ? null : _kirimUlang,
                child: Text(
                  _mengirimUlang
                      ? 'Mengirim ulang...'
                      : _cooldown > 0
                          ? 'Kirim ulang dalam $_cooldown dtk'
                          : 'Kirim Ulang OTP',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE0E0E0),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _verifikasi,
                      icon: const Icon(Icons.check, size: 15),
                      label: const Text('Simpan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ProfilWargaScreen.darkGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
