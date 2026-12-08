import 'package:flutter/widgets.dart';

abstract final class AppLocale {
  static bool get isEnglish =>
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'en';
}

const appL10n = ThemeL10n();

class ThemeL10n {
  const ThemeL10n();
  String get phoneAccentMist => AppLocale.isEnglish ? 'Mist' : '雾蓝';
  String get phoneAccentDaiqing => AppLocale.isEnglish ? 'Teal' : '黛青';
  String get phoneAccentDusk => AppLocale.isEnglish ? 'Dusk' : '暮紫';
  String get phoneAccentTurquoise => AppLocale.isEnglish ? 'Aqua' : '松石';
  String get phoneAccentAmber => AppLocale.isEnglish ? 'Amber' : '琥珀';
  String get phoneAccentGraphite => AppLocale.isEnglish ? 'Slate' : '石墨';
  String get phoneAccentCustom => AppLocale.isEnglish ? 'Custom' : '自定义';
  String get stateWallpaper => AppLocale.isEnglish ? 'Wallpaper' : '壁纸取色';
}
