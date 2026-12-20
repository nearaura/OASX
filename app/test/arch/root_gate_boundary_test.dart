import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('入口选择归根门，路由不写死实例', () {
    final app = File('lib/app.dart').readAsStringSync();
    expect(app, isNot(contains('RootGate.resolve')));
    expect(app, isNot(contains('EntryScreen.')));
    expect(app, contains('buildGateDeepLink'));
    final router = File('lib/ui/skeleton/router/app_router.dart')
        .readAsStringSync();
    expect(
      RegExp(r'''redirectTo:\s*['"]instances/''').hasMatch(router),
      isFalse,
    );
    expect(File('lib/ui/skeleton/root_gate.dart').existsSync(), isFalse);
    expect(File('lib/ui/skeleton/storage_gate.dart').existsSync(), isFalse);
    expect(File('lib/ui/skeleton/l10n_gate.dart').existsSync(), isFalse);
  });

  test('判定纯函数只依赖 Dart SDK', () {
    final source = File('lib/ui/skeleton/gate/gate.dart').readAsStringSync();
    final imports = RegExp(r'''(?:import|export)\s+['"]([^'"]+)''')
        .allMatches(source)
        .map((match) => match.group(1)!);
    expect(imports.where((uri) => !uri.startsWith('dart:')), isEmpty);
  });
}
