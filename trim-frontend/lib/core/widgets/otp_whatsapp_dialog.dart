import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:trim_pbl306/core/network/api_client.dart';

/// Dialog verifikasi kode OTP 6 digit yang dipakai bersama oleh layar
/// warga, pengurus, dan UBS. Pemanggil menyediakan [kirimUlang] agar
/// tujuan OTP (ganti nomor) tetap ditentukan oleh masing-masing layar.
class OtpWhatsappDialog extends StatefulWidget {
  const OtpWhatsappDialog({
    super.key,
    required this.nomor,
    required this.kirimUlang,
    required this.primaryColor,
    required this.accentColor,
    this.devCode,
    this.judul = 'Verifikasi Kode OTP',
    this.deskripsi,
  });

  final String nomor;
  final String? devCode;
  final Color primaryColor;
  final Color accentColor;
  final Future<ApiResponse> Function() kirimUlang;
  final String judul;
  final String? deskripsi;

  @override
  State<OtpWhatsappDialog> createState() => _OtpWhatsappDialogState();
}

class _OtpWhatsappDialogState extends State<OtpWhatsappDialog> {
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
      final res = await widget.kirimUlang();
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
                  color: widget.accentColor.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_user_outlined,
                  color: widget.primaryColor,
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.judul,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.deskripsi ??
                    'Masukkan 6 digit kode untuk nomor ${widget.nomor}.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: Colors.black87),
              ),
              if (_devCode != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.45),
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
                  fillColor: const Color(0xFFF0F1EA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _cooldown > 0 || _mengirimUlang ? null : _kirimUlang,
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
                        backgroundColor: widget.primaryColor,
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

