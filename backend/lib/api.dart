import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'database.dart';

/// Şehir Rehberi REST API'si.
///
/// | Yöntem | Yol                     | Açıklama                               |
/// |--------|-------------------------|----------------------------------------|
/// | GET    | /health                 | Sunucu ayakta mı?                      |
/// | POST   | /users                  | Takma adla kayıt, token döner          |
/// | GET    | /me                     | Token sahibinin bilgisi ve güveni      |
/// | GET    | /places?cityId=istanbul | Kullanıcı önerisi mekanlar             |
/// | POST   | /places                 | Mekan öner (token gerekli)             |
/// | DELETE | /places/{id}            | Kendi önerini sil (token gerekli)      |
/// | POST   | /places/{id}/vote       | {"value": 1 / -1 / 0} (token gerekli)  |
Handler buildHandler(AppDatabase db) {
  final r = Router();

  Map<String, Object?>? userOf(Request req) {
    final h = req.headers['authorization'] ?? '';
    if (!h.startsWith('Bearer ')) return null;
    return db.userByToken(h.substring(7).trim());
  }

  r.get('/health', (Request req) => _json({'status': 'ok'}));

  r.post('/users', (Request req) async {
    final body = await _body(req);
    final nick = (body?['nickname'] as String?)?.trim() ?? '';
    if (nick.length < 2 || nick.length > 24) {
      return _error(400, 'Takma ad 2-24 karakter olmalı.');
    }
    final user = db.createUser(nick);
    if (user == null) return _error(409, 'Bu takma ad alınmış.');
    return _json(user, status: 201);
  });

  r.get('/me', (Request req) {
    final u = userOf(req);
    if (u == null) return _error(401, 'Giriş gerekli.');
    return _json({...u, 'trust': db.trustOf(u['id'] as int)});
  });

  r.get('/places', (Request req) {
    final city = req.url.queryParameters['cityId'];
    final u = userOf(req);
    return _json(db.listPlaces(cityId: city, viewerId: u?['id'] as int?));
  });

  r.post('/places', (Request req) async {
    final u = userOf(req);
    if (u == null) return _error(401, 'Giriş gerekli.');
    final b = await _body(req);
    if (b == null) return _error(400, 'Geçersiz JSON.');
    final name = (b['name'] as String?)?.trim() ?? '';
    final city = (b['cityId'] as String?)?.trim() ?? '';
    final cat = (b['categoryId'] as String?)?.trim() ?? '';
    final lat = (b['lat'] as num?)?.toDouble();
    final lng = (b['lng'] as num?)?.toDouble();
    if (name.length < 2 || name.length > 80) {
      return _error(400, 'Mekan adı 2-80 karakter olmalı.');
    }
    if (city.isEmpty || cat.isEmpty) {
      return _error(400, 'cityId ve categoryId zorunlu.');
    }
    if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
      return _error(400, 'Geçerli lat/lng gerekli.');
    }
    final place = db.createPlace(
      userId: u['id'] as int,
      cityId: city,
      name: name,
      categoryId: cat,
      subCategoryIds: [
        for (final s in (b['subCategoryIds'] as List? ?? const []))
          if (s is String && s.isNotEmpty && !s.contains(',')) s
      ],
      lat: lat,
      lng: lng,
      address: _clip(b['address'], 160),
      note: _clip(b['note'], 200),
    );
    return _json(place, status: 201);
  });

  r.delete('/places/<id|[0-9]+>', (Request req, String id) {
    final u = userOf(req);
    if (u == null) return _error(401, 'Giriş gerekli.');
    final ok = db.deletePlace(int.parse(id), u['id'] as int);
    if (ok == null) return _error(404, 'Mekan bulunamadı.');
    if (!ok) return _error(403, 'Sadece kendi önerini silebilirsin.');
    return Response(204);
  });

  r.post('/places/<id|[0-9]+>/vote', (Request req, String id) async {
    final u = userOf(req);
    if (u == null) return _error(401, 'Giriş gerekli.');
    final b = await _body(req);
    final value = b?['value'];
    if (value is! int || ![-1, 0, 1].contains(value)) {
      return _error(400, 'value 1, -1 ya da 0 olmalı.');
    }
    final pid = int.parse(id);
    final place = db.placeById(pid);
    if (place == null) return _error(404, 'Mekan bulunamadı.');
    if (place['author'] == u['nickname']) {
      return _error(403, 'Kendi önerine oy veremezsin.');
    }
    db.vote(pid, u['id'] as int, value);
    return _json(db.placeById(pid, viewerId: u['id'] as int));
  });

  return const Pipeline()
      .addMiddleware(_cors())
      .addMiddleware(logRequests())
      .addHandler(r.call);
}

String _clip(Object? v, int max) {
  final s = (v is String ? v : '').trim();
  return s.length > max ? s.substring(0, max) : s;
}

Future<Map<String, dynamic>?> _body(Request req) async {
  try {
    final v = jsonDecode(await req.readAsString());
    return v is Map<String, dynamic> ? v : null;
  } catch (_) {
    return null;
  }
}

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Response _json(Object? data, {int status = 200}) =>
    Response(status, body: jsonEncode(data), headers: _jsonHeaders);

Response _error(int status, String message) =>
    _json({'error': message}, status: status);

/// Web (Flutter web) istemcisinin farklı porttan erişebilmesi için CORS.
Middleware _cors() {
  const headers = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET, POST, DELETE, OPTIONS',
    'access-control-allow-headers': 'content-type, authorization',
  };
  return (inner) => (req) async {
        if (req.method == 'OPTIONS') return Response.ok('', headers: headers);
        final res = await inner(req);
        return res.change(headers: headers);
      };
}
