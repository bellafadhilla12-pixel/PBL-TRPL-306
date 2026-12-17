import 'dart:convert';

import 'package:http/http.dart' as http;

/// Pembungkus response agar penanganan sukses/error konsisten.
class ApiResponse {
  ApiResponse(this.statusCode, this.body);

  final int statusCode;
  final Map<String, dynamic> body;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;

  String get message =>
      (body['message'] ?? 'Terjadi kesalahan pada server').toString();

  Map<String, dynamic>? get data {
    final value = body['data'];
    return value is Map<String, dynamic> ? value : null;
  }

  List<Map<String, dynamic>> get dataList {
    final value = body['data'];
    if (value is List) {
      return value
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  /// Laravel mengirim {message, errors: {field: [pesan]}} saat status 422.
  String get firstError {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return message;
  }

  factory ApiResponse.fromHttp(http.Response res) {
    Map<String, dynamic> parsed;
    try {
      final decoded = jsonDecode(res.body);
      parsed = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'data': decoded};
    } catch (_) {
      parsed = <String, dynamic>{
        'message': 'Respons server bukan JSON (status ${res.statusCode})',
      };
    }
    return ApiResponse(res.statusCode, parsed);
  }
}
