import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';

// 临时探针：在真机/浏览器里跑一遍 PlatformCredentialStore，打印读写结果。 见 docs/openspec/changes/performance-measurement/design.md
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  try {
    await _runProbe(container.read(credentialStoreProvider));
  } finally {
    container.dispose();
  }
}

Future<void> _runProbe(CredentialStore store) async {
  final results = <String>[];
  await store.write('probe.token', 'secret-value');
  results.add('first=${await store.read('probe.token')}');
  await store.write('probe.token', 'updated-value');
  results.add('updated=${await store.read('probe.token')}');
  await store.delete('probe.token');
  results.add('afterDelete=${await store.read('probe.token')}');
  final line = 'CREDPROBE ${results.join(' ')}';
  // ignore: avoid_print
  print(line);
  runApp(Directionality(textDirection: TextDirection.ltr, child: Text(line))); // ignore: riverpod_lint/missing_provider_scope
}
