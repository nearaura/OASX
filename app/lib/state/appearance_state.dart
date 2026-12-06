import 'package:dynamic_color/dynamic_color.dart';
import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../themes/theme_pack.dart';
import '../themes/builtin_themes.dart';
import '../themes/theme_library.dart';
import '../themes/theme_pack_validator.dart';

final showStatusTagProvider = NotifierProvider<ShowStatusTag, bool>(
  ShowStatusTag.new,
);

class ShowStatusTag extends Notifier<bool> {
  @override
  bool build() => true;

  void setVisible(bool visible) => state = visible;
}

final preferencesProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);
final appearanceProvider =
    AsyncNotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );

class AppearanceSettings {
  const AppearanceSettings({
    this.mode = 'system',
    this.preset = 'mist',
    this.hue = 267,
    this.material = SurfacePreset.glass,
    this.themeId,
    this.installed,
    this.fonts = const {},
    this.problem,
  });
  final String mode, preset;
  final double hue;
  final SurfacePreset material;
  final String? themeId, problem;
  final InstalledTheme? installed;
  final Map<String, String> fonts;
  ThemePack get pack =>
      installed?.pack ??
      builtInThemes[themeId] ??
      ThemePack.parse({'schema': 1, 'id': 'accent', 'name': '自定义配色'});
  Map<String, Object?> toJson() => {
    'mode': mode,
    'preset': preset,
    'hue': hue,
    'material': material.name,
    'themeId': themeId,
  };
}

class AppearanceController extends AsyncNotifier<AppearanceSettings> {
  late SharedPreferences _preferences;
  static const key = 'oasx.appearance';
  @override
  Future<AppearanceSettings> build() async {
    _preferences = await ref.watch(preferencesProvider.future);
    final text = _preferences.getString(key);
    if (text == null) return const AppearanceSettings();
    try {
      final raw = jsonDecode(text) as Map<String, dynamic>;
      return await _create(
        mode: raw['mode'] as String? ?? 'system',
        preset: raw['preset'] as String? ?? 'mist',
        hue: (raw['hue'] as num?)?.toDouble() ?? 267,
        material: SurfacePreset.values.byName(
          raw['material'] as String? ?? 'glass',
        ),
        id: raw['themeId'] as String?,
      );
    } on FormatException catch (e) {
      return AppearanceSettings(problem: e.message);
    }
  }

  Future<AppearanceSettings> _create({
    required String mode,
    required String preset,
    required double hue,
    required SurfacePreset material,
    String? id,
  }) async {
    InstalledTheme? installed;
    if (id != null && id.startsWith('user:')) {
      installed = await ThemeLibrary(_preferences).load(id.substring(5));
    }
    final fonts = <String, String>{};
    if (installed != null) {
      for (final asset in installed.pack.fontAssets) {
        final bytes = installed.assets[asset]!;
        final name =
            'oasx-${installed.pack.id}-$asset-${Object.hashAll(bytes)}';
        final loader = FontLoader(name)
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        fonts[asset] = name;
      }
    }
    return AppearanceSettings(
      mode: mode,
      preset: preset,
      hue: hue,
      material: material,
      themeId: id,
      installed: installed,
      fonts: fonts,
    );
  }

  Future<void> change({
    String? mode,
    String? preset,
    double? hue,
    SurfacePreset? material,
    String? themeId,
    bool clearTheme = false,
  }) async {
    final current = state.requireValue;
    final next = await _create(
      mode: mode ?? current.mode,
      preset: preset ?? current.preset,
      hue: hue ?? current.hue,
      material: material ?? current.material,
      id: clearTheme || preset != null ? null : themeId ?? current.themeId,
    );
    if (!await _preferences.setString(key, jsonEncode(next.toJson()))) {
      throw StateError('外观保存失败');
    }
    state = AsyncData(next);
  }

  Future<void> importTheme(Uint8List bytes) async {
    final theme = await ThemeLibrary(_preferences).install(bytes);
    await change(themeId: 'user:${theme.pack.id}');
  }

  Future<void> removeTheme(String id) async {
    if (state.requireValue.themeId == 'user:$id') {
      await change(clearTheme: true);
    }
    await ThemeLibrary(_preferences).remove(id);
  }
}

final wallpaperColorProvider = FutureProvider<Color?>((ref) async {
  final lifecycle = AppLifecycleListener(onResume: () => ref.invalidateSelf());
  ref.onDispose(lifecycle.dispose);
  final palette = await DynamicColorPlugin.getCorePalette();
  return palette == null ? null : Color(palette.primary.get(50));
});
