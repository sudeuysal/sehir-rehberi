// build/web klasörünü http://localhost:8090 adresinde yayınlar ve Chrome'u açar.
// Kullanım:  flutter build web   ardından   dart run tool/serve_web.dart
import 'dart:io';

const port = 8090;

const _types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.mjs': 'application/javascript',
  '.json': 'application/json',
  '.css': 'text/css',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.svg': 'image/svg+xml',
};

Future<void> main() async {
  final root = Directory('${File.fromUri(Platform.script).parent.parent.path}'
      '${Platform.pathSeparator}build${Platform.pathSeparator}web');
  if (!File('${root.path}/index.html').existsSync()) {
    stderr.writeln('build/web bulunamadı. Önce "flutter build web" çalıştırın.');
    exit(1);
  }

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('Uygulama yayında: http://localhost:$port  (durdurmak için Ctrl+C)');
  if (Platform.isWindows) {
    await Process.start('cmd', ['/c', 'start', 'chrome', 'http://localhost:$port']);
  }

  await for (final req in server) {
    var path = Uri.decodeComponent(req.uri.path);
    if (path == '/' || path.isEmpty) path = '/index.html';
    var file = File('${root.path}$path');
    // Root dışına çıkılmasın; bulunamayan yollar index.html'e düşer.
    if (!file.absolute.path.startsWith(root.absolute.path) || !file.existsSync()) {
      file = File('${root.path}/index.html');
    }
    final dot = file.path.lastIndexOf('.');
    final ext = dot >= 0 ? file.path.substring(dot).toLowerCase() : '';
    req.response.headers.contentType =
        ContentType.parse(_types[ext] ?? 'application/octet-stream');
    await req.response.addStream(file.openRead());
    await req.response.close();
  }
}
