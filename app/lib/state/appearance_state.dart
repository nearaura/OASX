import 'dart:async';
import 'dart:convert';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/accent.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:riverpod/experimental/persist.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 配色从哪来。 见 docs/architecture.md
enum AccentSource {
  // 六套预设之一([AppearanceSettings.presetId])。 见 docs/architecture.md
  preset,

  // 用户挑的颜色([AppearanceSettings.customColor]),过对比度守卫。 见 docs/architecture.md
  custom,

  // 系统壁纸取色(Android 12 起)。 见 docs/architecture.md
  wallpaper,
}

// 外观设置里的配色部分。外观模式(浅 / 深 / 跟随系统)仍在 `settings_state.dart` 的 `themeMode`,只是界面挪到了外观页。 见 docs/architecture.md
class AppearanceSettings {
  const AppearanceSettings({
    this.source = AccentSource.preset,
    this.presetId = 'dusk',
    this.customColor = defaultCustom,
    this.themePackId,
    this.cardFillLight,
    this.cardFillDark,
    this.submenuFillLight,
    this.submenuFillDark,
    this.submenuIconStyle = SubmenuIconStyle.semiBold,
    this.loaded = false,
  });

  final AccentSource source;

  // 最近一次选的预设;切到自定义 / 壁纸再切回来时用。 见 docs/architecture.md
  final String presetId;

  // 自定义色(ARGB),守卫之前的原色。 见 docs/architecture.md
  final int customColor;

  // 当前启用的主题包 ID(内置如 `paper` 或已安装如 `user-xxx`);null 表示默认玻璃主题。 见 docs/architecture.md
  final String? themePackId;

  // 卡片填充透明度的用户覆盖(0–1),按明暗分别保存;null 跟随当前主题。 见 docs/openspec/changes/theme/design.md
  final double? cardFillLight;
  final double? cardFillDark;

  // 子菜单卡片填充透明度的用户覆盖(0–1),按明暗分别保存;null 跟随当前主题。 见 docs/openspec/changes/submenu/design.md
  final double? submenuFillLight;
  final double? submenuFillDark;

  // 子菜单图标选择;全局保存,主题包切换不重置。 见 docs/openspec/changes/submenu/icon-requirements.md
  final SubmenuIconStyle submenuIconStyle;

  // 恢复完成:之前不把配色推给原生通知,免得推一版默认色再改。 见 docs/architecture.md
  final bool loaded;

  // 自定义色的初值:一抹灰调的苔绿(色相 140°),第一次打开时和六套预设 都不撞。 见 docs/architecture.md
  static const defaultCustom = 0xFF5F7A55;

  AppearanceSettings copyWith({
    AccentSource? source,
    String? presetId,
    int? customColor,
    String? themePackId,
    bool clearThemePack = false,
    double? cardFillLight,
    double? cardFillDark,
    double? submenuFillLight,
    double? submenuFillDark,
    SubmenuIconStyle? submenuIconStyle,
    bool? loaded,
  }) => AppearanceSettings(
    source: source ?? this.source,
    presetId: presetId ?? this.presetId,
    customColor: customColor ?? this.customColor,
    themePackId: clearThemePack ? null : (themePackId ?? this.themePackId),
    cardFillLight: cardFillLight ?? this.cardFillLight,
    cardFillDark: cardFillDark ?? this.cardFillDark,
    submenuFillLight: submenuFillLight ?? this.submenuFillLight,
    submenuFillDark: submenuFillDark ?? this.submenuFillDark,
    submenuIconStyle: submenuIconStyle ?? this.submenuIconStyle,
    loaded: loaded ?? this.loaded,
  );

  // 当前明暗的卡片填充覆盖;null 表示跟随主题。 见 docs/openspec/changes/theme/design.md
  double? cardFillFor(Brightness brightness) =>
      brightness == Brightness.dark ? cardFillDark : cardFillLight;

  double? submenuFillFor(Brightness brightness) =>
      brightness == Brightness.dark ? submenuFillDark : submenuFillLight;

  // `kv` 里的形态，缺省字段按默认值补齐。 见 docs/architecture.md
  Map<String, Object?> toJson() => {
    'source': source.name,
    'presetId': presetId,
    'customColor': customColor,
    'themePackId': ?themePackId,
    'cardFillLight': ?cardFillLight,
    'cardFillDark': ?cardFillDark,
    'submenuFillLight': ?submenuFillLight,
    'submenuFillDark': ?submenuFillDark,
    'submenuIconStyle': submenuIconStyle.name,
  };

