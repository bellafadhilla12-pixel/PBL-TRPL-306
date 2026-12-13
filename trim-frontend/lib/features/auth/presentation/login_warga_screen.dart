import 'dart:async';

import 'package:flutter/material.dart';

import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/stores/profile_store.dart';
import 'package:trim_pbl306/features/pengurus/presentation/verifikasi_warga_screen.dart';
import 'package:trim_pbl306/features/ubs/presentation/profil_ubs_screen.dart';
import 'package:trim_pbl306/features/warga/presentation/beranda_warga_screen.dart';
import 'package:trim_pbl306/features/auth/presentation/lupa_sandi_screen.dart';
import 'package:trim_pbl306/features/auth/presentation/registrasi_warga_screen.dart';
import 'package:trim_pbl306/features/auth/presentation/whatsapp_gate_screen.dart';

class LoginScreenWarga extends StatefulWidget {
  const LoginScreenWarga({
    super.key,
    this.initialIdentity,
    this.initialPassword,
    this.autoLogin = false,
  });

  /// Dipakai setelah registrasi agar warga langsung melihat status
  /// "menunggu verifikasi" tanpa mengetik ulang kredensial.
  final String? initialIdentity;
  final String? initialPassword;
  final bool autoLogin;

  @override
  State<LoginScreenWarga> createState() => _LoginScreenWargaState();
}

class _LoginScreenWargaState extends State<LoginScreenWarga> {
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color lightMint = Color(0xFFB8E0D2);
  static const Color creamBg = Color(0xFFF3F1E9);

