import 'dart:ui' show Locale;

import 'package:oasx/l10n/translation_map.dart';

// 业务代码读取翻译的唯一入口。有 BuildContext 与无 BuildContext 的场景都用同一个全局入口；刷新由 Riverpod 的 `localeControllerProvider` / `l10nRevisionProvider` 驱动。 见 docs/openspec/changes/dynamic-l10n/design.md
extension L10nStrings on String {
  // 取当前语言的译文。[context] 只允许字母、数字和下划线，大小写敏感。 见 docs/openspec/changes/dynamic-l10n/design.md
  String tr([String? context]) => L10nBinding.lookup(this, context);
}

abstract final class AppLocale {
  static String get languageCode => L10nBinding.locale.languageCode;

  static bool get isEnglish => languageCode == 'en';

  // 按指定语言取词条，不跟随当前界面语言；给同时保存中英文的展示数据用。 见 docs/openspec/changes/dynamic-l10n/design.md
  static String text(String languageCode, String key) => L10nBinding.map.lookup(
    key,
    languageCode == 'en' ? const Locale('en', 'US') : const Locale('zh', 'CN'),
  );
}

const appL10n = ThemeL10n();

class ThemeL10n {
  const ThemeL10n();

  String get phoneAccentMist => L10nBinding.lookup('phoneAccentMist');
  String get phoneAccentDaiqing => L10nBinding.lookup('phoneAccentDaiqing');
  String get phoneAccentDusk => L10nBinding.lookup('phoneAccentDusk');
  String get phoneAccentTurquoise => L10nBinding.lookup('phoneAccentTurquoise');
  String get phoneAccentAmber => L10nBinding.lookup('phoneAccentAmber');
  String get phoneAccentGraphite => L10nBinding.lookup('phoneAccentGraphite');
  String get phoneAccentCustom => L10nBinding.lookup('phoneAccentCustom');
  String get stateWallpaper => L10nBinding.lookup('stateWallpaper');
}
