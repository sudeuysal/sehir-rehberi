import 'dart:convert';

import 'package:sehir_rehberi_api/api.dart';
import 'package:sehir_rehberi_api/database.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase db;
  late Handler api;

  setUp(() {
    db = AppDatabase.memory();
    api = buildHandler(db);
  });
  tearDown(() => db.close());

  Future<(int, dynamic)> call(String method, String path,
      {Object? body, String? token}) async {
    final res = await api(Request(
      method,
      Uri.parse('http://localhost$path'),
      body: body == null ? null : jsonEncode(body),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
    ));
    final text = await res.readAsString();
    return (res.statusCode, text.isEmpty ? null : jsonDecode(text));
  }

  Future<String> register(String nick) async {
    final (s, b) = await call('POST', '/users', body: {'nickname': nick});
    expect(s, 201);
    return b['token'] as String;
  }

  Map<String, Object> place(String name) => {
        'cityId': 'istanbul',
        'name': name,
        'categoryId': 'tatli',
        'subCategoryIds': ['kahve3'],
        'lat': 41.0,
        'lng': 29.0,
        'note': 'Kahvesi harika',
      };

  test('sağlık kontrolü', () async {
    final (s, b) = await call('GET', '/health');
    expect(s, 200);
    expect(b['status'], 'ok');
  });

  test('aynı takma adla iki kez kayıt olunamaz', () async {
    await register('Sude');
    final (s, _) = await call('POST', '/users', body: {'nickname': 'sude'});
    expect(s, 409);
  });

  test('giriş yapmadan mekan eklenemez', () async {
    final (s, _) = await call('POST', '/places', body: place('Kafe'));
    expect(s, 401);
  });

  test('mekan eklenir ve şehre göre listelenir', () async {
    final t = await register('Sude');
    final (s, created) =
        await call('POST', '/places', body: place('Kafe'), token: t);
    expect(s, 201);
    expect(created['author'], 'Sude');
    expect(created['authorTrust']['label'], 'Yeni Önerici');

    final (_, ist) = await call('GET', '/places?cityId=istanbul');
    final (_, ank) = await call('GET', '/places?cityId=ankara');
    expect((ist as List).length, 1);
    expect((ank as List), isEmpty);
  });

  test('eksik alanlar reddedilir', () async {
    final t = await register('Sude');
    final (s, b) = await call('POST', '/places',
        body: {...place('Kafe'), 'lat': null}, token: t);
    expect(s, 400);
    expect(b['error'], contains('lat'));
  });

  test('oylar güveni değiştirir, kişi başı tek oy, kendine oy yok', () async {
    final sude = await register('Sude');
    final (_, p) = await call('POST', '/places', body: place('Kafe'), token: sude);
    final id = p['id'];

    final (selfStatus, _) = await call('POST', '/places/$id/vote',
        body: {'value': 1}, token: sude);
    expect(selfStatus, 403);

    for (final nick in ['Ali', 'Ayse', 'Can', 'Ece']) {
      final t = await register(nick);
      await call('POST', '/places/$id/vote', body: {'value': 1}, token: t);
      // Aynı kişi tekrar oy verirse sayı artmaz.
      await call('POST', '/places/$id/vote', body: {'value': 1}, token: t);
    }
    final (_, after) = await call('GET', '/places?cityId=istanbul');
    final item = (after as List).first;
    expect(item['votes']['up'], 4);
    expect(item['authorTrust']['label'], 'Çok Güvenilir');
  });

  test('sadece ekleyen silebilir', () async {
    final sude = await register('Sude');
    final ali = await register('Ali');
    final (_, p) = await call('POST', '/places', body: place('Kafe'), token: sude);
    final (s1, _) = await call('DELETE', '/places/${p['id']}', token: ali);
    final (s2, _) = await call('DELETE', '/places/${p['id']}', token: sude);
    expect(s1, 403);
    expect(s2, 204);
  });
}
