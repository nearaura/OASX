import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/accent.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_pack.dart';

import '../store/support/storage_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ({StructuredStore store, Future<void> Function() close}) database;

  setUp(() {
    database = openTestStructuredStore();
  });
  tearDown(() => database.close());

  // 同一个内存库跨两个容器，等价于重启后读回同一份数据。 见 docs/openspec/changes/theme/design.md
  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [structuredStoreProvider.overrideWithValue(database.store)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('defaults to the dusk preset when nothing is stored', () async {
    final c = container();
    c.read(appearanceProvider);
    await pumpEventQueue();
    expect(c.read(appearanceProvider).presetId, 'dusk');
    expect(c.read(accentProvider), AppAccent.dusk);
  });

  test(
    'pack owns colors and exiting restores the saved custom selection',
    () async {
      final c = container();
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
      await pumpEventQueue();
      final second = container();
      second.read(appearanceProvider);
      await pumpEventQueue();
      expect(second.read(appearanceProvider).presetId, 'daiqing');
      expect(second.read(appearanceProvider).loaded, isTrue);
    },
  );

  test('mode persists independently from theme pack choice', () async {
    final c = container();
    await c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await c.read(appearanceProvider.notifier).selectThemePack('paper');
    expect(c.read(settingsProvider).themeMode, ThemeMode.dark);
    await pumpEventQueue();
    final second = container();
    second.read(settingsProvider);
    await pumpEventQueue();
    expect(second.read(settingsProvider).themeMode, ThemeMode.dark);
  });

  test('card fill persists separately for light and dark', () async {
    final c = container();
    final a = c.read(appearanceProvider.notifier);
    expect(c.read(appearanceProvider).cardFillFor(Brightness.light), isNull);
    expect(c.read(appearanceProvider).cardFillFor(Brightness.dark), isNull);

    await a.setCardFill(Brightness.light, 0.4);
    await a.setCardFill(Brightness.dark, 0.1);
    expect(c.read(appearanceProvider).cardFillFor(Brightness.light), 0.4);
    expect(c.read(appearanceProvider).cardFillFor(Brightness.dark), 0.1);

    await pumpEventQueue();
    final second = container();
    second.read(appearanceProvider);
    await pumpEventQueue();
    expect(second.read(appearanceProvider).cardFillFor(Brightness.light), 0.4);
    expect(second.read(appearanceProvider).cardFillFor(Brightness.dark), 0.1);
  });

  test(
    'submenu fill persists separately from card fill per brightness',
    () async {
      final c = container();
      final actions = c.read(appearanceProvider.notifier);

      await actions.setCardFill(Brightness.light, 0.3);
      await actions.setSubmenuFill(Brightness.light, 0.44);
      await actions.setSubmenuFill(Brightness.dark, 0.12);
      expect(c.read(appearanceProvider).cardFillFor(Brightness.light), 0.3);
      expect(c.read(appearanceProvider).submenuFillFor(Brightness.light), 0.44);
      expect(c.read(appearanceProvider).submenuFillFor(Brightness.dark), 0.12);

      await pumpEventQueue();
      final restored = container();
      restored.read(appearanceProvider);
      await pumpEventQueue();
      expect(
        restored.read(appearanceProvider).cardFillFor(Brightness.light),
        0.3,
      );
      expect(
        restored.read(appearanceProvider).submenuFillFor(Brightness.light),
        0.44,
      );
      expect(
        restored.read(appearanceProvider).submenuFillFor(Brightness.dark),
        0.12,
      );
    },
  );

  test(
    'card fill clamps out-of-range values and ignores non-numeric records',
    () async {
      expect(
        AppearanceSettings.fromJson({'cardFillLight': 2, 'cardFillDark': -1})
            .cardFillLight,
        1.0,
      );
      expect(
        AppearanceSettings.fromJson({'cardFillLight': 2, 'cardFillDark': -1})
            .cardFillDark,
        0.0,
      );
      expect(
        AppearanceSettings.fromJson({'cardFillLight': '0.5'}).cardFillLight,
        isNull,
      );
    },
  );

  test(
    'icon style defaults to SemiBold and persists across restarts',
    () async {
      final c = container();
      expect(
        c.read(appearanceProvider).submenuIconStyle,
        SubmenuIconStyle.semiBold,
      );
      expect(c.read(appearanceProvider).presetId, 'dusk');

      await c
          .read(appearanceProvider.notifier)
          .selectSubmenuIconStyle(SubmenuIconStyle.filled);
      expect(
        c.read(appearanceProvider).submenuIconStyle,
        SubmenuIconStyle.filled,
      );
      expect(c.read(appearanceProvider).presetId, 'dusk');

      await pumpEventQueue();
      final second = container();
      second.read(appearanceProvider);
      await pumpEventQueue();
      expect(
        second.read(appearanceProvider).submenuIconStyle,
        SubmenuIconStyle.filled,
      );
      expect(second.read(appearanceProvider).loaded, isTrue);
    },
  );

  test('theme pack changes do not reset the icon style', () async {
    final c = container();
    final a = c.read(appearanceProvider.notifier);
    await a.selectSubmenuIconStyle(SubmenuIconStyle.outline);
    await a.selectThemePack('paper');
    expect(
      c.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.outline,
    );
    await a.selectPreset('daiqing');
    expect(
      c.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.outline,
    );
    await pumpEventQueue();
  });

  test('submenu icon style can be set to none and persists', () async {
    final c = container();
    expect(
      c.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.semiBold,
    );
    await c
        .read(appearanceProvider.notifier)
        .selectSubmenuIconStyle(SubmenuIconStyle.none);
    expect(c.read(appearanceProvider).submenuIconStyle, SubmenuIconStyle.none);

    await pumpEventQueue();
    final restored = container();
    restored.read(appearanceProvider);
    await pumpEventQueue();
    expect(
      restored.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.none,
    );
  });

  test('unknown stored icon style falls back to SemiBold', () {
    expect(
      AppearanceSettings.fromJson({'iconStyle': 'unknown'}).submenuIconStyle,
      SubmenuIconStyle.semiBold,
    );
    expect(
      AppearanceSettings.fromJson({'iconStyle': 'regular'}).submenuIconStyle,
      SubmenuIconStyle.outline,
    );
    expect(
      AppearanceSettings.fromJson({'iconStyle': 'fill'}).submenuIconStyle,
      SubmenuIconStyle.filled,
    );
    expect(
      AppearanceSettings.fromJson(null).submenuIconStyle,
      SubmenuIconStyle.semiBold,
    );
    expect(
      const AppearanceSettings().toJson()['submenuIconStyle'],
      SubmenuIconStyle.semiBold.name,
    );
    expect(
      AppearanceSettings.fromJson({
        'showSubmenuIcons': false,
        'iconStyle': 'regular',
      }).submenuIconStyle,
      SubmenuIconStyle.none,
    );
  });

  test('restores appearance through storage and records the read', () async {
    await database.store.write(
      AppearancePreferences.appearance,
      '{"presetId":"daiqing"}',
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
    final lines = <String>[];
    final c = ProviderContainer(
      overrides: [
        structuredStoreProvider.overrideWithValue(database.store),
        appLogProvider.overrideWithValue(AppLog(console: lines.add)),
      ],
    );
    addTearDown(c.dispose);
    c.read(appearanceProvider);
    await pumpEventQueue();

    expect(c.read(appearanceProvider).presetId, 'daiqing');
    expect(c.read(appearanceProvider).loaded, isTrue);
    expect(lines.single, contains('appearanceLoaded'));
  });

  test(
    'malformed stored appearance logs safely and finishes restoration',
    () async {
      const source = '{"value":"fixture-disallowed-plaintext",}';
      await database.store.write(
        AppearancePreferences.appearance,
        source,
        domain: AppearancePreferences.domain,
        destroyKey: AppearancePreferences.version,
      );
      final lines = <String>[];
      final c = ProviderContainer(
        overrides: [
          structuredStoreProvider.overrideWithValue(database.store),
          appLogProvider.overrideWithValue(AppLog(console: lines.add)),
        ],
      );
      addTearDown(c.dispose);
      c.read(appearanceProvider);
      await pumpEventQueue();

      expect(c.read(appearanceProvider).loaded, isTrue);
      expect(c.read(appearanceProvider).presetId, 'dusk');
      expect(lines.single, contains('appearanceReadFailed'));
      expect(lines.single, isNot(contains('fixture-disallowed-plaintext')));
    },
  );

  test(
    'glass render mode persists, legacy theme value still decodes',
    () async {
      await database.store.write(
        AppearancePreferences.themeMode,
        'dark',
        domain: AppearancePreferences.domain,
        destroyKey: AppearancePreferences.version,
      );
      final legacy = container();
      legacy.read(settingsProvider);
      await pumpEventQueue();
      expect(legacy.read(settingsProvider).themeMode, ThemeMode.dark);
      expect(
        legacy.read(settingsProvider).glassRenderMode,
        GlassRenderMode.auto,
      );
      expect(
        legacy.read(settingsProvider).pageTransitionStyle,
        PageTransitionStyle.fadeThrough,
      );

      await legacy
          .read(settingsProvider.notifier)
          .setGlassRenderMode(GlassRenderMode.premium);
      await pumpEventQueue();
      final second = container();
      second.read(settingsProvider);
      await pumpEventQueue();
      expect(second.read(settingsProvider).themeMode, ThemeMode.dark);
      expect(
        second.read(settingsProvider).glassRenderMode,
        GlassRenderMode.premium,
      );
    },
  );

  test(
    'page transition style persists with the other appearance settings',
    () async {
      final c = container();
      expect(
        c.read(settingsProvider).pageTransitionStyle,
        PageTransitionStyle.fadeThrough,
      );
      await c
          .read(settingsProvider.notifier)
          .setPageTransitionStyle(PageTransitionStyle.none);
      await c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await pumpEventQueue();

      final second = container();
      second.read(settingsProvider);
      await pumpEventQueue();
      expect(second.read(settingsProvider).themeMode, ThemeMode.dark);
      expect(
        second.read(settingsProvider).pageTransitionStyle,
        PageTransitionStyle.none,
      );

      await second
          .read(settingsProvider.notifier)
          .setPageTransitionStyle(PageTransitionStyle.sharedAxis);
      await pumpEventQueue();
      final third = container();
      third.read(settingsProvider);
      await pumpEventQueue();
      expect(
        third.read(settingsProvider).pageTransitionStyle,
        PageTransitionStyle.sharedAxis,
      );
      expect(
        third.read(settingsProvider).glassRenderMode,
        GlassRenderMode.auto,
      );
    },
  );

  test('removed page transition styles fall back to the default', () async {
    for (final removed in ['pageTurn', 'cube']) {
      await database.store.write(
        AppearancePreferences.themeMode,
        jsonEncode({
          'themeMode': ThemeMode.dark.name,
          'glassRenderMode': GlassRenderMode.standard.name,
          'pageTransitionStyle': removed,
        }),
        domain: AppearancePreferences.domain,
        destroyKey: AppearancePreferences.version,
      );
      final c = container();
      c.read(settingsProvider);
      await pumpEventQueue();
      expect(
        c.read(settingsProvider).pageTransitionStyle,
        PageTransitionStyle.fadeThrough,
      );
    }
  });
}
