// Packs the web version for a computer without Flutter (e.g. a laptop):
// unzip, double-click KukMapa.exe, the map opens in the browser. Offline.
//
// Usage (from the project root, Windows):
//   dart run tools/pack_web.dart
//
// Builds the web release as a presentation build (demo walk button and
// debug panel),
// compiles tools/serve_web.dart to KukMapa.exe and writes
// build/share/KukMapa-web.zip.
// ignore_for_file: avoid_print

import 'dart:io';

const _out = 'build/share/KukMapa';
const _zip = 'build/share/KukMapa-web.zip';

const _readme = '''
Kuk Mapa - web verzija (radni demo, bez interneta)

1. Raspakuj cijeli folder (ne pokreci iz zip-a).
2. Dupli klik na KukMapa.exe. Otvori se crni prozor i browser sa mapom.
   Ako se browser ne otvori: upisi http://localhost:8080
3. Kraj: zatvori crni prozor.

Ako Windows kaze "Windows protected your PC": More info -> Run anyway.

Demo: dugme "Demo setnja" dolje desno - avatar prosece platoom. Ponovo: Zaustavi demo.
Map data (c) OpenStreetMap contributors.
''';

Future<void> main() async {
  if (!Platform.isWindows) {
    stderr.writeln('This packs a Windows exe; run it on Windows.');
    exit(64);
  }
  await _run('flutter', [
    'build',
    'web',
    '--release',
    '--dart-define=DEMO=true',
  ]);

  final out = Directory(_out);
  if (out.existsSync()) out.deleteSync(recursive: true);
  out.createSync(recursive: true);
  await _run('dart', [
    'compile',
    'exe',
    'tools/serve_web.dart',
    '-o',
    '$_out/server.exe',
  ]);
  // dart compile writes the name in lower case; set the visible one.
  File('$_out/server.exe').renameSync('$_out/KukMapa.exe');
  _copyDir(Directory('build/web'), Directory('$_out/web'));
  File('$_out/PROCITAJ.txt')
      .writeAsStringSync(_readme.replaceAll('\n', '\r\n'));

  final zip = File(_zip);
  if (zip.existsSync()) zip.deleteSync();
  // Windows' own tar (not Git's GNU tar) writes zip archives with -a.
  final tar = '${Platform.environment['SystemRoot']}/System32/tar.exe';
  await _run(tar, [
    '-a',
    '-c',
    '-f',
    'KukMapa-web.zip',
    'KukMapa',
  ], cwd: out.parent.path);
  print(
    'Done: ${zip.path} (${(zip.lengthSync() / 1e6).toStringAsFixed(1)} MB)',
  );
}

Future<void> _run(String cmd, List<String> args, {String? cwd}) async {
  print('> $cmd ${args.join(' ')}');
  final p = await Process.start(
    cmd,
    args,
    runInShell: true,
    workingDirectory: cwd,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await p.exitCode;
  if (code != 0) {
    stderr.writeln('$cmd failed ($code)');
    exit(code);
  }
}

void _copyDir(Directory from, Directory to) {
  for (final e in from.listSync(recursive: true)) {
    final rel = e.path.substring(from.path.length + 1);
    if (e is Directory) {
      Directory('${to.path}/$rel').createSync(recursive: true);
    } else if (e is File) {
      final target = File('${to.path}/$rel');
      target.parent.createSync(recursive: true);
      e.copySync(target.path);
    }
  }
}
