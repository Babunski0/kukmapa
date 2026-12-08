// Serves the web build (build/web) so the app opens in a browser.
//
// Usage (from the project root, after `flutter build web ...`, see README):
//   dart run tools/serve_web.dart [--lan] [--port 8080]
//
// Without --lan only this computer can open it (http://localhost:8080).
// With --lan phones on the same Wi-Fi can open it too, at the address the
// script prints; Windows may ask once to allow it through the firewall.
// Read-only: serves files from build/web and nothing else.
// ignore_for_file: avoid_print

import 'dart:io';

const _root = 'build/web';

const _types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.css': 'text/css',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.wasm': 'application/wasm',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.gpx': 'application/gpx+xml',
  '.geojson': 'application/geo+json',
};

Future<void> main(List<String> args) async {
  final lan = args.contains('--lan');
  final portAt = args.indexOf('--port');
  final port = portAt >= 0 && portAt + 1 < args.length
      ? int.tryParse(args[portAt + 1])
      : 8080;
  if (port == null) {
    print('Usage: dart run tools/serve_web.dart [--lan] [--port 8080]');
    exit(64);
  }
  final root = Directory(_root);
  if (!File('$_root/index.html').existsSync()) {
    stderr.writeln('No $_root/index.html: run `flutter build web` first.');
    exit(66);
  }
  final rootPath = root.absolute.uri.normalizePath().toFilePath();

  final server = await HttpServer.bind(
    lan ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4,
    port,
  );
  print('Open in a browser: http://localhost:$port');
  if (lan) {
    for (final nic in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      for (final a in nic.addresses) {
        print('  on the same Wi-Fi: http://${a.address}:$port  (${nic.name})');
      }
    }
  }
  print('Stop with Ctrl+C.');

  await for (final request in server) {
    final response = request.response;
    if (request.method != 'GET' && request.method != 'HEAD') {
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      continue;
    }
    var path = Uri.decodeComponent(request.uri.path);
    if (path.endsWith('/')) path += 'index.html';
    final file = File(
      root.absolute.uri.resolve('.$path').normalizePath().toFilePath(),
    );
    // Never serve anything outside build/web.
    if (!file.path.startsWith(rootPath) || !file.existsSync()) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      continue;
    }
    final dot = file.path.lastIndexOf('.');
    response.headers
      ..set(
        HttpHeaders.contentTypeHeader,
        _types[file.path.substring(dot).toLowerCase()] ??
            'application/octet-stream',
      )
      ..set(HttpHeaders.cacheControlHeader, 'no-cache');
    if (request.method == 'GET') {
      await response.addStream(file.openRead());
    }
    await response.close();
  }
}
