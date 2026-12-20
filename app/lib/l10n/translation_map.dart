import 'dart:ui';

import 'package:oasx/l10n/base_messages.dart';

// 纯数据翻译表：内置基础词条打底，OTA 词条叠加在上面。key 已含 `context::` 前缀；查找链。 见 docs/openspec/changes/dynamic-l10n/design.md
final class TranslationMap {
  TranslationMap([Map<Locale, Map<String, String>>? base])
    : _tables = {
        for (final entry in (base ?? baseMessages).entries)
          entry.key: Map<String, String>.from(entry.value),
      };

  final Map<Locale, Map<String, String>> _tables;

  Iterable<Locale> get locales => _tables.keys;

  Map<String, String> table(Locale locale) =>
      _tables[locale] ?? const <String, String>{};

  // 按 locale 选表，再在表内按 `context::key` → 裸 key → key 本身查找。 见 docs/openspec/changes/dynamic-l10n/design.md
  String lookup(String key, Locale locale, [String? context]) {
    for (final candidate in _localeCandidates(locale)) {
      final table = _tables[candidate];
      if (table == null) continue;
      if (context != null) {
        final contextual = table['$context::$key'];
        if (contextual != null) return contextual;
      }
      final value = table[key];
      if (value != null) return value;
    }
    return key;
  }

  // OTA 增量合并：新 key 写入，已有 key 覆盖。 见 docs/openspec/changes/dynamic-l10n/design.md
  void merge(Locale locale, Map<String, String> entries) {
    _tables.putIfAbsent(locale, () => <String, String>{}).addAll(entries);
  }

  // 老实现的英文兜底：未译文的 key 下划线转空格、首字母大写。 见 docs/openspec/changes/dynamic-l10n/design.md
  Map<String, String> convertCnToUsMap() {
    const chinese = Locale('zh', 'CN');
    return {for (final key in table(chinese).keys) key: _englishFromKey(key)};
  }

  List<Locale> _localeCandidates(Locale locale) {
    return <Locale>{
      Locale(locale.languageCode, locale.countryCode),
      Locale(locale.languageCode),
      fallbackLocale,
      Locale(fallbackLocale.languageCode),
    }.toList();
  }

  String _englishFromKey(String key) {
    final segments = key.split('::');
    final spaced = segments.last.replaceAll('_', ' ');
    if (spaced.isEmpty) return spaced;
    return spaced[0].toUpperCase() + spaced.substring(1);
  }
}

// 门面与启动控制器之间的窄接口。只有 `LocaleController` 会 [install]；业务代码通过 `String.tr` / `appL10n` 读取当前表。不引入 InheritedWidget，刷新由 Riverpod 负责。 见 docs/openspec/changes/dynamic-l10n/design.md
abstract final class L10nBinding {
  static final RegExp contextPattern = RegExp(r'^[A-Za-z0-9_]+$');

  static TranslationMap _map = TranslationMap();
  static Locale _locale = fallbackLocale;

  static Locale get locale => _locale;

  static TranslationMap get map => _map;

  static void install(TranslationMap map, Locale locale) {
    _map = map;
    _locale = locale;
  }

  static String lookup(String key, [String? context]) {
    if (context != null && !contextPattern.hasMatch(context)) {
      throw ArgumentError.value(context, 'context', 'context 只允许字母、数字和下划线');
    }
    return _map.lookup(key, _locale, context);
  }
}
