import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/stores/profile_store.dart';
import 'package:trim_pbl306/features/warga/presentation/beranda_warga_screen.dart';

class WhatsAppGatePage extends StatefulWidget {
  const WhatsAppGatePage({super.key});

  @override
  State<WhatsAppGatePage> createState() => _WhatsAppGatePageState();
}

class _WhatsAppGatePageState extends State<WhatsAppGatePage> {
  bool _whatsappOpened = false;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _muatProfil();
  }

  Future<void> _muatProfil() async {
    await ProfileStore.load();
    if (mounted) setState(() {});
  }

  String? get _groupLink => ProfileStore.value?.whatsappGroupLink;

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // =====================================================
  // BUKA GRUP WHATSAPP
  // =====================================================

  Future<void> _openWhatsAppGroup() async {
    var link = _groupLink;

    // Profil mungkin belum selesai dimuat saat tombol ditekan.
    if (link == null || link.trim().isEmpty) {
      await ProfileStore.refresh();
      link = _groupLink;
    }

    if (!mounted) return;

    if (link == null || link.trim().isEmpty) {
      _pesan('Link grup WhatsApp belum dikonfigurasi pengurus.');
      return;
    }

    final uri = Uri.tryParse(link.trim());
    if (uri == null) {
      _pesan('Link grup WhatsApp tidak valid. Hubungi pengurus.');
      return;
    }

    bool berhasil;
    try {
      berhasil = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      berhasil = false;
    }

    if (!mounted) return;

    if (!berhasil) {
      _pesan(
        'Tidak dapat membuka grup WhatsApp. '
        'Pastikan aplikasi WhatsApp terpasang.',
      );
      return;
    }

    // Saat aplikasi kembali dari WhatsApp, tampilkan status lanjutan.
    setState(() => _whatsappOpened = true);
  }

  // =====================================================
  // KONFIRMASI SUDAH BERGABUNG
  // =====================================================

  Future<void> _konfirmasiBergabung() async {
    if (_joining) return;

    setState(() => _joining = true);

    try {
      final res = await ApiClient.joinWhatsappGroup();
      if (!mounted) return;

      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }

      await ProfileStore.refresh();
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const BerandaWargaScreen()),
      );
    } catch (_) {
      if (mounted) {
        _pesan('Tidak bisa terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F6EF),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      _buildPortalBadge(),
                      const SizedBox(height: 18),
                      const Text(
                        'Selamat Datang di Posko\nPlamo Garden',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Silahkan masuk menggunakan akun warga yang telah\n'
                        'terverifikasi oleh pengurus RW untuk menabung dan\n'
                        'memilah sampah.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildStatusCard(),
                      const SizedBox(height: 35),
                      _buildWhatsAppButton(),
                      if (_groupLink == null) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Link grup belum dikonfigurasi pengurus.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                      if (_whatsappOpened) ...[
                        const SizedBox(height: 16),
                        _buildContinueButton(),
                      ],
                      const SizedBox(height: 26),
                      _buildRequirementCard(),
                      const SizedBox(height: 75),
                      const Text(
                        'seksi Lingkungan Hidup | Pengurus RW 08 Plamo Garden',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black45,
                        ),
                      ),
                      const SizedBox(height: 15),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F6EF),
        border: Border(bottom: BorderSide(color: Color(0xFFE4E3DD))),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF117B69),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 7,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.recycling, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      'Bank Sampah',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 7),
                    _PlamoBadge(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Posko Lingkungan ${ProfileStore.value?.rtRw ?? ''}',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECE7),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 7,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Text(
              'Verifikasi RW',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF117B69),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BADGE PORTAL
  // =====================================================

  Widget _buildPortalBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF60CEAD),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.badge_outlined, size: 18),
          SizedBox(width: 10),
          Text(
            'Portal Masuk Warga',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // STATUS AKUN
  // =====================================================

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFB),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xFF65D8B8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_outline,
              color: Color(0xFF087C6C),
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status Akun: Terverifikasi Pengurus RW 08',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  'Nomor WhatsApp Anda terdaftar otomatis pada\n'
                  'sistem RT 04 / RW 08 Plamo Garden.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TOMBOL WHATSAPP
  // =====================================================

  Widget _buildWhatsAppButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _openWhatsAppGroup,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF087D6A),
          foregroundColor: Colors.white,
          elevation: 7,
          shadowColor: Colors.black38,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 17,
              backgroundColor: Colors.white,
              child: Icon(
                Icons.arrow_forward,
                color: Color(0xFF087D6A),
                size: 23,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              _whatsappOpened
                  ? 'Buka Grup WhatsApp Lagi'
                  : 'Masuk Ke Grup WA Sekarang',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // TOMBOL LANJUT KE BERANDA
  // =====================================================

  Widget _buildContinueButton() {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Color(0xFF087D6A), size: 18),
            SizedBox(width: 7),
            Text(
              'Link grup WhatsApp telah dibuka',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF087D6A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _joining ? null : _konfirmasiBergabung,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF60CEAD),
              foregroundColor: const Color(0xFF073F35),
              elevation: 4,
              shadowColor: Colors.black26,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_joining)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF073F35),
                    ),
                  )
                else
                  const Icon(Icons.check_circle_outline, size: 23),
                const SizedBox(width: 10),
                Text(
                  _joining ? 'Menyimpan...' : 'Saya Sudah Bergabung',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // SYARAT AKSES
  // =====================================================

  Widget _buildRequirementCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFE8E7E2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Column(
        children: [
          Text(
            'Syarat Akses Beranda:',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 18),
          Text(
            '1. Warga wajib berdomisili di lingkungan perumahan\n'
            '   Plamo Garden RT 04 / RW 08.\n'
            '2. Wajib bergabung ke Grup WhatsApp Resmi\n'
            '   Warga untuk koordinasi jadwal timbang & setoran.\n'
            '3. Akses beranda tabungan terkunci hingga Anda\n'
            '   mengklik link grup WhatsApp resmi.',
            style: TextStyle(fontSize: 12, height: 1.4, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// BADGE PLAMO
// =====================================================

class _PlamoBadge extends StatelessWidget {
  const _PlamoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF9CE64F),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Text(
        'PLAMO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Color(0xFF297A1B),
        ),
      ),
    );
  }
}
