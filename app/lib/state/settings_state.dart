import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:riverpod/experimental/persist.dart';

// 液态玻璃渲染档位。 见 docs/openspec/changes/theme/code-structure.md
enum GlassRenderMode {
  // 跟随平台能力：移动端走 premium，桌面端走 standard。 见 docs/openspec/changes/theme/code-structure.md
  auto,

  // 强制 premium 多通道着色器（首次编译有卡顿，Windows 上尤其明显）。 见 docs/openspec/changes/theme/code-structure.md
  premium,

  // 强制 standard 轻量着色器。 见 docs/openspec/changes/theme/code-structure.md
  standard,
}

enum WideMenuPlacement { left, top }

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.glassRenderMode = GlassRenderMode.auto,
    this.pageTransitionStyle = PageTransitionStyle.fadeThrough,
    this.wideMenuPlacement = WideMenuPlacement.left,
  });

  final ThemeMode themeMode;
  final GlassRenderMode glassRenderMode;
  final PageTransitionStyle pageTransitionStyle;
  final WideMenuPlacement wideMenuPlacement;
}

// 明暗模式与玻璃渲染档位。持久化走 Riverpod `persist` + `kv` 表，读是异步的：首帧用默认值，恢复完成后由 `persist` 设置 state。 见 docs/openspec/changes/storage-architecture/design.md
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    persist(
      ref.watch(jsonSqlStorageProvider),
      key: AppearancePreferences.themeMode,
      encode: (settings) => jsonEncode({
        'themeMode': settings.themeMode.name,
        'glassRenderMode': settings.glassRenderMode.name,
        'pageTransitionStyle': settings.pageTransitionStyle.name,
        'wideMenuPlacement': settings.wideMenuPlacement.name,
      }),
      decode: _decodeSettings,
      options: const StorageOptions(destroyKey: AppearancePreferences.version),
    );
    return const AppSettings();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = AppSettings(
      themeMode: mode,
      glassRenderMode: state.glassRenderMode,
      pageTransitionStyle: state.pageTransitionStyle,
      wideMenuPlacement: state.wideMenuPlacement,
    );
  }

  Future<void> setGlassRenderMode(GlassRenderMode mode) async {
    state = AppSettings(
      themeMode: state.themeMode,
      glassRenderMode: mode,
      pageTransitionStyle: state.pageTransitionStyle,
      wideMenuPlacement: state.wideMenuPlacement,
    );
  }

  Future<void> setPageTransitionStyle(PageTransitionStyle style) async {
    state = AppSettings(
      themeMode: state.themeMode,
      glassRenderMode: state.glassRenderMode,
      pageTransitionStyle: style,
      wideMenuPlacement: state.wideMenuPlacement,
    );
  }

  Future<void> setWideMenuPlacement(WideMenuPlacement placement) async {
    state = AppSettings(
      themeMode: state.themeMode,
      glassRenderMode: state.glassRenderMode,
      pageTransitionStyle: state.pageTransitionStyle,
      wideMenuPlacement: placement,
    );
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

AppSettings _decodeSettings(String encoded) {
  final legacy = ThemeMode.values.asNameMap()[encoded];
  if (legacy != null) return AppSettings(themeMode: legacy);
  try {
    final raw = jsonDecode(encoded);
    if (raw is Map) {
      return AppSettings(
        themeMode:
            ThemeMode.values.asNameMap()[raw['themeMode']] ?? ThemeMode.system,
        glassRenderMode:
            GlassRenderMode.values.asNameMap()[raw['glassRenderMode']] ??
            GlassRenderMode.auto,
        pageTransitionStyle:
            PageTransitionStyle.values
                .asNameMap()[raw['pageTransitionStyle']] ??
            PageTransitionStyle.fadeThrough,
        wideMenuPlacement:
            WideMenuPlacement.values.asNameMap()[raw['wideMenuPlacement']] ??
            WideMenuPlacement.left,
      );
    }
  } on FormatException {
    return const AppSettings();
  }
  return const AppSettings();
}

// 根门在设置恢复完成前读取同一份记录；destroyKey 不匹配或已过期的记录视为不存在。 见 docs/openspec/changes/root-gate/design.md$3.1
Future<GlassRenderMode?> readPersistedGlassRenderMode(WidgetRef ref) async {
  final storage = await ref.read(jsonSqlStorageProvider);
  final record = await storage.read(AppearancePreferences.themeMode);
  if (record == null || record.destroyKey != AppearancePreferences.version) {
    return null;
  }
  final expireAt = record.expireAt;
  if (expireAt != null && expireAt.isBefore(DateTime.now())) return null;
  return _decodeSettings(record.data).glassRenderMode;
}
