import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/widgets/otp_whatsapp_dialog.dart';
import 'package:trim_pbl306/features/auth/presentation/login_warga_screen.dart';
import 'package:trim_pbl306/features/ubs/presentation/rekap_ubs_screen.dart';

class ProfileUbs extends StatefulWidget {
  const ProfileUbs({super.key});

  @override
  State<ProfileUbs> createState() => _ProfileUbsState();
}

class _ProfileUbsState extends State<ProfileUbs> {
  static const Color green = Color(0xFF08785F);
  static const Color background = Color(0xFFF1F0EA);

  String nomorWhatsApp = '-';
  String namaUbs = 'UBS';
  bool punyaWhatsapp = false;

  final TextEditingController _nomorHpController = TextEditingController();
  final FocusNode _nomorHpFocus = FocusNode();
  bool _mengirimOtp = false;
  bool _mengirimTautan = false;

  @override
  void initState() {
    super.initState();
    _muatProfil();
  }

  @override
  void dispose() {
    _nomorHpController.dispose();
    _nomorHpFocus.dispose();
    super.dispose();
  }

  Future<void> _muatProfil() async {
    final res = await ApiClient.profile();
    if (!mounted || !res.isSuccess) return;

    final data = res.data;
    if (data == null) return;

    final nama = data['nama']?.toString().trim() ?? '';
    final user = data['username']?.toString().trim() ?? '';
    final wa = (data['whatsapp'] ?? data['no_hp'])?.toString().trim() ?? '';
    final adaWa = wa.isNotEmpty && wa != '-';

    setState(() {
      if (nama.isNotEmpty) namaUbs = nama;
      punyaWhatsapp = adaWa;
      nomorWhatsApp = adaWa ? wa : (user.isEmpty ? '-' : user);
      _nomorHpController.text = adaWa ? wa : '';
    });
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _verifikasiNomor() async {
    final nomor = _nomorHpController.text.replaceAll(RegExp(r'\D'), '');

    if (nomor.isEmpty) {
      _pesan('Nomor WhatsApp wajib diisi.');
      return;
    }

    setState(() => _mengirimOtp = true);

    try {
      final request = await ApiClient.requestPhoneChange(nomor);
      if (!mounted) return;

      if (!request.isSuccess) {
        _pesan(request.firstError);
        return;
      }

      final devCode = request.body['dev_code']?.toString();
      final kode = await showDialog<String>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.45),
        builder: (_) => OtpWhatsappDialog(
          nomor: nomor,
          devCode: devCode,
          primaryColor: green,
          accentColor: const Color(0xFFB5ED69),
          kirimUlang: () => ApiClient.requestPhoneChange(nomor),
        ),
      );
      if (kode == null || !mounted) return;

      final konfirmasi = await ApiClient.confirmPhoneChange(
        noHp: nomor,
        code: kode,
      );
      if (!mounted) return;

      if (!konfirmasi.isSuccess) {
        _pesan(konfirmasi.firstError);
        return;
      }

      final data = konfirmasi.data;
      final wa = (data?['whatsapp'] ?? data?['no_hp'])?.toString().trim();
      final nomorFinal = (wa == null || wa.isEmpty) ? nomor : wa;

      setState(() {
        punyaWhatsapp = true;
        nomorWhatsApp = nomorFinal;
        _nomorHpController.text = nomorFinal;
      });

      _pesan('Nomor WhatsApp berhasil diverifikasi.');
    } catch (_) {
      _pesan('Tidak bisa terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) setState(() => _mengirimOtp = false);
    }
  }

