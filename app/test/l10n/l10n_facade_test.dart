import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/l10n/translation_map.dart';

void main() {
  late TranslationMap map;

  setUp(() {
    map = TranslationMap();
    L10nBinding.install(map, const Locale('zh', 'CN'));
  });

  test('链式调用取当前语言译文', () {
    expect('stateWallpaper'.tr(), '壁纸取色');
    expect(appL10n.stateWallpaper, '壁纸取色');
    expect(AppLocale.languageCode, 'zh');

    L10nBinding.install(map, const Locale('en', 'US'));
    expect('stateWallpaper'.tr(), 'Wallpaper');
    expect(appL10n.stateWallpaper, 'Wallpaper');
    expect(AppLocale.languageCode, 'en');
    expect(AppLocale.isEnglish, isTrue);
  });

  test('带 context 的链式调用', () {
    map.merge(const Locale('zh', 'CN'), {'dialog::save': '确认保存', 'save': '保存'});
    expect('save'.tr('dialog'), '确认保存');
    expect('save'.tr(), '保存');
  });

  test('非法 context 明确抛错，不静默兜底', () {
    for (final context in <String>[
      '',
      'dialog::save',
      'my-dialog',
      'my dialog',
      'a.b',
    ]) {
      expect(() => 'save'.tr(context), throwsArgumentError, reason: context);
    }
  });

  test('大小写敏感，Dialog 与 dialog 是不同 context', () {
    map.merge(const Locale('zh', 'CN'), {'dialog::save': '确认保存'});
    expect('save'.tr('Dialog'), 'save');
  });
}
