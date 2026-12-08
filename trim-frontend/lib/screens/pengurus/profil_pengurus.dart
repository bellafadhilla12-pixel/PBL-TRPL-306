import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_client.dart';
import '../../widgets/otp_whatsapp_dialog.dart';
import 'rekap_gabungan_screen.dart';
import 'kelola_gabungan_screen.dart';
import 'login_pengurus_screen.dart';
import 'verifikasi_warga_screen.dart';
import 'kelola_antrian_pengumuman_screen.dart';

class ProfilPengurusScreen extends StatefulWidget {
  const ProfilPengurusScreen({super.key});

  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color mint = Color(0xFF59C8A8);
  static const Color lime = Color(0xFFB7E868);
  static const Color background = Color(0xFFEFEDE3);
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color greyTile = Color(0xFFE3E1DA);
  static const Color greyText = Color(0xFF7A7870);
  static const Color merah = Color(0xFFE8412F);
  static const Color orange = Color(0xFFFFCA72);

  @override
  State<ProfilPengurusScreen> createState() => _ProfilPengurusScreenState();
}

class _ProfilPengurusScreenState extends State<ProfilPengurusScreen> {
  static const Color darkGreen = ProfilPengurusScreen.darkGreen;
  static const Color lime = ProfilPengurusScreen.lime;
  static const Color background = ProfilPengurusScreen.background;
  static const Color cardWhite = ProfilPengurusScreen.cardWhite;
  static const Color greyTile = ProfilPengurusScreen.greyTile;
  static const Color greyText = ProfilPengurusScreen.greyText;
  static const Color merah = ProfilPengurusScreen.merah;

  final ValueNotifier<String> _nomorWa = ValueNotifier<String>('-');

  final TextEditingController _nomorHpController = TextEditingController();
  final FocusNode _nomorHpFocus = FocusNode();

  String _nama = 'Pengurus';
  String? _whatsapp;
  bool _mengirimOtp = false;
  bool _mengirimTautan = false;

  int _wargaTerverifikasi = 0;
  int _wargaTotal = 0;
  double _tonaseMasuk = 0;
  int _kasKeluar = 0;
  int _jenisPilah = 0;
  DateTime? _jadwalBerikutnya;
  String? _jadwalMulai;
  String? _jadwalSelesai;

  @override
  void initState() {
    super.initState();
    _muatProfil();
    _muatKinerja();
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
    final username = data['username']?.toString().trim() ?? '';
    final wa = (data['whatsapp'] ?? data['no_hp'])?.toString().trim() ?? '';
    final adaWa = wa.isNotEmpty && wa != '-';

    setState(() {
      if (nama.isNotEmpty) _nama = nama;
      _whatsapp = adaWa ? wa : null;
      _nomorWa.value = adaWa ? wa : (username.isEmpty ? '-' : username);
      _nomorHpController.text = adaWa ? wa : '';
    });
  }

  Future<void> _muatKinerja() async {
    try {
      final hasil = await Future.wait([
        ApiClient.rekapGabungan(),
        ApiClient.jadwal(jenis: 'timbangan', upcoming: true),
        ApiClient.daftarVerifikasi(status: 'semua'),
      ]);
      if (!mounted) return;

      final rekap = hasil[0];
      if (rekap.isSuccess) {
        final sampah = rekap.data?['sampah'];
        final kas = rekap.data?['kas'];
        final items = sampah is Map ? sampah['items'] : null;

        setState(() {
          _tonaseMasuk = sampah is Map
              ? (sampah['total_berat_kg'] as num?)?.toDouble() ?? 0
              : 0;
          _kasKeluar = kas is Map
              ? (kas['pengeluaran'] as num?)?.toInt() ?? 0
              : 0;
          _jenisPilah = items is List ? items.length : 0;
        });
      }

      final jadwal = hasil[1];
      if (jadwal.isSuccess && jadwal.dataList.isNotEmpty) {
        final item = jadwal.dataList.first;
        setState(() {
          _jadwalBerikutnya = DateTime.tryParse(
            item['tanggal']?.toString() ?? '',
          );
          _jadwalMulai = _jam(item['mulai']);
          _jadwalSelesai = _jam(item['selesai']);
        });
      }

      final verifikasi = hasil[2];
      if (verifikasi.isSuccess) {
        final items = verifikasi.dataList;
        setState(() {
          _wargaTotal = items.length;
          _wargaTerverifikasi = items
              .where(
                (w) => w['status_verifikasi']?.toString() == 'terverifikasi',
              )
              .length;
        });
      }
    } catch (_) {
      // Biarkan nilai nol bila server tidak dapat dihubungi.
    }
  }

