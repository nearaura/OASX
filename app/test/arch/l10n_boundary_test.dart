// l10n 域的机器守卫，规则。 见 docs/openspec/changes/dynamic-l10n/design.md
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _internalImports = <String>{
  'translation_map.dart',
  'locale_provider.dart',
  'base_messages.dart',
  'oas_translation_source.dart',
  'connection_probe.dart',
};

const _bannedInL10n = <String>{
  'package:get/get.dart',
  'package:get/',
  'localizationsDelegates',
  'Localizations.of',
  'package:oasx/store/blob_store',
  'supportRoot',
  'File.writeAsString',
};

void main() {
  final lib = Directory('lib');

  test('业务代码只 import l10n 门面，启动门闩除外', () {
    final violations = <String>[];
    for (final file in _dartFiles(lib)) {
      final relative = _relative(file, lib);
      if (relative.startsWith('l10n/') ||
          relative == 'ui/skeleton/gate/l10n_gate.dart') {
        continue;
      }
      final source = file.readAsStringSync();
      for (final name in _internalImports) {
        if (source.contains('package:oasx/l10n/$name')) {
          violations.add('$relative -> $name');
        }
      }
    }
    expect(violations..sort(), isEmpty);
  });

  test('含 .tr() 的 Provider 必须订阅 l10nRevisionProvider', () {
    final violations = <String>[];
    for (final file in _dartFiles(lib)) {
      final relative = _relative(file, lib);
      if (relative.startsWith('l10n/')) continue;
      final source = file.readAsStringSync();
      for (final expression in _providerExpressions(source)) {
        if (!expression.contains('.tr()')) continue;
        if (!expression.contains('l10nRevisionProvider')) {
          violations.add(relative);
        }
      }
    }
    expect(violations..sort(), isEmpty);
  });

  test('l10n 不依赖 GetX、Flutter 本地化体系与 store 内部实现', () {
    final violations = <String>[];
    for (final file in _dartFiles(Directory('lib/l10n'))) {
      final source = file.readAsStringSync();
      for (final banned in _bannedInL10n) {
        if (source.contains(banned)) {
          violations.add('${_relative(file, lib)} -> $banned');
        }
      }
    }
    expect(violations..sort(), isEmpty);
  });

  test('OTA 写盘走 BlobStore 原子接口，不自写文件或路径常量', () {
    final source = File('lib/l10n/locale_provider.dart').readAsStringSync();
    expect(source, contains('blobStoreProvider'));
    expect(source, contains('writeFolder(\'i18n\''));
    expect(RegExp(r'\bFile\s*\(').hasMatch(source), isFalse);
    expect(source.contains("'i18n/"), isTrue);
  });

  test('基础表对齐测试存在且覆盖"只做中文"反例', () {
    final parity = File('test/l10n/base_key_parity_test.dart')
        .readAsStringSync();
    expect(parity, contains('baseMessages'));
    expect(parity, contains('onlyOneLocale'));
  });

  test('禁止硬编码中文与缓存译文规则已挂载且为 WARNING', () {
    final options = File('analysis_options.yaml').readAsStringSync();
    expect(options, contains('no_hardcoded_chinese: true'));
    expect(options, contains('no_cached_translation: true'));
    for (final name in ['no_hardcoded_chinese', 'no_cached_translation']) {
      final rule = File('../packages/style_lints/lib/src/$name.dart')
          .readAsStringSync();
      expect(rule, contains('DiagnosticSeverity.WARNING'), reason: name);
    }
  });

  test('取当前语言不依赖 Flutter Localizations', () {
    final violations = <String>[];
    for (final file in _dartFiles(lib)) {
      if (file.readAsStringSync().contains('Localizations.localeOf')) {
        violations.add(_relative(file, lib));
      }
    }
    expect(
      violations..sort(),
      isEmpty,
      reason:
          '本应用不走 Flutter 本地化体系，Localizations.localeOf 恒返回默认 en_US；'
          '取当前语言用 AppLocale.languageCode。',
    );
  });
}

// 提取 `= Provider...(...)` 的构造表达式，避免文件级扫描误伤同文件里的 widget 译文。 见 docs/openspec/changes/dynamic-l10n/design.md
Iterable<String> _providerExpressions(String source) sync* {
  const start = '= Provider';
  var index = 0;
  while (true) {
    final at = source.indexOf(start, index);
    if (at < 0) return;
    var depth = 0;
    var began = false;
    var end = at;
    for (var i = at + start.length; i < source.length; i++) {
      final ch = source[i];
      if (ch == '(' || ch == '{' || ch == '[') {
        depth++;
        began = true;
      } else if (ch == ')' || ch == '}' || ch == ']') {
        depth--;
        if (began && depth == 0) {
          end = i + 1;
          break;
        }
      }
    }
    yield source.substring(at, end);
    index = end > at ? end : at + start.length;
  }
}

List<File> _dartFiles(Directory dir) {
  if (!dir.existsSync()) return const <File>[];
  return dir
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

String _relative(File file, Directory root) =>
    p.relative(file.path, from: root.path).replaceAll('\\', '/');
