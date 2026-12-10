import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/themes/accent.dart';
import 'package:oasx/themes/theme_pack.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'pack owns colors and exiting restores the saved custom selection',
    () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final a = c.read(appearanceProvider.notifier);
      await a.selectCustom(0xff22aa44);
      final original = c.read(accentProvider);
      await a.selectThemePack('paper');
      expect(c.read(appearanceProvider).customColor, 0xff22aa44);
      expect(c.read(activeThemePackProvider), ThemePack.paper);
      expect(c.read(accentProvider).seed, const Color(0xffa14732));
      await a.selectThemePack(null);
      expect(c.read(accentProvider).seed, original.seed);
      await a.selectThemePack('paper');
      await a.selectPreset('daiqing');
      expect(c.read(activeThemePackProvider), isNull);
      expect(c.read(accentProvider), AppAccent.daiqing);
      final second = ProviderContainer();
      addTearDown(second.dispose);
      second.read(appearanceProvider);
      await Future<void>.delayed(Duration.zero);
      expect(second.read(appearanceProvider).presetId, 'daiqing');
    },
  );
  test('mode persists independently from theme pack choice', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await c.read(appearanceProvider.notifier).selectThemePack('paper');
    expect(c.read(settingsProvider).themeMode, ThemeMode.dark);
    final second = ProviderContainer();
    addTearDown(second.dispose);
    second.read(settingsProvider);
    await Future<void>.delayed(Duration.zero);
    expect(second.read(settingsProvider).themeMode, ThemeMode.dark);
  });
}