  String? _jam(dynamic value) {
    final teks = value?.toString().trim() ?? '';
    if (teks.isEmpty) return null;
    return teks.length >= 5 ? teks.substring(0, 5) : teks;
  }

  String _angka(num value, {int desimal = 0}) {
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

  String _formatRupiah(num value) => 'Rp ${_angka(value)}';

  String _formatTanggal(DateTime? tanggal) {
    if (tanggal == null) return '-';

    const namaHari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const namaBulan = [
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

    return '${namaHari[tanggal.weekday - 1]}, ${tanggal.day} '
        '${namaBulan[tanggal.month - 1]} ${tanggal.year}';
  }

  String get _inisial {
    final bagian = _nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return 'P';
    if (bagian.length == 1) {
      final kata = bagian.first;
      return (kata.length >= 2 ? kata.substring(0, 2) : kata).toUpperCase();
    }
    return '${bagian.first[0]}${bagian[1][0]}'.toUpperCase();
  }

  List<BoxShadow> _shadow([double alpha = 0.12]) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: alpha),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  // ====== VERIFIKASI / UBAH NOMOR WHATSAPP ======
  void _ubahNomor() {
    _nomorHpController.text = _whatsapp ?? '';
    _nomorHpController.selection = TextSelection.collapsed(
      offset: _nomorHpController.text.length,
    );
    _nomorHpFocus.requestFocus();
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
          primaryColor: darkGreen,
          accentColor: ProfilPengurusScreen.mint,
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
        _whatsapp = nomorFinal;
        _nomorWa.value = nomorFinal;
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
    if (_whatsapp == null) {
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

  // ====== LOGOUT ======
  Future<void> _keluar(BuildContext context) async {
    await ApiClient.logout();
    ApiClient.clearSession();

    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreenPengurus()),
      (route) => false,
    );
  }

  void _konfirmasiLogout(BuildContext context) {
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
              // Ikon logout dalam lingkaran pink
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

              // Teks dengan nama dicetak tebal
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                  children: [
                    const TextSpan(text: 'Sesi akun pengurus '),
                    TextSpan(
                      text: _nama,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(
                      text: ' akan diakhiri. Anda perlu masuk kembali untuk mengelola bank sampah.',
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),

              Row(
                children: [
                  // Tombol Tidak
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

                  // Tombol Ya
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(dialogContext);

                        // TODO: Tambahkan proses sign out Firebase di sini bila sudah dipakai.

                        _keluar(context);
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
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _topBar(),
              const SizedBox(height: 16),
              _profileCard(),
              const SizedBox(height: 20),
              _judulSection(Icons.history, 'Pemulihan Sandi Pengurus'),
              const SizedBox(height: 10),
              _pemulihanCard(context),
              const SizedBox(height: 20),
              _kinerjaHeader(),
              const SizedBox(height: 10),
              _kinerjaRow(),
              const SizedBox(height: 20),
              _judulSection(Icons.blur_on, 'Posko Penimbangan'),
              const SizedBox(height: 10),
              _poskoCard(),
              const SizedBox(height: 24),
              _logoutButton(context),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomNav(context),
    );
  }

  // ====== TOP BAR ======
  Widget _topBar() => Row(
    children: [
      Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: darkGreen,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _shadow(0.2),
        ),
        child: const Icon(Icons.recycling, color: Colors.white, size: 30),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bank Sampah',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Plamo Garden',
              style: TextStyle(fontSize: 11, color: Colors.black87),
            ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: lime,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _shadow(0.15),
        ),
        child: const Text(
          'Pengurus RW 08',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    ],
  );

  // ====== KARTU PROFIL ======
  Widget _profileCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F8F6E), Color(0xFF0F6E56)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: _shadow(0.18),
    ),
    child: Row(
      children: [
        Container(
          width: 74,
          height: 74,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFF8FE0C4),
            shape: BoxShape.circle,
          ),
          // Ganti dengan foto: ClipOval(child: Image.asset('assets/images/pengurus.png', fit: BoxFit.cover))
          child: Text(
            _inisial,
            style: const TextStyle(
              color: darkGreen,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _nama,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Pengurus Bank Sampah',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              const Text(
                'Bank Sampah Plamo Garden Batam',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ====== JUDUL SECTION ======
  Widget _judulSection(IconData icon, String teks) => Row(
    children: [
      Icon(icon, color: darkGreen, size: 24),
      const SizedBox(width: 10),
      Text(
        teks,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ],
  );

  // ====== PEMULIHAN SANDI ======
  Widget _pemulihanCard(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(20),
      boxShadow: _shadow(0.10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kotak info
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: greyTile,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _shadow(0.12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: darkGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.chat_outlined,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verifikasi NO. WhatsApp Pengurus',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Daftarkan nomor WhatsApp aktif Anda. Jika lupa kata '
                      'sandi login, tautan verifikasi pemulihan (reset '
                      'password) akan otomatis dikirimkan ke WhatsApp resmi.',
                      style: TextStyle(fontSize: 11.5, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Input nomor WhatsApp untuk verifikasi OTP.
        const Text(
          'Nomor WhatsApp',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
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
          decoration: InputDecoration(
            hintText: '08xxxxxxxxxx',
            prefixIcon: const Icon(
              Icons.phone_outlined,
              color: darkGreen,
              size: 22,
            ),
            filled: true,
            fillColor: greyTile,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: darkGreen, width: 1.4),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _mengirimOtp ? null : _verifikasiNomor,
            icon: _mengirimOtp
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.verified_outlined, size: 18),
            label: Text(
              _mengirimOtp
                  ? 'Mengirim OTP...'
                  : _whatsapp == null
                  ? 'Verifikasi Nomor'
                  : 'Perbarui & Verifikasi Nomor',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkGreen,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Kode OTP akan dikirim ke nomor ini melalui WhatsApp.',
          style: TextStyle(fontSize: 10, color: greyText),
        ),
        const SizedBox(height: 14),

        // Label nomor
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _whatsapp != null ? 'Nomor WhatsApp Terdaftar' : 'Username Akun',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Text(
              _whatsapp != null ? 'Aktif & Terverifikasi' : 'Akun Pengurus',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Tile nomor
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: greyTile,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _shadow(0.12),
          ),
          child: Row(
            children: [
              const Icon(Icons.contacts_outlined, color: darkGreen, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: _nomorWa,
                  builder: (context, nomor, child) => Text(
                    nomor,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              if (_whatsapp != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _ubahNomor,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Ubah',
                      style: TextStyle(
                        color: darkGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, size: 16, color: greyText),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tautan pemulihan & kode verifikasi dikirim langsung oleh '
                  'bot resmi',
                  style: TextStyle(fontSize: 10, color: Colors.black87),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Divider(color: Colors.black.withValues(alpha: 0.12), height: 1),
        const SizedBox(height: 12),

        const Text(
          'Minta Tautan Reset Sekarang',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tekan tombol di bawah untuk mengirim tautan atur ulang sandi\n'
          'ke nomor WhatsApp yang sudah terverifikasi.',
          style: TextStyle(fontSize: 10.5, color: Colors.black87),
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _mengirimTautan ? null : _kirimTautanReset,
            icon: _mengirimTautan
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.link, size: 20),
            label: Text(
              _mengirimTautan
                  ? 'Mengirim tautan...'
                  : 'Kirim Tautan Reset Password Ke WhatsApp',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkGreen,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  // ====== KINERJA POSKO ======
  Widget _kinerjaHeader() => Row(
    children: [
      const Icon(Icons.bar_chart, color: Colors.black87, size: 26),
      const SizedBox(width: 10),
      const Expanded(
        child: Text(
          'Kinerja Posko',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      Text(
        _formatTanggal(DateTime.now()),
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          color: darkGreen,
        ),
      ),
    ],
  );

  Widget _kinerjaRow() => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _KinerjaCard(
            icon: Icons.groups,
            iconBg: Colors.transparent,
            iconColor: Colors.black87,
            nilai: '$_wargaTerverifikasi',
            nilaiColor: Colors.black,
            label: 'Warga Terverifikasi',
            sub: 'dari $_wargaTotal Warga',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KinerjaCard(
            icon: Icons.balance,
            iconBg: const Color(0xFF59C8A8),
            iconColor: darkGreen,
            nilai:
                '${_angka(_tonaseMasuk, desimal: _tonaseMasuk % 1 == 0 ? 0 : 1)} kg',
            nilaiColor: darkGreen,
            label: 'Tonase Masuk',
            sub: '$_jenisPilah Jenis Pilah',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _KinerjaCard(
            icon: Icons.payments_outlined,
            iconBg: const Color(0xFFFFCA72),
            iconColor: const Color(0xFF8B6508),
            nilai: _formatRupiah(_kasKeluar),
            nilaiColor: Colors.black,
            label: 'Kas Keluar',
            sub: 'Bulan Ini',
          ),
        ),
      ],
    ),
  );

  // ====== JADWAL PENIMBANGAN BERIKUTNYA ======
  Widget _poskoCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(18),
      boxShadow: _shadow(0.10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: greyTile,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _shadow(0.12),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                color: greyText,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jadwal Penimbangan Berikutnya',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _jadwalBerikutnya == null
                        ? 'Belum ada jadwal'
                        : _formatTanggal(_jadwalBerikutnya),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _jadwalBerikutnya == null
                        ? 'Jadwal akan tampil setelah diterbitkan pengurus'
                        : '${_jadwalMulai ?? '-'} - ${_jadwalSelesai ?? '-'} WIB',
                    style: const TextStyle(fontSize: 10.5, color: greyText),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.schedule, size: 20, color: darkGreen),
            const SizedBox(width: 8),
            const Text(
              'Jadwal Operasional:',
              style: TextStyle(fontSize: 11.5, color: Colors.black87),
            ),
            const Spacer(),
            Text(
              _jadwalBerikutnya == null
                  ? '-'
                  : '${_jadwalMulai ?? '-'} - ${_jadwalSelesai ?? '-'} WIB',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  // ====== TOMBOL KELUAR ======
  Widget _logoutButton(BuildContext context) => Material(
    color: cardWhite,
    elevation: 3,
    shadowColor: Colors.black.withValues(alpha: 0.25),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _konfirmasiLogout(context),
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, color: merah, size: 28),
            SizedBox(width: 10),
            Text(
              'Keluar Akun Pengurus',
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

  // ====== BOTTOM NAV ======
  Widget _bottomNav(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: 4,
      selectedItemColor: darkGreen,
      unselectedItemColor: Colors.black45,
      selectedFontSize: 9.5,
      unselectedFontSize: 9.5,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      onTap: (index) {
        if (index == 4) return;

        late final Widget tujuan;
        switch (index) {
          case 0:
            tujuan = const VerifikasiWargaScreen();
            break;
          case 1:
            tujuan = const KelolaGabunganScreen();
            break;
          case 2:
            tujuan = const KelolaAntrianPengumumanScreen();
            break;
          default:
            tujuan = const RekapGabunganScreen();
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => tujuan),
        );
      },
      items: const [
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
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Rekap'),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Pengurus',
        ),
      ],
    );
  }
}

// ====== KARTU KINERJA ======
class _KinerjaCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String nilai;
  final Color nilaiColor;
  final String label;
  final String sub;

  const _KinerjaCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.nilai,
    required this.nilaiColor,
    required this.label,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ProfilPengurusScreen.cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              nilai,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: nilaiColor,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            sub,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
