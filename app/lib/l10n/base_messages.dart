import 'dart:ui';

/// 随应用发布的基础翻译表。
///
/// 所有语言的 key 集合必须完全一致，由 `test/l10n/base_key_parity_test.dart`
/// 守卫；新增内置词条时不允许只写一种语言。见
/// `docs/openspec/changes/dynamic-l10n/specs/dynamic-l10n/spec.md`
/// 「内置基础翻译表必须所有语言 key 对齐」。
final baseMessages = <Locale, Map<String, String>>{
  const Locale('zh', 'CN'): {
    'phoneAccentMist': '雾蓝',
    'phoneAccentDaiqing': '黛青',
    'phoneAccentDusk': '暮紫',
    'phoneAccentTurquoise': '松石',
    'phoneAccentAmber': '琥珀',
    'phoneAccentGraphite': '石墨',
    'phoneAccentCustom': '自定义',
    'stateWallpaper': '壁纸取色',
  },
  const Locale('en', 'US'): {
    'phoneAccentMist': 'Mist',
    'phoneAccentDaiqing': 'Teal',
    'phoneAccentDusk': 'Dusk',
    'phoneAccentTurquoise': 'Aqua',
    'phoneAccentAmber': 'Amber',
    'phoneAccentGraphite': 'Slate',
    'phoneAccentCustom': 'Custom',
    'stateWallpaper': 'Wallpaper',
  },
};

/// 语言表回退终点。中文优先，和老实现的 `fallbackLocale = zh_CN` 一致。
const fallbackLocale = Locale('zh', 'CN');