  factory AppearanceSettings.fromJson(Object? raw) {
    final map = raw is Map ? raw : const <Object?, Object?>{};
    final presetId = map['presetId'];
    final customColor = map['customColor'];
    final themePackId = map['themePackId'];
    final cardFillLight = map['cardFillLight'];
    final cardFillDark = map['cardFillDark'];
    final submenuFillLight = map['submenuFillLight'];
    final submenuFillDark = map['submenuFillDark'];
    final submenuIconStyle = map['submenuIconStyle'];
    final legacyShowSubmenuIcons = map['showSubmenuIcons'];
    final legacyIconStyle = map['iconStyle'];
    return AppearanceSettings(
      source:
          AccentSource.values.asNameMap()[map['source']] ?? AccentSource.preset,
      presetId: presetId is String
          ? AppAccent.preset(presetId).id
          : AppAccent.preset(null).id,
      customColor: customColor is int ? customColor : defaultCustom,
      themePackId: themePackId is String && themePackId.isNotEmpty
          ? themePackId
          : null,
      cardFillLight: _cardFillOpacity(cardFillLight),
      cardFillDark: _cardFillOpacity(cardFillDark),
      submenuFillLight: _cardFillOpacity(submenuFillLight),
      submenuFillDark: _cardFillOpacity(submenuFillDark),
      submenuIconStyle: _submenuIconStyle(
        submenuIconStyle,
        legacyShowSubmenuIcons,
        legacyIconStyle,
      ),
      loaded: true,
    );
  }
}

double? _cardFillOpacity(Object? raw) {
  if (raw is! num) return null;
  return raw.toDouble().clamp(0.0, 1.0).toDouble();
}

SubmenuIconStyle _submenuIconStyle(
  Object? storedStyle,
  Object? legacyShowIcons,
  Object? legacyStyle,
) {
  final current = SubmenuIconStyle.values.asNameMap()[storedStyle];
  if (current != null) return current;
  if (legacyShowIcons == false) return SubmenuIconStyle.none;
  return switch (legacyStyle) {
    'regular' => SubmenuIconStyle.outline,
    'semiBold' => SubmenuIconStyle.semiBold,
    'fill' => SubmenuIconStyle.filled,
    _ => SubmenuIconStyle.semiBold,
  };
}

// 外观设置。持久化走 Riverpod `persist` + `kv` 表，读是异步的：恢复完成后 `persist` 设置 state，`loaded` 随之为 true。 见 docs/architecture.md
class AppearanceController extends Notifier<AppearanceSettings> {
  // 当前配色的浅色主色(ARGB),给原生通知的强调色读 (`DynamicColorPlugin.kt` 的 `ThemeAccent`)。 见 docs/architecture.md
  static const notifyColorKey = 'appearance.notify_color';

  @override
  AppearanceSettings build() {
    final log = ref.read(appLogProvider);
    final restored = persist(
      ref.watch(jsonSqlStorageProvider),
      key: AppearancePreferences.appearance,
      encode: (settings) => jsonEncode(settings.toJson()),
      decode: (encoded) {
        try {
          final settings = AppearanceSettings.fromJson(
            jsonDecode(encoded) as Object?,
          );
          log.record(AppEvent.appearanceLoaded);
          return settings;
        } on FormatException catch (error, stack) {
          log.record(AppEvent.appearanceReadFailed, error: error, stack: stack);
          return const AppearanceSettings(loaded: true);
        }
      },
      options: const StorageOptions(destroyKey: AppearancePreferences.version),
    );
    // 没有可恢复的记录时 decode 不会执行，`loaded` 靠这里放行。 见 docs/architecture.md
    if (restored.future case final future?) {
      unawaited(
        future.whenComplete(() {
          if (ref.mounted) {
            if (!state.loaded) log.record(AppEvent.appearanceLoaded);
            state = state.copyWith(loaded: true);
          }
        }),
      );
    }
    return const AppearanceSettings();
  }

  Future<void> selectPreset(String id) async {
    state = state.copyWith(
      source: AccentSource.preset,
      presetId: id,
      clearThemePack: true,
    );
  }

  // 选中自定义;[color] 给了就同时换颜色(色相条、推荐色)。 见 docs/architecture.md
  Future<void> selectCustom([int? color]) async {
    state = state.copyWith(
      source: AccentSource.custom,
      customColor: color,
      clearThemePack: true,
    );
  }

  Future<void> selectWallpaper() async {
    state = state.copyWith(
      source: AccentSource.wallpaper,
      clearThemePack: true,
    );
  }

  // 启用或退出主题包(传 null 回到常规玻璃主题)。 见 docs/architecture.md
  Future<void> selectThemePack(String? id) async {
    state = state.copyWith(themePackId: id, clearThemePack: id == null);
  }

  // 只切换子菜单图标样式,不改其它外观字段。见 docs/openspec/changes/submenu/icon-requirements.md
  Future<void> selectSubmenuIconStyle(SubmenuIconStyle style) async {
    if (state.submenuIconStyle == style) return;
    state = state.copyWith(submenuIconStyle: style);
  }

