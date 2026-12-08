import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system, this.loaded = false});
  final ThemeMode themeMode;
  final bool loaded;
  AppSettings copyWith({ThemeMode? themeMode, bool? loaded}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    loaded: loaded ?? this.loaded,
  );
}

class SettingsController extends Notifier<AppSettings> {
  static const _themeKey = 'theme_mode';
  late Future<void> _loaded;
  @override
  AppSettings build() {
    _loaded = _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      themeMode:
          ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ??
          ThemeMode.system,
      loaded: true,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _loaded;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
    state = state.copyWith(themeMode: mode);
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
