import 'dart:convert';

import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 旧 `shared_preferences` 键到 `kv` 的一次性迁移。幂等：新键已有记录时只清旧键；解析不了的旧值留在原处，下次启动再试。秘密值不在迁移范围内——凭据走 `CredentialStore`。 见 docs/openspec/changes/storage-architecture/tasks.md$4
Future<void> migrateLegacyPreferences(StructuredStore store) async {
  final prefs = await SharedPreferences.getInstance();
  await _migrateThemeMode(prefs, store);
  await _migrateAppearance(prefs, store);
  await _migrateWallpaper(prefs, store);
}

const _legacyThemeMode = 'theme_mode';
const _legacyAccentSource = 'appearance.accent_source';
const _legacyPreset = 'appearance.preset';
const _legacyCustomColor = 'appearance.custom_color';
const _legacyThemePack = 'appearance.theme_pack';
const _legacyWallpaper = 'wallpaper_custom';

Future<void> _migrateThemeMode(
  SharedPreferences prefs,
  StructuredStore store,
) async {
  final legacy = prefs.getString(_legacyThemeMode);
  if (legacy == null) return;
  if (await store.read(AppearancePreferences.themeMode) == null) {
    await store.write(
      AppearancePreferences.themeMode,
      legacy,
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
  }
  await prefs.remove(_legacyThemeMode);
}

Future<void> _migrateAppearance(
  SharedPreferences prefs,
  StructuredStore store,
) async {
  final source = prefs.getString(_legacyAccentSource);
  final preset = prefs.getString(_legacyPreset);
  final customColor = prefs.getInt(_legacyCustomColor);
  final themePack = prefs.getString(_legacyThemePack);
  if (source == null &&
      preset == null &&
      customColor == null &&
      themePack == null) {
    return;
  }
  if (await store.read(AppearancePreferences.appearance) == null) {
    await store.write(
      AppearancePreferences.appearance,
      jsonEncode({
        if (source != null) 'source': source,
        if (preset != null) 'presetId': preset,
        if (customColor != null) 'customColor': customColor,
        if (themePack != null && themePack.isNotEmpty) 'themePackId': themePack,
      }),
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
  }
  await prefs.remove(_legacyAccentSource);
  await prefs.remove(_legacyPreset);
  await prefs.remove(_legacyCustomColor);
  await prefs.remove(_legacyThemePack);
}

Future<void> _migrateWallpaper(
  SharedPreferences prefs,
  StructuredStore store,
) async {
  final legacy = prefs.getString(_legacyWallpaper);
  if (legacy == null) return;
  if (await store.read(AppearancePreferences.wallpaper) == null) {
    // 旧值是 JSON；解析不了就保留旧键，等下次启动重试，不写入坏数据。 见 docs/openspec/changes/theme/design.md
    if (!_isJsonObject(legacy)) return;
    await store.write(
      AppearancePreferences.wallpaper,
      legacy,
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
  }
  await prefs.remove(_legacyWallpaper);
}

bool _isJsonObject(String value) {
  try {
    return jsonDecode(value) is Map;
  } on FormatException {
    return false;
  }
}
