import 'package:material_ui/material_ui.dart';

import 'package:trim_pbl306/core/network/api_client.dart';

class LupaSandiScreen extends StatefulWidget {
  const LupaSandiScreen({super.key});

  @override
  State<LupaSandiScreen> createState() => _LupaSandiScreenState();
}

class _LupaSandiScreenState extends State<LupaSandiScreen> {
  static const Color darkGreen = Color(0xFF0F6E56);
  static const Color mint = Color(0xFFB8E0D2);
  static const Color creamBg = Color(0xFFF3F1E9);

  final _usernameController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  int _step = 0;
  bool _loading = false;
  String? _devCode;

  @override
  void dispose() {
    _usernameController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _kirimKode() async {
    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      _pesan('Nomor WhatsApp wajib diisi.');
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await ApiClient.lupaSandi(username);
      if (!mounted) return;

      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }

      final devCode = res.body['dev_code']?.toString();
      setState(() {
        _devCode = devCode;
        _step = 1;
        if (devCode != null && devCode.isNotEmpty) {
          _codeController.text = devCode;
        }
      });
      _pesan(res.message);
    } catch (_) {
      if (mounted) {
        _pesan('Tidak bisa terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _simpanSandi() async {
    final username = _usernameController.text.trim();
    final code = _codeController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (code.length != 6) {
      _pesan('Kode reset harus 6 digit.');
      return;
    }

    if (password.length < 8 ||
        !RegExp('[A-Za-z]').hasMatch(password) ||
        !RegExp('[0-9]').hasMatch(password)) {
      _pesan('Kata sandi minimal 8 karakter dan mengandung huruf serta angka.');
      return;
    }

    if (password != confirm) {
      _pesan('Konfirmasi kata sandi tidak sama.');
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await ApiClient.resetSandi(
        username: username,
        code: code,
        password: password,
      );
      if (!mounted) return;

      if (!res.isSuccess) {
        _pesan(res.firstError);
        return;
      }

      _pesan(res.message);
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        _pesan('Tidak bisa terhubung ke server. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pesan(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: creamBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: darkGreen),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Lupa Kata Sandi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F6E56), Color(0xFF1DBA98)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_reset, color: Colors.white, size: 34),
                    SizedBox(height: 12),
                    Text(
                      'Atur ulang kata sandi akun TRIM',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Masukkan nomor WhatsApp yang terdaftar, lalu verifikasi '
                      'kode 6 digit sebelum membuat kata sandi baru.',
                      style: TextStyle(color: Color(0xFFD7F4EA), height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              if (_step == 0) _formMintaKode() else _formReset(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formMintaKode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nomor WhatsApp',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _usernameController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _loading ? null : _kirimKode(),
          decoration: _inputDecoration(
            hint: 'Contoh: 081234567890',
            icon: Icons.phone_android_outlined,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _kirimKode,
            style: _buttonStyle(),
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Kirim Kode Reset',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _formReset() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: mint.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kode dikirim ke nomor terdaftar.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              if (_devCode != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Mode demo: kode OTP $_devCode',
                  style: const TextStyle(
                    color: darkGreen,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Kode Reset', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: _inputDecoration(
            hint: '6 digit kode',
            icon: Icons.pin_outlined,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Kata Sandi Baru',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          obscureText: true,
          decoration: _inputDecoration(
            hint: 'Minimal 8 karakter, huruf dan angka',
            icon: Icons.lock_outline,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Konfirmasi Kata Sandi',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmController,
          obscureText: true,
          decoration: _inputDecoration(
            hint: 'Ulangi kata sandi baru',
            icon: Icons.lock_reset_outlined,
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _simpanSandi,
            style: _buttonStyle(),
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Simpan Kata Sandi',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _loading
                ? null
                : () => setState(() {
                    _step = 0;
                    _devCode = null;
                    _codeController.clear();
                  }),
            child: const Text('Ganti nomor WhatsApp'),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: darkGreen),
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: darkGreen, width: 1.5),
      ),
    );
  }

  ButtonStyle _buttonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: darkGreen,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}
