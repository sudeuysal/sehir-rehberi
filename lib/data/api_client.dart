import 'dart:convert';

import 'package:http/http.dart' as http;

/// Kendi backend'imizin adresi. Yayına alınınca:
///   flutter build web --dart-define=API_URL=https://...
const apiBaseUrl =
    String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8080');

class ApiException implements Exception {
  final int status;
  final String message;
  const ApiException(this.status, this.message);

  @override
  String toString() => message;
}

/// Şehir Rehberi API'sine (backend/) istek atan ince istemci.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
      : _http = client ?? http.Client();

  final http.Client _http;
  final String baseUrl;

  /// Takma adla kayıttan dönen anahtar; korumalı isteklerde gönderilir.
  String? token;

  static const _timeout = Duration(seconds: 10);

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      };

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final http.Response res;
    try {
      final req = http.Request(method, uri)..headers.addAll(_headers);
      if (body != null) req.body = jsonEncode(body);
      res = await http.Response.fromStream(
          await _http.send(req).timeout(_timeout));
    } catch (_) {
      throw const ApiException(0, 'Sunucuya ulaşılamadı. Backend açık mı?');
    }
    final text = utf8.decode(res.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);
    if (res.statusCode >= 400) {
      final msg = data is Map && data['error'] is String
          ? data['error'] as String
          : 'Hata (${res.statusCode})';
      throw ApiException(res.statusCode, msg);
    }
    return data;
  }

  Future<Map<String, dynamic>> register(String nickname) async =>
      (await _send('POST', '/users', {'nickname': nickname}))
          as Map<String, dynamic>;

  Future<List<Map<String, dynamic>>> places(String cityId) async =>
      ((await _send('GET', '/places?cityId=${Uri.encodeQueryComponent(cityId)}'))
              as List)
          .cast<Map<String, dynamic>>();

  Future<Map<String, dynamic>> createPlace(Map<String, Object?> body) async =>
      (await _send('POST', '/places', body)) as Map<String, dynamic>;

  Future<void> deletePlace(int id) => _send('DELETE', '/places/$id');

  Future<Map<String, dynamic>> vote(int id, int value) async =>
      (await _send('POST', '/places/$id/vote', {'value': value}))
          as Map<String, dynamic>;
}
