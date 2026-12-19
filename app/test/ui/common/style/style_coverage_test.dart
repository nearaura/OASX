import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// docs/openspec/changes/style-system/styled-widget-mapping.md
void main() {
  test('styled_widget 必需项和选定 exui 基础方法均有可执行效果测试', () {
    final mapping = File(
      '../docs/openspec/changes/style-system/styled-widget-mapping.md',
    ).readAsLinesSync();
    final required = <String>{};
    String? group;
    for (final line in mapping) {
      if (line.startsWith('## ')) {
        group = RegExp(r'^## (Widget|Text|TextSpan|Icon|List)（')
            .firstMatch(line)
            ?.group(1);
      }
      if (group == null || !line.startsWith('| `')) continue;
      final original = line.split('|')[1];
      for (final method in RegExp(
        r'`(\w+)(?:\([^`]*\))?`',
      ).allMatches(original)) {
        required.add('${group}_${method.group(1)}');
      }
    }
    expect(
      required.length,
      82,
      reason: 'styled_widget 0.4.1 的 48 + 16 + 12 + 2 + 4 项',
    );
    required.addAll([
      'Exui_Container',
      'Exui_ClipPath',
      'Exui_IntrinsicWidth',
      'Exui_IntrinsicHeight',
      'Exui_Hero',
    ]);
    final tested = <String>{};
    for (final file in Directory(
      'test/ui/common/style',
    ).listSync().whereType<File>()) {
      if (!file.path.endsWith('_test.dart') ||
          file.path.endsWith('style_coverage_test.dart')) {
        continue;
      }
      final source = file.readAsStringSync();
      for (final tags in RegExp(
        r'tags:\s*const\s*\[([^\]]*)\]',
      ).allMatches(source)) {
        tested.addAll(
          RegExp(r"'([^']+)'")
              .allMatches(tags.group(1)!)
              .map((match) => match.group(1)!),
        );
      }
    }
    expect(required.difference(tested), isEmpty, reason: '映射表中的能力缺少效果测试');
    expect(tested.difference(required), isEmpty, reason: '测试中的能力未登记在映射表');
  });
}