  // 关掉跟随壁纸:回到上一次的预设。 见 docs/architecture.md
  Future<void> leaveWallpaper() => selectPreset(state.presetId);

  // 卡片填充只覆盖当前明暗,另一档保留原值。 见 docs/openspec/changes/theme/design.md
  Future<void> setCardFill(Brightness brightness, double opacity) async {
    final value = opacity.clamp(0.0, 1.0).toDouble();
    final current = state.cardFillFor(brightness);
    if (current == value) return;
    state = brightness == Brightness.dark
        ? state.copyWith(cardFillDark: value)
        : state.copyWith(cardFillLight: value);
  }

  // 只覆盖当前明暗的子菜单卡片填充,另一档保留原值。 见 docs/openspec/changes/submenu/design.md
  Future<void> setSubmenuFill(Brightness brightness, double opacity) async {
    final value = opacity.clamp(0.0, 1.0).toDouble();
    final current = state.submenuFillFor(brightness);
    if (current == value) return;
    state = brightness == Brightness.dark
        ? state.copyWith(submenuFillDark: value)
        : state.copyWith(submenuFillLight: value);
  }
}

final appearanceProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );

// 系统的壁纸取色(Android 12+ 的 `system_accent1_*`)。低版本、取不到时为 null,外观页据此整行不显示「跟随壁纸」。 见 docs/architecture.md
class DynamicColorChannel {
  const DynamicColorChannel([
    this._methods = const MethodChannel('oasx/dynamic_color'),
  ]);

  final MethodChannel _methods;

  // 壁纸主色(accent1 的中间调);不支持时 null。 见 docs/architecture.md
  Future<Color?> wallpaperAccent() async {
    try {
      if (_methods.name != 'oasx/dynamic_color') {
        final values = await _methods.invokeMapMethod<String, Object?>(
          'palette',
        );
        final value = values?['accent'] ?? values?['accentLight'];
        return value is int ? Color(value) : null;
      }
      final palette = await DynamicColorPlugin.getCorePalette();
      return palette == null ? null : Color(palette.primary.get(50));
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

final dynamicColorChannelProvider = Provider<DynamicColorChannel>(
  (ref) => const DynamicColorChannel(),
);

// 壁纸主色;App 回到前台时重读(用户可能刚换了壁纸)。 见 docs/architecture.md
final wallpaperAccentProvider = FutureProvider<Color?>((ref) {
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
  return ref.watch(dynamicColorChannelProvider).wallpaperAccent();
});

// 当前生效的主题包(未选择或已卸载时为 null)。 见 docs/architecture.md
final activeThemePackProvider = Provider<ThemePack?>((ref) {
  final id = ref.watch(appearanceProvider.select((s) => s.themePackId));
  if (id == null || id.isEmpty) return null;
  final builtIn = ThemePack.builtInById(id);
  if (builtIn != null) return builtIn;
  return ref.watch(themePackByIdProvider(id)).value;
});

// 当前生效主题包已动态加载的包内字体族映射。 见 docs/architecture.md
final activeThemeFontsProvider = Provider<Map<String, String>>((ref) {
  final id = ref.watch(appearanceProvider.select((s) => s.themePackId));
  if (id == null || id.isEmpty || ThemePack.builtInById(id) != null) {
    return const {};
  }
  return ref.watch(themeLoadedFontsProvider(id)).value ?? const {};
});

// 当前生效的配色。壁纸色还没读到(或读不到)时先用上一次的预设。 见 docs/architecture.md
final accentProvider = Provider<AppAccent>((ref) {
  final s = ref.watch(appearanceProvider);
  final themePack = ref.watch(activeThemePackProvider);
  if (themePack != null) {
    final packAccent = AppAccent.fromThemePack(themePack);
    if (s.loaded) unawaited(_publishNotifyColor(packAccent));
    return packAccent;
  }
  final preset = AppAccent.preset(s.presetId);
  final accent = switch (s.source) {
    AccentSource.preset => preset,
    AccentSource.custom => AppAccent.derive(Color(s.customColor)),
    AccentSource.wallpaper => switch (ref
        .watch(wallpaperAccentProvider)
        .value) {
      final c? => AppAccent.derive(
        c,
        id: AppAccent.wallpaperId,
        label: appL10n.stateWallpaper,
      ),
      null => preset,
    },
  };
  if (s.loaded) unawaited(_publishNotifyColor(accent));
  return accent;
});

int? _published;

// 原生通知读这个值给小图标着色;只在变了时写。 见 docs/architecture.md
Future<void> _publishNotifyColor(AppAccent accent) async {
  final argb = accent.seed.toARGB32();
  if (_published == argb) return;
  _published = argb;
  try {
    await (await SharedPreferences.getInstance()).setInt(
      AppearanceController.notifyColorKey,
      argb,
    );
  } on Object catch (_) {
    // Tests: no backend. 见 docs/architecture.md
  }
}
