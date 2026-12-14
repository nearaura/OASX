import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/translation_map.dart';

void main() {
  late TranslationMap map;

  setUp(() {
    map = TranslationMap();
    L10nBinding.install(map, const Locale('zh', 'CN'));
  });

  test('复合 key 精确命中', () {
    map.merge(const Locale('zh', 'CN'), {'save': '保存', 'dialog::save': '确认保存'});
    expect('save'.trFor(const Locale('zh', 'CN'), 'dialog'), '确认保存');
  });

  test('context 未命中时裸 key 优先，且不受其他 context 影响', () {
    map.merge(const Locale('zh', 'CN'), {'save': '保存', 'dialog::save': '确认保存'});
    expect('save'.trFor(const Locale('zh', 'CN'), 'toolbar'), '保存');
    expect('save'.trFor(const Locale('zh', 'CN')), '保存');
  });

  test('裸 key 也没有时返回 key 本身', () {
    expect(
      'missing_key'.trFor(const Locale('zh', 'CN'), 'dialog'),
      'missing_key',
    );
  });

  test('大小写敏感的 context 不互相命中', () {
    map.merge(const Locale('zh', 'CN'), {'dialog::save': '确认保存'});
    expect('save'.trFor(const Locale('zh', 'CN'), 'Dialog'), 'save');
  });

  test('相似语言与 fallbackLocale 回退', () {
    expect(map.lookup('stateWallpaper', const Locale('zh', 'TW')), '壁纸取色');
    expect(map.lookup('stateWallpaper', const Locale('fr', 'FR')), '壁纸取色');
  });

  test('OTA 合并新增 key 并覆盖已有 value', () {
    map.merge(const Locale('zh', 'CN'), {'stateWallpaper': '旧值'});
    expect(map.lookup('stateWallpaper', const Locale('zh', 'CN')), '旧值');
    map.merge(const Locale('zh', 'CN'), {
      'stateWallpaper': '新值',
      'newKey': '新词条',
    });
    expect(map.lookup('stateWallpaper', const Locale('zh', 'CN')), '新值');
    expect(map.lookup('newKey', const Locale('zh', 'CN')), '新词条');
  });

  test('英文兜底把 key 下划线转空格并首字母大写', () {
    final english = map.convertCnToUsMap();
    expect(english['phoneAccentMist'], 'PhoneAccentMist');
  });
}

extension on String {
  String trFor(Locale locale, [String? context]) =>
      L10nBinding.map.lookup(this, locale, context);
}
