import 'package:flutter/material.dart';

import 'package:trim_pbl306/core/network/api_client.dart';
import 'package:trim_pbl306/core/stores/profile_store.dart';
import 'package:trim_pbl306/features/auth/presentation/login_warga_screen.dart';

class RegistrasiWargaScreen extends StatefulWidget {
  const RegistrasiWargaScreen({super.key});

  @override
  State<RegistrasiWargaScreen> createState() =>
      _RegistrasiWargaScreenState();
}

class _RegistrasiWargaScreenState
    extends State<RegistrasiWargaScreen> {
  final _formKey = GlobalKey<FormState>();

  final namaController = TextEditingController();
  final whatsappController = TextEditingController();
  final passwordController = TextEditingController();
  final blokController = TextEditingController();
  final nomorRumahController = TextEditingController();
  final rtController = TextEditingController();
  final rwController = TextEditingController();
  final keteranganTempatTinggalController = TextEditingController();
  final detailTempatTinggalController = TextEditingController();

  String _statusTempatTinggal = 'Rumah Pribadi';

  static const List<String> _pilihanTempatTinggal = [
    'Rumah Pribadi',
    'Rumah Kontrakan',
    'Lainnya',
  ];

bool _obscurePassword = true;
bool _isLoading = false;

  static const Color darkGreen =
    Color(0xFF0F6E56);

static const Color mint =
    Color(0xFFFFFBFB);

static const Color orange =
    Color(0xFFFFFBFB);

static const Color background =
    Color(0xFFF5F3EA);

  @override
  void dispose() {
    namaController.dispose();
    whatsappController.dispose();
    passwordController.dispose();
    blokController.dispose();
    nomorRumahController.dispose();
    rtController.dispose();
    rwController.dispose();
    keteranganTempatTinggalController.dispose();
    detailTempatTinggalController.dispose();

    super.dispose();
  }

  // =====================================================
  // REGISTRASI
  // =====================================================

  Future<void> _registrasi() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  final nama = namaController.text.trim();
  final whatsapp = ProfileStore.normalisasiNomor(whatsappController.text.trim());
  final password = passwordController.text.trim();
  final blok = blokController.text.trim();
  final nomorRumah = nomorRumahController.text.trim();
  final rt = rtController.text.trim();
  final rw = rwController.text.trim();
  final statusTempatTinggal = _statusTempatTinggal;
  final keteranganTempatTinggal =
      keteranganTempatTinggalController.text.trim();
  final detailTempatTinggal = detailTempatTinggalController.text.trim();

  setState(() => _isLoading = true);

  try {
    final res = await ApiClient.registerWarga({
      'nama': nama,
      'whatsapp': whatsapp,
      'password': password,
      'blok': blok,
      'nomor_rumah': nomorRumah,
      'rt': rt,
      'rw': rw,
      'status_tempat_tinggal': statusTempatTinggal,
      'keterangan_tempat_tinggal': statusTempatTinggal == 'Lainnya'
          ? keteranganTempatTinggal
          : null,
      'detail_tempat_tinggal':
          statusTempatTinggal == 'Lainnya' ? detailTempatTinggal : null,
    });

    if (!mounted) return;

    if (res.isSuccess) {
      ApiClient.clearSession();
      ProfileStore.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LoginScreenWarga(
            initialIdentity: whatsapp,
            initialPassword: password,
            autoLogin: true,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.firstError)),
      );
    }
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tidak bisa terhubung ke server, cek koneksi internet'),
      ),
    );
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}

  // =====================================================
  // INPUT DECORATION
  // =====================================================

  InputDecoration _inputDecoration({
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      color: Color(0xFF0F6E56).withValues(alpha: 0.55),
      fontSize: 13,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: Icon(
      icon,
      color: const Color(0xFF0F6E56).withValues(alpha: 0.55),
    ),
    filled: true,
    fillColor: mint,
    border: OutlineInputBorder(
      borderRadius:
          BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}
  // =====================================================
  // CARD
  // =====================================================

  Widget _sectionCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE0DFD9),
        borderRadius:
            BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(alpha: 0.20),
            blurRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  // =====================================================
  // SMALL ADDRESS INPUT
  // =====================================================

  Widget _smallInput({
    required String label,
    required TextEditingController controller,
  }) {
    String hint = '';

    if (label == 'Blok Rumah') {
      hint = 'Masukkan blok rumah';
    } else if (label == 'Nomor Rumah') {
      hint = 'Masukkan nomor rumah';
    } else if (label == 'Rukun Tetangga (RT)') {
      hint = 'Masukkan RT';
    } else if (label == 'Rukun Warga (RW)') {
      hint = 'Masukkan RW';
    }

    return Expanded(
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 8),

          TextFormField(
            controller: controller,
            validator: (value) {
              if (value == null ||
                  value.trim().isEmpty) {
                return 'Wajib diisi';
              }

              return null;
            },
            decoration: InputDecoration(
              hintText: hint,

              // OPACITY TULISAN PLACEHOLDER
              hintStyle: TextStyle(
                color: const Color(0xFF555555)
                    .withValues(alpha: 0.5),
                fontSize: 13,
              ),

              filled: true,
              fillColor: orange,

              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            39,
            25,
            39,
            35,
          ),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                // =================================================
                // HEADER
                // =================================================

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.end,


                      children: [

                        IconButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const LoginScreenWarga(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.logout,
                          size: 25,
                          color: darkGreen,
                        ),
                      ),
                      ],
                    ),

                const SizedBox(height: 20),

                // =================================================
                // BANNER
                // =================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.fromLTRB(
                    20,
                    13,
                    20,
                    18,
                  ),
                  decoration:
                      BoxDecoration(
                    color: darkGreen,
                    borderRadius:
                        BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: 0.20),
                        blurRadius: 7,
                        offset:
                            const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [

                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        decoration:
                            BoxDecoration(
                          color: const Color(0xFF62BCA5),
                          borderRadius:
                              BorderRadius.circular(
                            20,
                          ),
                        ),
                        child: const Text(
                          'Komunitas Mandiri RT/RW',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      const Text(
                        'Daftar Akun Bank Sampah\n'
                        'Plamo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      const Text(
                        'Ubah sampah rumah tangga jadi saldo\n'
                        'tabungan bernilai & lingkungan lebih asri.',
                        style: TextStyle(
                          color:
                              Color(0xFF62BCA5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // =================================================
                // REGISTRASI WARGA HEADER
                // =================================================

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 18,
                  ),
                  decoration:
                      BoxDecoration(
                    color: darkGreen,
                    borderRadius:
                        BorderRadius.circular(13),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.app_registration,
                        color: Colors.white,
                        size: 20,
                      ),

                      SizedBox(width: 10),

                      Text(
                        'Registrasi Warga',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // =================================================
                // DATA DIRI
                // =================================================

                _sectionCard(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [

                      const Row(
                        children: [
                          Icon(
                            Icons
                                .document_scanner_outlined,
                            size: 25,
                          ),

                          SizedBox(width: 8),

                          Text(
                            'Data Diri',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      // NAMA

                      const Text(
                        'Nama Lengkap Warga',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      TextFormField(
                        controller:
                            namaController,
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nama wajib diisi';
                          }

                          return null;
                        },
                        decoration:
                            _inputDecoration(
                          hint:
                              'Contoh: Bambang Sutrisno',
                          icon:
                              Icons.person_outline,
                        ),
                      ),

                      const SizedBox(
                        height: 13,
                      ),

                      // WHATSAPP

                      const Text(
                        'Nomor WhatsApp Aktif',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      TextFormField(
                        controller:
                            whatsappController,
                        keyboardType:
                            TextInputType.phone,
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nomor WhatsApp wajib diisi';
                          }

                          if (!ProfileStore.nomorValid(
                            value,
                          )) {
                            return 'Nomor tidak valid, contoh: 081234567890';
                          }

                          return null;
                        },
                        decoration:
                            _inputDecoration(
                          hint:
                              'Masukkan Nomor WhatsApp aktif',
                          icon:
                              Icons.chat_outlined,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      // KETERANGAN WHATSAPP

                      Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(
                        12,
                      ),
                      decoration:
                          BoxDecoration(
                        color: mint,
                        borderRadius:
                            BorderRadius.circular(
                          13,
                        ),
                      ),
                      child: const Text(
                        'Masukkan nomor WhatsApp aktif agar '
                        'mempermudah pengelolaan akun',
                        style: TextStyle(
                          color: Color(0xFF0B4A3C),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                      const SizedBox(
                        height: 13,
                      ),

                      // PASSWORD

                      const Text(
                        'Kata Sandi',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      TextFormField(
                        controller:
                            passwordController,
                        obscureText:
                            _obscurePassword,
                        validator: (value) {
                          if (value == null ||
                              value.length < 8) {
                            return 'Password minimal 8 karakter';
                          }

                          if (!RegExp(r'[A-Za-z]')
                                  .hasMatch(value) ||
                              !RegExp(r'[0-9]')
                                  .hasMatch(value)) {
                            return 'Password harus mengandung huruf dan angka';
                          }

                          return null;
                        },
                        decoration:
                            _inputDecoration(
                          hint:
                              'Buat kata sandi',
                          icon:
                              Icons.lock_outline,
                        ).copyWith(
                          suffixIcon:
                              IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons
                                      .visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword =
                                    !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // =================================================
                // STATUS TEMPAT TINGGAL
                // =================================================

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 5,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusTempatTinggal,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF252525),
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Status Tempat Tinggal',
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: Color.fromARGB(255, 0, 0, 0),
                      ),
                      floatingLabelStyle: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF438B7A),
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    items: _pilihanTempatTinggal
                        .map(
                          (status) => DropdownMenuItem<String>(
                            value: status,
                            child: Text(
                              status,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _statusTempatTinggal = value;
                        if (value != 'Lainnya') {
                          keteranganTempatTinggalController.clear();
                          detailTempatTinggalController.clear();
                        }
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Pilih status tempat tinggal';
                      }
                      return null;
                    },
                  ),
                ),

                if (_statusTempatTinggal == 'Lainnya') ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: keteranganTempatTinggalController,
                    validator: (value) {
                      if (_statusTempatTinggal == 'Lainnya' &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Jelaskan tempat tinggal';
                      }
                      return null;
                    },
                    decoration: _inputDecoration(
                      hint: 'Contoh: Kost',
                      icon: Icons.home_work_outlined,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // =================================================
                // ALAMAT RUMAH
                // =================================================

                _sectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Alamat Rumah',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          _smallInput(
                            label: 'Blok Rumah',
                            controller: blokController,
                          ),
                          const SizedBox(width: 28),
                          _smallInput(
                            label: 'Nomor Rumah',
                            controller: nomorRumahController,
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          _smallInput(
                            label: 'Rukun Tetangga (RT)',
                            controller: rtController,
                          ),
                          const SizedBox(width: 28),
                          _smallInput(
                            label: 'Rukun Warga (RW)',
                            controller: rwController,
                          ),
                        ],
                      ),

                      if (_statusTempatTinggal == 'Lainnya') ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Nomor Kamar/Keterangan Lainnya',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF252525),
                          ),
                        ),
                        const SizedBox(height: 7),
                        TextFormField(
                          controller: detailTempatTinggalController,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nomor kamar/keterangan wajib diisi';
                            }
                            return null;
                          },
                          decoration: _inputDecoration(
                            hint: 'Contoh: Kamar Kost No. 7',
                            icon: Icons.meeting_room_outlined,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // =================================================
                // DAFTAR AKUN
                // =================================================

                SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _registrasi,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Daftar Akun Sekarang',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(width: 7),
                            Icon(Icons.arrow_circle_right, size: 18),
                          ],
                        ),
                ),
              ),
                const SizedBox(height: 30),

                // =================================================
                // KEMBALI KE LOGIN
                // =================================================

                const Center(
                  child: Text(
                    'Sudah terdaftar sebagai nasabah?',
                    style:
                        TextStyle(fontSize: 15),
                  ),
                ),

                const SizedBox(height: 7),

                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const LoginScreenWarga(),
                      ),
                    );
                  },
                  child: const Center(
                    child: Text(
                      'Masuk dengan Nomor WhatsApp ➜',
                      style: TextStyle(
                        color: darkGreen,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
