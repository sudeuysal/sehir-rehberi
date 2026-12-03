import 'dart:io';

import 'package:shelf/shelf_io.dart' as io;
import 'package:sehir_rehberi_api/api.dart';
import 'package:sehir_rehberi_api/database.dart';

/// Çalıştırma:  dart run bin/server.dart
/// Ortam değişkenleri: PORT (varsayılan 8080), DB_PATH (varsayılan data.db)
Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final dbPath = Platform.environment['DB_PATH'] ?? 'data.db';
  final db = AppDatabase.file(dbPath);
  final server =
      await io.serve(buildHandler(db), InternetAddress.anyIPv4, port);
  stdout.writeln('Şehir Rehberi API: http://localhost:${server.port}  (DB: $dbPath)');
}
