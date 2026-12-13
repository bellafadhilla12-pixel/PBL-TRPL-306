import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';

/// Model profil warga yang dipakai bersama oleh layar profil, beranda,
/// dompet, dan antrean. Semua nilai berasal dari respons backend.
class ProfilWarga {
  const ProfilWarga({
    required this.nama,
    required this.noHp,
    required this.alamat,
    this.blok,
    this.nomorRumah,
    this.rt,
    this.rw,
    this.kelurahan,
    this.kecamatan,
    this.kota,
    this.statusTempatTinggal,
    this.keteranganTempatTinggal,
    this.detailTempatTinggal,
    this.statusVerifikasi,
    this.tanggalGabung,
    this.whatsappGroupLink,
    this.whatsappGroupJoinedAt,
    this.whatsappGroupJoined = false,
    this.lamaGabungBulan = 0,
    this.totalSetoran = 0,
    this.totalBeratKg = 0,
    this.saldo = 0,
    this.saldoTersedia = 0,
  });

  final String nama;
  final String noHp;
  final String alamat;
  final String? blok;
  final String? nomorRumah;
  final String? rt;
  final String? rw;
  final String? kelurahan;
  final String? kecamatan;
  final String? kota;
  final String? statusTempatTinggal;
  final String? keteranganTempatTinggal;
  final String? detailTempatTinggal;
  final String? statusVerifikasi;
  final DateTime? tanggalGabung;
  final String? whatsappGroupLink;
  final DateTime? whatsappGroupJoinedAt;
  final bool whatsappGroupJoined;
  final int lamaGabungBulan;
  final int totalSetoran;
  final double totalBeratKg;
  final int saldo;
  final int saldoTersedia;

  factory ProfilWarga.fromJson(Map<String, dynamic> json) {
    final tanggal = DateTime.tryParse(json['tanggal_gabung']?.toString() ?? '');
    final tanggalGabungGrup = DateTime.tryParse(
      json['whatsapp_group_joined_at']?.toString() ?? '',
    );

    return ProfilWarga(
      nama: json['nama']?.toString() ?? 'Warga',
      noHp: json['no_hp']?.toString() ?? json['whatsapp']?.toString() ?? '-',
      alamat: json['alamat']?.toString() ?? '-',
      blok: _teks(json['blok']),
      nomorRumah: _teks(json['nomor_rumah']),
      rt: _teks(json['rt']),
      rw: _teks(json['rw']),
      kelurahan: _teks(json['kelurahan']),
      kecamatan: _teks(json['kecamatan']),
      kota: _teks(json['kota']),
      statusTempatTinggal: _teks(json['status_tempat_tinggal']),
      keteranganTempatTinggal: _teks(json['keterangan_tempat_tinggal']),
      detailTempatTinggal: _teks(json['detail_tempat_tinggal']),
      statusVerifikasi: _teks(json['status_verifikasi']),
      tanggalGabung: tanggal,
      whatsappGroupLink: _teks(json['whatsapp_group_link']),
      whatsappGroupJoinedAt: tanggalGabungGrup,
      whatsappGroupJoined: json['whatsapp_group_joined'] == true,
      lamaGabungBulan: (json['lama_gabung_bulan'] as num?)?.toInt() ?? 0,
      totalSetoran: (json['total_setoran'] as num?)?.toInt() ?? 0,
      totalBeratKg: (json['total_berat_kg'] as num?)?.toDouble() ?? 0,
      saldo: (json['saldo'] as num?)?.toInt() ?? 0,
      saldoTersedia: (json['saldo_tersedia'] as num?)?.toInt() ?? 0,
    );
  }

  static String? _teks(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  String get inisial {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return 'W';
    if (bagian.length == 1) {
      final kata = bagian.first;
      return (kata.length >= 2 ? kata.substring(0, 2) : kata).toUpperCase();
    }
    return '${bagian.first[0]}${bagian[1][0]}'.toUpperCase();
  }

  String get blokNomor {
    final blokText = (blok ?? '').trim();
    final nomorText = (nomorRumah ?? '').trim();
    if (blokText.isEmpty && nomorText.isEmpty) return alamat;
    if (blokText.isEmpty) return 'No. $nomorText';
    if (nomorText.isEmpty) return 'Blok $blokText';
    return 'Blok $blokText No. $nomorText';
  }

  String get rtRw {
    final rtText = (rt ?? '').trim();
    final rwText = (rw ?? '').trim();
    if (rtText.isEmpty && rwText.isEmpty) return 'RT/RW belum diisi';
    return 'RT $rtText / RW $rwText';
  }

  String get nomorFormatted {
    final digits = noHp.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) return noHp;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('-');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  String get statusLabel {
    switch (statusVerifikasi) {
      case 'terverifikasi':
        return 'Terverifikasi';
      case 'ditolak':
        return 'Ditolak';
      case 'menunggu':
        return 'Menunggu';
      default:
        return 'Belum diverifikasi';
    }
  }

  bool get terverifikasi => statusVerifikasi == 'terverifikasi';

  String get lamaGabungLabel {
    if (lamaGabungBulan <= 0) return 'Baru';
    if (lamaGabungBulan < 12) return '$lamaGabungBulan Bln';
    final tahun = lamaGabungBulan ~/ 12;
    final bulan = lamaGabungBulan % 12;
    return bulan == 0 ? '$tahun Thn' : '$tahun Thn $bulan Bln';
  }
}

/// Sumber data profil tunggal untuk seluruh layar warga.
class ProfileStore {
  ProfileStore._();

  static final ValueNotifier<ProfilWarga?> profile =
      ValueNotifier<ProfilWarga?>(null);

  static final ValueNotifier<bool> loading = ValueNotifier<bool>(false);

  static final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  static ProfilWarga? get value => profile.value;

  /// Muat profil dari backend. Panggilan paralel diabaikan agar tidak
  /// menembak API berkali-kali saat beberapa layar dibuka bersamaan.
  static Future<void> load({bool force = false}) async {
    if (loading.value) return;
    if (!force && profile.value != null) return;

    if (!ApiClient.isLoggedIn) {
      error.value = 'Sesi login tidak ditemukan. Silakan login kembali.';
      return;
    }

    loading.value = true;
    error.value = null;

    try {
      final res = await ApiClient.me();
      if (!res.isSuccess) {
        error.value = res.firstError;
        return;
      }

      final data = res.data;
      if (data != null) {
        profile.value = ProfilWarga.fromJson(data);
      } else {
        error.value = 'Data profil tidak ditemukan.';
      }
    } catch (_) {
      error.value = 'Tidak bisa terhubung ke server. Coba lagi.';
    } finally {
      loading.value = false;
    }
  }

  static Future<void> refresh() => load(force: true);

  static void clear() {
    profile.value = null;
    error.value = null;
    loading.value = false;
  }

  /// Normalisasi nomor ke format 08xxxxxxxxxx.
  static String normalisasiNomor(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 9) return value.trim();
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    if (digits.startsWith('8')) return '0$digits';
    return digits;
  }

  static bool nomorValid(String value) {
    return RegExp(r'^08\d{8,11}$').hasMatch(normalisasiNomor(value));
  }
}

