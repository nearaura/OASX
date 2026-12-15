import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';

/// 本地基础翻译必须所有语言一起做，不允许只做中文，见
/// `docs/openspec/changes/dynamic-l10n/specs/dynamic-l10n/spec.md`
/// 「内置基础翻译表必须所有语言 key 对齐」。
void main() {
  test('所有语言的基础 key 集合完全一致', () {
    expect(baseMessages, isNotEmpty);
    final reference = baseMessages.values.first.keys.toList()..sort();
    for (final entry in baseMessages.entries) {
      final actual = entry.value.keys.toList()..sort();
      final missing = reference.toSet().difference(actual.toSet());
      final extra = actual.toSet().difference(reference.toSet());
      expect(
        actual,
        reference,
        reason: '${entry.key} 的 key 与其他语言不一致：缺 $missing，多 $extra',
      );
    }
  });

  test('只给一种语言加 key 会被发现', () {
    final broken = <String, Map<String, String>>{
      for (final entry in baseMessages.entries)
        entry.key.toString(): Map<String, String>.from(entry.value),
    };
    broken.values.first['onlyOneLocale'] = '仅一种语言';
    final sets = broken.values.map((table) => table.keys.toSet()).toList();
    expect(sets.first == sets.last, isFalse);
  });
}