  @override
  void initState() {
    super.initState();
    if (widget.initialIdentity != null) {
      _identityController.text = widget.initialIdentity!;
    }
    if (widget.initialPassword != null) {
      _passwordController.text = widget.initialPassword!;
    }
    if (widget.autoLogin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleLogin();
      });
    }
  }

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final identity = _identityController.text.trim();
    final password = _passwordController.text.trim();

    if (identity.isEmpty || password.isEmpty) {
      _showMessage('Nomor WhatsApp dan kata sandi wajib diisi');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Backend memvalidasi akun dan mengembalikan role.
      final res = await ApiClient.login(whatsapp: identity, password: password);

      if (!mounted) return;

      if (!res.isSuccess) {
        _showMessage(res.firstError);
        return;
      }

      final role = res.body['role']?.toString() ?? 'warga';

      // Hindari data profil pengguna sebelumnya ikut terbawa.
      ProfileStore.clear();

      if (role == 'warga') {
        final status =
            res.body['status_verifikasi']?.toString() ??
            res.data?['status_verifikasi']?.toString();
        final verified =
            res.body['verified'] == true || status == 'terverifikasi';

        if (!verified) {
          setState(() => _isLoading = false);

          final hasil = await showDialog<_StatusDialogResult>(
            context: context,
            barrierDismissible: false,
            builder: (_) =>
                _StatusVerifikasiDialog(ditolak: status == 'ditolak'),
          );

          // Setelah verifikasi, warga diminta login ulang sesuai alur.
          try {
            await ApiClient.logout();
          } catch (_) {
            // Token mungkin sudah tidak berlaku; sesi lokal tetap dibersihkan.
          }
          ApiClient.clearSession();
          ProfileStore.clear();

          if (!mounted) return;
          if (hasil == _StatusDialogResult.terverifikasi) {
            _showMessage('Akun sudah diverifikasi. Silakan login kembali.');
          }
          return;
        }

        await ProfileStore.load();
        if (!mounted) return;

        final sudahGabung =
            res.body['whatsapp_group_joined'] == true ||
            ProfileStore.value?.whatsappGroupJoined == true;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => sudahGabung
                ? const BerandaWargaScreen()
                : const WhatsAppGatePage(),
          ),
        );
        return;
      }

      switch (role) {
        case 'pengurus':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const VerifikasiWargaScreen()),
          );
        case 'ubs':
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ProfileUbs()),
          );
        default:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const WhatsAppGatePage()),
          );
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Tidak bisa terhubung ke server. Pastikan backend Laravel berjalan.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegistrasiWargaScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lightMint, creamBg],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Welcome\nBack!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: darkGreen,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 190,
                  child: Center(
                    child: Image.asset(
                      'assets/images/logo_trim_fix.png',
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.recycling_rounded,
                        size: 120,
                        color: darkGreen,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 45),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: darkGreen,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.person_outline, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Login',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildInputField(
                  controller: _identityController,
                  hint: 'Nomor WhatsApp/Username',
                  icon: Icons.smartphone_outlined,
                  keyboardType: TextInputType.text,
                ),
                const SizedBox(height: 12),
                _buildInputField(
                  controller: _passwordController,
                  hint: 'Masukkan kata sandi',
                  icon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: darkGreen,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      final berhasil = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LupaSandiScreen(),
                        ),
                      );
                      if (!mounted) return;
                      if (berhasil == true) {
                        _showMessage(
                          'Kata sandi berhasil diperbarui. Silakan login kembali.',
                        );
                      }
                    },
                    child: const Text(
                      'Lupa kata sandi?',
                      style: TextStyle(color: Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: darkGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Log In',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _goToRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: darkGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Daftar Akun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x20000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        decoration: InputDecoration(
          prefixIcon: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: darkGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          suffixIcon: suffixIcon,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

enum _StatusDialogResult { terverifikasi, batal }

/// Popup permanen selama akun warga menunggu verifikasi pengurus.
/// Status dipantau lewat /me setiap 5 detik; setelah terverifikasi,
/// tombol Selesai meminta warga login ulang.
class _StatusVerifikasiDialog extends StatefulWidget {
  const _StatusVerifikasiDialog({required this.ditolak});

  final bool ditolak;

  @override
  State<_StatusVerifikasiDialog> createState() =>
      _StatusVerifikasiDialogState();
}

class _StatusVerifikasiDialogState extends State<_StatusVerifikasiDialog> {
  static const Color darkGreen = Color(0xFF0F6E56);

  Timer? _timer;
  bool _loading = false;
  String? _error;
  late String _status;

  @override
  void initState() {
    super.initState();
    _status = widget.ditolak ? 'ditolak' : 'menunggu';
    if (!widget.ditolak) {
      _timer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _cekStatus(silent: true),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _cekStatus({bool silent = false}) async {
    if (_loading) return;

    setState(() {
      _loading = true;
      if (!silent) _error = null;
    });

    try {
      final res = await ApiClient.me();
      if (!mounted) return;

      if (!res.isSuccess) {
        if (res.statusCode == 401) {
          _timer?.cancel();
          Navigator.of(context).pop(_StatusDialogResult.batal);
          return;
        }
        if (!silent) setState(() => _error = res.firstError);
        return;
      }

      final status = res.data?['status_verifikasi']?.toString();
      if (!mounted) return;

      setState(() => _status = status ?? _status);

      if (status == 'terverifikasi' || status == 'ditolak') {
        _timer?.cancel();
      }
    } catch (_) {
      if (!silent) {
        setState(() => _error = 'Tidak bisa terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final terverifikasi = _status == 'terverifikasi';
    final ditolak = _status == 'ditolak';

    return PopScope(
      canPop: false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              terverifikasi
                  ? Icons.check_circle
                  : ditolak
                  ? Icons.cancel
                  : Icons.hourglass_top_rounded,
              color: terverifikasi
                  ? darkGreen
                  : ditolak
                  ? Colors.red
                  : Colors.orange,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                terverifikasi
                    ? 'Verifikasi Berhasil'
                    : ditolak
                    ? 'Pendaftaran Ditolak'
                    : 'Menunggu Verifikasi',
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              terverifikasi
                  ? 'Akun Anda sudah diverifikasi pengurus RW. '
                        'Silakan login kembali untuk masuk ke beranda.'
                  : ditolak
                  ? 'Pendaftaran akun Anda ditolak pengurus RW. '
                        'Hubungi pengurus untuk informasi lebih lanjut.'
                  : 'Akun Anda sedang menunggu verifikasi pengurus RW. '
                        'Popup ini akan diperbarui otomatis setelah '
                        'akun disetujui.',
              style: const TextStyle(height: 1.4),
            ),
            if (!terverifikasi && !ditolak) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, size: 18, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Status: Menunggu persetujuan pengurus',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
            ],
          ],
        ),
        actions: [
          if (terverifikasi)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: darkGreen),
              onPressed: () =>
                  Navigator.of(context).pop(_StatusDialogResult.terverifikasi),
              child: const Text('Selesai'),
            )
          else ...[
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_StatusDialogResult.batal),
              child: const Text('Tutup'),
            ),
            if (!ditolak)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: darkGreen),
                onPressed: _loading ? null : () => _cekStatus(),
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Cek Status'),
              ),
          ],
        ],
      ),
    );
  }
}
