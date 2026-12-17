import 'package:flutter/foundation.dart';

/// Konfigurasi alamat backend Laravel.
///
/// Aturan penting: URL backend HANYA ditulis di sini, jangan di screen.
///
/// Urutan alamat yang dipakai:
/// 1. [overrideBaseUrl] bila diisi saat runtime.
/// 2. `--dart-define=API_BASE_URL=...` saat build/run.
/// 3. Default platform:
///    - Emulator Android : 10.0.2.2 (alias localhost komputer)
///    - Windows/Web/iOS  : 127.0.0.1
///
/// Untuk HP fisik, isi IP LAN komputer lewat dart-define, contoh:
/// `flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.10:3000/api`
///
/// Untuk ngrok, pakai URL HTTPS yang diberikan agent:
/// `flutter build apk --release --dart-define=API_BASE_URL=https://xxx.ngrok-free.dev/api`
class ApiConfig {
  ApiConfig._();

  static const String _definedBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Isi hanya bila alamat perlu diubah saat runtime (mis. layar pengaturan).
  /// Biarkan kosong agar memakai dart-define atau default platform.
  static String? overrideBaseUrl;

  static String? fotoKatalogUrl(String? foto) {
    if (foto == null || foto.trim().isEmpty) return null;
    final uri = Uri.tryParse(foto.trim());
    if (uri == null) return null;
    if (uri.hasScheme) {
      return uri.scheme == 'http' || uri.scheme == 'https'
          ? uri.toString()
          : null;
    }
    return Uri.parse(baseUrl)
        .resolve('/${uri.toString().replaceFirst(RegExp(r'^/+'), '')}')
        .toString();
  }

  static String get baseUrl {
    final runtimeUrl = overrideBaseUrl;
    if (runtimeUrl != null && runtimeUrl.isNotEmpty) return runtimeUrl;
    if (_definedBaseUrl.isNotEmpty) return _definedBaseUrl;
    if (kIsWeb) return 'http://127.0.0.1:3000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://127.0.0.1:3000/api';
  }
}
