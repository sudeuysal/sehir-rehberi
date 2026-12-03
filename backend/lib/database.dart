import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

/// SQLite veritabanı: kullanıcılar, kullanıcı önerisi mekanlar ve oylar.
class AppDatabase {
  final Database db;

  AppDatabase._(this.db) {
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        nickname   TEXT NOT NULL UNIQUE COLLATE NOCASE,
        token      TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS places (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        city_id       TEXT NOT NULL,
        name          TEXT NOT NULL,
        category_id   TEXT NOT NULL,
        sub_categories TEXT NOT NULL DEFAULT '',
        lat           REAL NOT NULL,
        lng           REAL NOT NULL,
        address       TEXT NOT NULL DEFAULT '',
        note          TEXT NOT NULL DEFAULT '',
        created_at    TEXT NOT NULL
      );
      CREATE INDEX IF NOT EXISTS idx_places_city ON places(city_id);
      CREATE TABLE IF NOT EXISTS votes (
        place_id INTEGER NOT NULL REFERENCES places(id) ON DELETE CASCADE,
        user_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        value    INTEGER NOT NULL CHECK (value IN (-1, 1)),
        PRIMARY KEY (place_id, user_id)
      );
    ''');
  }

  factory AppDatabase.file(String path) => AppDatabase._(sqlite3.open(path));
  factory AppDatabase.memory() => AppDatabase._(sqlite3.openInMemory());

  void close() => db.close();

  static final _rnd = Random.secure();
  static String _newToken() =>
      List.generate(32, (_) => _rnd.nextInt(16).toRadixString(16)).join();

  String _now() => DateTime.now().toUtc().toIso8601String();

  // ---------------------------------------------------------------- users
  /// Takma adla kayıt olur; ad alınmışsa null döner.
  Map<String, Object?>? createUser(String nickname) {
    final exists =
        db.select('SELECT 1 FROM users WHERE nickname = ?', [nickname]);
    if (exists.isNotEmpty) return null;
    final token = _newToken();
    db.execute('INSERT INTO users (nickname, token, created_at) VALUES (?,?,?)',
        [nickname, token, _now()]);
    return {'id': db.lastInsertRowId, 'nickname': nickname, 'token': token};
  }

  Map<String, Object?>? userByToken(String token) {
    final r = db.select(
        'SELECT id, nickname FROM users WHERE token = ?', [token]);
    return r.isEmpty ? null : {'id': r.first['id'], 'nickname': r.first['nickname']};
  }

  // ---------------------------------------------------------------- trust
  /// Önericinin tüm mekanlarına gelen oylar. Az oyda uç değer çıkmasın diye
  /// 2 olumlu + 1 olumsuz varsayılan oy eklenir (uygulamayla aynı formül).
  Map<String, Object?> trustOf(int userId) {
    final r = db.select('''
      SELECT COALESCE(SUM(v.value = 1), 0) AS up,
             COALESCE(SUM(v.value = -1), 0) AS down
      FROM votes v JOIN places p ON p.id = v.place_id
      WHERE p.user_id = ?''', [userId]).first;
    final up = r['up'] as int, down = r['down'] as int;
    final total = up + down;
    final percent = ((up + 2) / (total + 3) * 100).round();
    final label = total < 3
        ? 'Yeni Önerici'
        : percent >= 85
            ? 'Çok Güvenilir'
            : percent >= 65
                ? 'Güvenilir'
                : 'Az Güvenilir';
    return {
      'up': up,
      'down': down,
      'percent': percent,
      'label': label,
      'score': 50 + percent ~/ 2,
    };
  }

  // ---------------------------------------------------------------- places
  Map<String, Object?> _placeJson(Row r, int? viewerId) {
    final votes = db.select('''
      SELECT COALESCE(SUM(value = 1), 0) AS up,
             COALESCE(SUM(value = -1), 0) AS down
      FROM votes WHERE place_id = ?''', [r['id']]).first;
    int mine = 0;
    if (viewerId != null) {
      final m = db.select(
          'SELECT value FROM votes WHERE place_id = ? AND user_id = ?',
          [r['id'], viewerId]);
      if (m.isNotEmpty) mine = m.first['value'] as int;
    }
    final subs = (r['sub_categories'] as String);
    return {
      'id': r['id'],
      'cityId': r['city_id'],
      'name': r['name'],
      'categoryId': r['category_id'],
      'subCategoryIds': subs.isEmpty ? <String>[] : subs.split(','),
      'lat': r['lat'],
      'lng': r['lng'],
      'address': r['address'],
      'note': r['note'],
      'createdAt': r['created_at'],
      'author': r['nickname'],
      'authorTrust': trustOf(r['user_id'] as int),
      'votes': {'up': votes['up'], 'down': votes['down'], 'mine': mine},
      'isMine': viewerId != null && viewerId == r['user_id'],
    };
  }

  static const _placeSelect = '''
    SELECT p.*, u.nickname FROM places p JOIN users u ON u.id = p.user_id''';

  List<Map<String, Object?>> listPlaces({String? cityId, int? viewerId}) {
    final rows = cityId == null
        ? db.select('$_placeSelect ORDER BY p.id DESC')
        : db.select(
            '$_placeSelect WHERE p.city_id = ? ORDER BY p.id DESC', [cityId]);
    return [for (final r in rows) _placeJson(r, viewerId)];
  }

  Map<String, Object?>? placeById(int id, {int? viewerId}) {
    final r = db.select('$_placeSelect WHERE p.id = ?', [id]);
    return r.isEmpty ? null : _placeJson(r.first, viewerId);
  }

  Map<String, Object?> createPlace({
    required int userId,
    required String cityId,
    required String name,
    required String categoryId,
    required List<String> subCategoryIds,
    required double lat,
    required double lng,
    required String address,
    required String note,
  }) {
    db.execute('''
      INSERT INTO places (user_id, city_id, name, category_id, sub_categories,
                          lat, lng, address, note, created_at)
      VALUES (?,?,?,?,?,?,?,?,?,?)''', [
      userId, cityId, name, categoryId, subCategoryIds.join(','),
      lat, lng, address, note, _now(),
    ]);
    return placeById(db.lastInsertRowId, viewerId: userId)!;
  }

  /// Sadece mekanı ekleyen silebilir. Sonuç: true silindi, false yetki yok,
  /// null bulunamadı.
  bool? deletePlace(int id, int userId) {
    final r = db.select('SELECT user_id FROM places WHERE id = ?', [id]);
    if (r.isEmpty) return null;
    if (r.first['user_id'] != userId) return false;
    db.execute('DELETE FROM places WHERE id = ?', [id]);
    return true;
  }

  /// value: 1 / -1 oy verir, 0 oyu geri alır. Her kullanıcı her mekana tek oy.
  void vote(int placeId, int userId, int value) {
    if (value == 0) {
      db.execute('DELETE FROM votes WHERE place_id = ? AND user_id = ?',
          [placeId, userId]);
    } else {
      db.execute('''
        INSERT INTO votes (place_id, user_id, value) VALUES (?,?,?)
        ON CONFLICT(place_id, user_id) DO UPDATE SET value = excluded.value''',
          [placeId, userId, value]);
    }
  }
}
