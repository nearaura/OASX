import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:riverpod/experimental/persist.dart';

class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system});

  final ThemeMode themeMode;
}

/// 明暗模式。持久化走 Riverpod `persist` + `kv` 表，读是异步的：首帧用默认值，
/// 恢复完成后由 `persist` 设置 state。见
/// `docs/openspec/changes/storage-architecture/design.md`「Riverpod persistence」。
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    persist(
      ref.watch(jsonSqlStorageProvider),
      key: AppearancePreferences.themeMode,
      encode: (settings) => settings.themeMode.name,
      decode: (encoded) => AppSettings(
        themeMode: ThemeMode.values.asNameMap()[encoded] ?? ThemeMode.system,
      ),
      options: const StorageOptions(destroyKey: AppearancePreferences.version),
    );
    return const AppSettings();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = AppSettings(themeMode: mode);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

final showStatusTagProvider = NotifierProvider<ShowStatusTag, bool>(
  ShowStatusTag.new,
);

class ShowStatusTag extends Notifier<bool> {
  @override
  bool build() => true;
  void setVisible(bool visible) => state = visible;
}
