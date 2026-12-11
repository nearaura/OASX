import 'dart:io';
import 'dart:isolate';

Future<void> main() async {
  final library = await Isolate.resolvePackageUri(
    Uri.parse('package:drift/drift.dart'),
  );
  if (library == null) {
    throw StateError('请先运行 flutter pub get');
  }
  final drift = library.resolve('../');
  await File.fromUri(drift.resolve('drift_worker.js'))
      .copy('web/drift_worker.js');
  await File.fromUri(drift.resolve('extension/devtools/build/sqlite3.wasm'))
      .copy('web/sqlite3.wasm');
}
