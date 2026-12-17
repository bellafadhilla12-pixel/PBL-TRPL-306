import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../session/session_store.dart';
import 'api_response.dart';

export 'api_response.dart';

/// Client terpusat untuk semua request ke Laravel REST API.
///
/// Aturan penting: URL backend HANYA ditulis di [ApiConfig], jangan di screen.
class ApiClient {
  ApiClient._();

  /// Dipertahankan agar layar lama tetap kompatibel.
  static String? get overrideBaseUrl => ApiConfig.overrideBaseUrl;
  static set overrideBaseUrl(String? value) => ApiConfig.overrideBaseUrl = value;

  static String get baseUrl => ApiConfig.baseUrl;

  static String? get role => SessionStore.role;
  static String? get nama => SessionStore.nama;

  static bool get isLoggedIn => SessionStore.isLoggedIn;
  static bool get isPengurus => SessionStore.isPengurus;
  static bool get isUbs => SessionStore.isUbs;
  static bool get isWarga => SessionStore.isWarga;

  static void setSession({
    required String? token,
    String? userRole,
    String? userNama,
  }) {
    SessionStore.set(token: token, userRole: userRole, userNama: userNama);
  }

  static void clearSession() => SessionStore.clear();

  /// Semua request melewati helper ini agar timeout/putus koneksi/401
  /// ditangani di satu tempat, bukan dilempar sebagai exception ke layar.
  static Future<ApiResponse> _send(
    Future<http.Response> Function() run,
  ) async {
    try {
      final res = await run().timeout(const Duration(seconds: 15));
      final parsed = ApiResponse.fromHttp(res);
      if (parsed.statusCode == 401) {
        SessionStore.clear(markUnauthorized: true);
      }
      return parsed;
    } on TimeoutException {
      return ApiResponse(408, {
        'message': 'Server tidak merespons. Periksa koneksi lalu coba lagi.',
      });
    } on http.ClientException {
      return ApiResponse(503, {
        'message': 'Tidak bisa terhubung ke server. Pastikan backend berjalan.',
      });
    }
  }

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    // Wajib: agar Laravel membalas JSON (bukan redirect HTML) saat error.
    'Accept': 'application/json',
    if (SessionStore.token != null)
      'Authorization': 'Bearer ${SessionStore.token}',
  };

  static Future<ApiResponse> get(String path) {
    return _send(() => http.get(Uri.parse('$baseUrl$path'), headers: _headers));
  }

  static Future<ApiResponse> post(
    String path, [
    Map<String, dynamic>? body,
  ]) {
    return _send(
      () => http.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  static Future<ApiResponse> patch(
    String path, [
    Map<String, dynamic>? body,
  ]) {
    return _send(
      () => http.patch(
        Uri.parse('$baseUrl$path'),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  static Future<ApiResponse> delete(String path) {
    return _send(
      () => http.delete(Uri.parse('$baseUrl$path'), headers: _headers),
    );
  }

  /// Upload foto katalog (pengurus) sebagai multipart/form-data.
  /// Mengikuti pola timeout/401/503 seperti _send.
  static Future<ApiResponse> uploadFotoKatalog(
    int id,
    Uint8List bytes, {
    String filename = 'foto.png',
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/katalog/$id/foto'),
      );
      request.headers['Accept'] = 'application/json';
      if (SessionStore.token != null) {
        request.headers['Authorization'] = 'Bearer ${SessionStore.token}';
      }
      request.files.add(http.MultipartFile.fromBytes(
        'foto',
        bytes,
        filename: filename,
      ));
      final streamed = await request.send().timeout(const Duration(seconds: 15));
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode == 401) {
        SessionStore.clear(markUnauthorized: true);
      }
      return ApiResponse.fromHttp(resp);
    } on TimeoutException {
      return ApiResponse(408, {
        'message': 'Server tidak merespons. Periksa koneksi lalu coba lagi.',
      });
    } on http.ClientException {
      return ApiResponse(503, {
        'message': 'Tidak bisa terhubung ke server. Pastikan backend berjalan.',
      });
    }
  }

  /// Hapus foto katalog (pengurus).
  static Future<ApiResponse> hapusFotoKatalog(int id) =>
      delete('/katalog/$id/foto');

  // -------------------------------------------------------------------
  // Auth
  // -------------------------------------------------------------------
  static Future<ApiResponse> registerWarga(Map<String, dynamic> data) {
    return post('/warga/register', data);
  }

  static Future<ApiResponse> login({
    required String whatsapp,
    required String password,
  }) async {
    final res = await post('/login', {
      'whatsapp': whatsapp,
      'password': password,
    });

    if (res.isSuccess) {
      final data = res.data;
      setSession(
        token: res.body['token'] as String?,
        userRole: res.body['role'] as String? ?? data?['role'] as String?,
        userNama: data?['nama'] as String?,
      );
    }

    return res;
  }

  static Future<ApiResponse> me() => get('/me');
  static Future<ApiResponse> profile() => get('/profile');
  static Future<ApiResponse> logout() => post('/logout');

  /// Konfirmasi warga sudah bergabung ke grup WhatsApp resmi.
  static Future<ApiResponse> joinWhatsappGroup() {
    return post('/warga/whatsapp-group/join');
  }

  static Future<ApiResponse> requestPhoneChange(String noHp) {
    return post('/profile/whatsapp/request', {'no_hp': noHp});
  }

  static Future<ApiResponse> saldoWarga(int idWarga) {
    return get('/warga/$idWarga/saldo');
  }

  static Future<ApiResponse> confirmPhoneChange({
    required String noHp,
    required String code,
  }) {
    return patch('/profile/whatsapp', {'no_hp': noHp, 'code': code});
  }

  /// Minta tautan reset sandi sekali pakai untuk pengurus/UBS.
  static Future<ApiResponse> requestPasswordResetLink() {
    return post('/profile/password-reset-link');
  }

  static Future<ApiResponse> lupaSandi(String username) {
    return post('/password/forgot', {'username': username});
  }

  static Future<ApiResponse> resetSandi({
    required String username,
    required String code,
    required String password,
  }) {
    return post('/password/reset', {
      'username': username,
      'code': code,
      'password': password,
      'password_confirmation': password,
    });
  }

  // -------------------------------------------------------------------
  // Jadwal, pengumuman & antrean
  // -------------------------------------------------------------------
  static Future<ApiResponse> jadwal({String? jenis, bool upcoming = false}) {
    final params = <String>[];
    if (jenis != null) params.add('jenis=$jenis');
    if (upcoming) params.add('upcoming=1');
    return get('/jadwal${params.isEmpty ? '' : '?${params.join('&')}'}');
  }

  /// Nama lama dipertahankan agar layar lama tetap kompatibel.
  static Future<ApiResponse> pengumuman({
    String? jenis,
    bool upcoming = false,
  }) {
    return jadwal(jenis: jenis, upcoming: upcoming);
  }

  /// Pengumuman teks bebas dari pengurus (bukan jadwal kegiatan).
  static Future<ApiResponse> pengumumanTeks({String? status}) {
    return get('/pengumuman${status == null ? '' : '?status=$status'}');
  }

  static Future<ApiResponse> buatPengumuman(Map<String, dynamic> data) {
    return post('/pengumuman', data);
  }

  static Future<ApiResponse> ubahPengumuman(int id, Map<String, dynamic> data) {
    return patch('/pengumuman/$id', data);
  }

  static Future<ApiResponse> hapusPengumuman(int id) {
    return delete('/pengumuman/$id');
  }

  static Future<ApiResponse> slots(int jadwalId) {
    return get('/jadwal/$jadwalId/slot');
  }

  static Future<ApiResponse> antreanSaya() => get('/antrean/saya');

  static Future<ApiResponse> buatAntrean({
    required int jadwalId,
    required String slotMulai,
    required String slotSelesai,
    required List<String> jenisSampah,
  }) {
    return post('/antrean', {
      'id_jadwal': jadwalId,
      'slot_mulai': slotMulai,
      'slot_selesai': slotSelesai,
      'jenis_sampah': jenisSampah,
    });
  }

  static Future<ApiResponse> batalkanAntrean(int id) => delete('/antrean/$id');

  // -------------------------------------------------------------------
  // Katalog
  // -------------------------------------------------------------------
  static Future<ApiResponse> katalog() => get('/katalog');
  static Future<ApiResponse> kategori() => get('/kategori');

  // -------------------------------------------------------------------
  // Edukasi
  // -------------------------------------------------------------------
  static Future<ApiResponse> edukasi({String? status, String? kategori}) {
    final params = <String>[];
    if (status != null) params.add('status=$status');
    if (kategori != null) params.add('kategori=$kategori');
    return get('/edukasi${params.isEmpty ? '' : '?${params.join('&')}'}');
  }

  static Future<ApiResponse> buatEdukasi(Map<String, dynamic> data) {
    return post('/edukasi', data);
  }

  static Future<ApiResponse> ubahEdukasi(int id, Map<String, dynamic> data) {
    return patch('/edukasi/$id', data);
  }

  static Future<ApiResponse> hapusEdukasi(int id) {
    return delete('/edukasi/$id');
  }

  // -------------------------------------------------------------------
  // Transaksi & dompet
  // -------------------------------------------------------------------
  static Future<ApiResponse> transaksi({
    String? dari,
    String? sampai,
    int? page,
  }) {
    final params = <String>[];

    if (dari != null) params.add('dari=$dari');
    if (sampai != null) params.add('sampai=$sampai');
    if (page != null) params.add('page=$page');

    return get('/transaksi${params.isEmpty ? '' : '?${params.join('&')}'}');
  }

  static Future<ApiResponse> transaksiRekap({
    required String dari,
    required String sampai,
  }) async {
    final items = <Map<String, dynamic>>[];
    var halaman = 1;

    while (true) {
      final response = await transaksi(
        dari: dari,
        sampai: sampai,
        page: halaman,
      );

      if (!response.isSuccess) {
        return response;
      }

      final meta = response.body['meta'];

      if (meta is! Map || meta['has_more'] is! bool) {
        return ApiResponse(502, {
          'message': 'Informasi pagination rekap tidak tersedia.',
        });
      }

      items.addAll(response.dataList);

      if (meta['has_more'] == false) {
        break;
      }

      halaman++;
    }

    return ApiResponse(200, {'data': items});
  }

  static Future<ApiResponse> dompet() => get('/dompet');

  static Future<ApiResponse> batalkanTransaksi(int id) {
    return patch('/transaksi/$id/batal');
  }

  static Future<ApiResponse> pencairan({String? status}) {
    return get('/pencairan${status == null ? '' : '?status=$status'}');
  }

  static Future<ApiResponse> tolakPencairan(int id, {String? catatan}) {
    return patch('/pencairan/$id/tolak', {'catatan': ?catatan});
  }

  static Future<ApiResponse> ajukanPencairan({
    required num nominal,
    String? catatan,
    int? jadwalId,
  }) {
    return post('/pencairan', {
      'nominal': nominal,
      'catatan': ?catatan,
      'id_jadwal_pencairan': ?jadwalId,
    });
  }

  // -------------------------------------------------------------------
  // Pengurus
  // -------------------------------------------------------------------
  static Future<ApiResponse> daftarVerifikasi({String status = 'menunggu'}) {
    return get('/verifikasi?status=$status');
  }

  static Future<ApiResponse> verifikasiWarga(
    int userId,
    String status, {
    String? catatan,
  }) {
    return patch('/verifikasi/$userId', {
      'status': status,
      'catatan': ?catatan,
    });
  }

  static Future<ApiResponse> terbitkanJadwal(Map<String, dynamic> data) {
    return post('/jadwal', data);
  }

  static Future<ApiResponse> hapusJadwal(String jenis, int id) {
    return delete('/jadwal/$jenis/$id');
  }

  static Future<ApiResponse> terbitkanPengumuman(Map<String, dynamic> data) {
    return post('/pengumuman', data);
  }

  // -------------------------------------------------------------------
  // Rekap
  // -------------------------------------------------------------------
  static Future<ApiResponse> rekapSampah({String? awal, String? akhir}) {
    return _rekap('/rekap/sampah', awal, akhir);
  }

  static Future<ApiResponse> rekapKas({String? awal, String? akhir}) {
    return _rekap('/rekap/kas', awal, akhir);
  }

  static Future<ApiResponse> rekapGabungan({String? awal, String? akhir}) {
    return _rekap('/rekap/gabungan', awal, akhir);
  }

  static Future<ApiResponse> _rekap(String path, String? awal, String? akhir) {
    final params = <String>[];
    if (awal != null) params.add('periode_awal=$awal');
    if (akhir != null) params.add('periode_akhir=$akhir');
    return get('$path${params.isEmpty ? '' : '?${params.join('&')}'}');
  }
}
