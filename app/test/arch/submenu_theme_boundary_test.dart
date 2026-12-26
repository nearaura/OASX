import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('task submenu toolbar reads colors from the active theme', () {
    final source = File('lib/ui/submenu/task_definition_menu.dart')
        .readAsStringSync();
    final toolbarStart = source.indexOf('class _TaskToolbar');
    expect(toolbarStart, greaterThanOrEqualTo(0));
    final toolbar = source.substring(toolbarStart);

    expect(toolbar, contains('theme.colorScheme.onSurface'));
    expect(toolbar, isNot(contains('Colors.')));
    expect(toolbar, isNot(matches(RegExp(r'\bColor\('))));
  });
}