  Future<void> _kirimTautanReset() async {
    if (!punyaWhatsapp) {
      _pesan('Verifikasi nomor WhatsApp terlebih dahulu.');
      return;
    }

    setState(() => _mengirimTautan = true);

    try {
      final res = await ApiClient.requestPasswordResetLink();
      if (!mounted) return;

      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }

      final devLink = res.body['dev_link']?.toString();

      if (devLink != null && devLink.isNotEmpty) {
        await _tampilkanTautanUji(devLink);
        return;
      }

      _pesan('Tautan reset telah dikirim ke WhatsApp Anda.');
    } catch (_) {
      _pesan('Tidak bisa terhubung ke server. Coba lagi.');
    } finally {
      if (mounted) setState(() => _mengirimTautan = false);
    }
  }

  Future<void> _tampilkanTautanUji(String link) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tautan Reset (Mode Uji)'),
        content: SelectableText(link, style: const TextStyle(fontSize: 12)),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: link));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Salin'),
          ),
          TextButton(
            onPressed: () async {
              final uri = Uri.tryParse(link);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Buka Tautan'),
          ),
        ],
      ),
    );
  }

  void salinNomor() {
    Clipboard.setData(ClipboardData(text: nomorWhatsApp));

    _pesan('Nomor WhatsApp berhasil disalin');
  }

  // Fokuskan input agar pengguna dapat mengganti nomor lalu verifikasi ulang.
  void ubahNomorWhatsApp() {
    _nomorHpController.text = punyaWhatsapp ? nomorWhatsApp : '';
    _nomorHpController.selection = TextSelection.collapsed(
      offset: _nomorHpController.text.length,
    );
    _nomorHpFocus.requestFocus();
  }

  // LOGOUT
  void konfirmasiLogout() {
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
                    const TextSpan(text: 'Sesi akun UBS '),
                    TextSpan(
                      text: namaUbs,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(
                      text: ' akan diakhiri. Anda perlu masuk kembali untuk mengakses rekap bank sampah.',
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
                      onPressed: () async {
                        Navigator.pop(dialogContext);

                        await ApiClient.logout();
                        ApiClient.clearSession();

                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreenWarga(),
                          ),
                          (route) => false,
                        );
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

  Widget card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(14),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFA),
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              headerBankSampah(),
              const SizedBox(height: 12),
              profilPetugas(),
              const SizedBox(height: 14),
              judulSection(Icons.history, 'Pemulihan Sandi Akun UBS'),
              const SizedBox(height: 9),
              cardVerifikasi(),
              const SizedBox(height: 10),
              cardCakupan(),
              const SizedBox(height: 32),
              tombolLogout(),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Dinas Lingkungan Hidup & Kebersihan Kota Batam',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),

      bottomNavigationBar: bottomNavigation(),
    );
  }

  Widget headerBankSampah() {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.recycling, color: Colors.white, size: 29),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bank Sampah',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                'Pusat Logistik | Mitra DLH Batam',
                style: TextStyle(fontSize: 9),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFB5ED69),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Unit Bank\nSampah',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget profilPetugas() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF006B55), Color(0xFF09BA8D)],
        ),
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white24,
            child: ClipOval(
              child: Icon(Icons.person, size: 40, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  namaUbs,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Koordinator Utama Unit Bank Sampah (UBS)',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pusat Pengelolaan & Logistik Batam Kota',
                  style: TextStyle(color: Colors.white70, fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget judulSection(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF57734D), size: 19),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget cardVerifikasi() {
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE3E2DD),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(
                    Icons.message_outlined,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verifikasi No. WhatsApp UBS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Daftarkan nomor WhatsApp penanggung jawab UBS. Jika lupa kata sandi login, tautan verifikasi pemulihan (reset password) akan otomatis dikirimkan ke WhatsApp resmi.',
                        style: TextStyle(fontSize: 10, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Input nomor WhatsApp untuk verifikasi OTP.
          const Text(
            'Nomor WhatsApp',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nomorHpController,
            focusNode: _nomorHpFocus,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
            ],
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: '08xxxxxxxxxx',
              prefixIcon: const Icon(
                Icons.phone_outlined,
                color: green,
                size: 19,
              ),
              filled: true,
              fillColor: const Color(0xFFF0F1E9),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCDD5BD)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCDD5BD)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: green, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _mengirimOtp ? null : _verifikasiNomor,
              icon: _mengirimOtp
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
              label: Text(
                _mengirimOtp
                    ? 'Mengirim OTP...'
                    : punyaWhatsapp
                    ? 'Perbarui & Verifikasi Nomor'
                    : 'Verifikasi Nomor',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kode OTP dikirim ke nomor ini melalui WhatsApp.',
            style: TextStyle(fontSize: 9.5, color: Color(0xFF55705F)),
          ),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                punyaWhatsapp ? 'Nomor WhatsApp Pendaftar' : 'Username Akun',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                punyaWhatsapp ? 'Aktif & Terverifikasi' : 'Akun UBS',
                style: const TextStyle(
                  color: Color(0xFF668A36),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // NOMOR WHATSAPP DAN TOMBOL UBAH
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F1E9),
              border: Border.all(color: const Color(0xFFCDD5BD)),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.contact_phone_outlined,
                  color: Color(0xFF648657),
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: salinNomor,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        nomorWhatsApp,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ),
                if (punyaWhatsapp)
                  TextButton(
                    onPressed: ubahNomorWhatsApp,
                    style: TextButton.styleFrom(
                      foregroundColor: green,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Ubah',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: Color(0xFF668A36),
                size: 18,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Tautan pemulihan & kode verifikasi dikirim langsung oleh bot resmi.',
                  style: TextStyle(fontSize: 10, height: 1.3),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          const Text(
            'Minta Tautan Reset Sekarang',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          const Text(
            'Tekan tombol di bawah untuk mengirim tautan atur ulang sandi ke nomor WhatsApp yang sudah terverifikasi.',
            style: TextStyle(fontSize: 10, height: 1.3),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _mengirimTautan ? null : _kirimTautanReset,
              icon: _mengirimTautan
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.link, size: 18, color: Colors.white),
              label: Text(
                _mengirimTautan
                    ? 'Mengirim tautan...'
                    : 'Kirim Tautan Reset Password via WhatsApp',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget cardCakupan() {
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.settings_outlined, color: Color(0xFF77956A), size: 19),
              SizedBox(width: 7),
              Text(
                'IDENTITAS UNIT & STATUS AKUN',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          infoCakupan(
            Icons.storefront,
            const Color(0xFF3FC5A3),
            'UNIT BANK SAMPAH',
            namaUbs,
          ),
          const SizedBox(height: 12),
          infoCakupan(
            Icons.verified_user_outlined,
            const Color(0xFFFFB83F),
            'STATUS NOMOR WHATSAPP',
            punyaWhatsapp ? 'Terverifikasi' : 'Belum terverifikasi',
          ),
        ],
      ),
    );
  }

  Widget infoCakupan(
    IconData icon,
    Color color,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget tombolLogout() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: konfirmasiLogout,
        icon: const Icon(Icons.logout, color: Colors.red, size: 20),
        label: const Text(
          'Keluar Akun Petugas UBS',
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFFBFA),
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }

  Widget bottomNavigation() {
    return BottomNavigationBar(
      currentIndex: 1,
      type: BottomNavigationBarType.fixed,
      backgroundColor: const Color(0xFFF8FCFA),
      selectedItemColor: const Color(0xFF0F6E56),
      unselectedItemColor: Colors.black45,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      elevation: 8,
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const RekapUbsScreen()),
          );
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long_outlined),
          activeIcon: Icon(Icons.receipt_long),
          label: 'Rekap',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'UBS',
        ),
      ],
    );
  }

  Widget navigationItem(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: green, size: 27),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: green,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

