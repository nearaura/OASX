import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/page_transition_style.dart';

import '../store/support/storage_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ({StructuredStore store, Future<void> Function() close}) database;
  setUp(() {
    database = openTestStructuredStore();
  });
  tearDown(() => database.close());
  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [structuredStoreProvider.overrideWithValue(database.store)],
    );
    addTearDown(container.dispose);
    return container;
  }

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

  test(
    'wide menu placement persists and unknown values fall back left',
    () async {
      final first = container();
      expect(
        first.read(settingsProvider).wideMenuPlacement,
        WideMenuPlacement.left,
      );
      await first
          .read(settingsProvider.notifier)
          .setWideMenuPlacement(WideMenuPlacement.top);
      await pumpEventQueue();
      final second = container();
      second.read(settingsProvider);
      await pumpEventQueue();
      expect(
        second.read(settingsProvider).wideMenuPlacement,
        WideMenuPlacement.top,
      );
      await database.store.write(
        AppearancePreferences.themeMode,
        jsonEncode({
          'themeMode': ThemeMode.dark.name,
          'glassRenderMode': GlassRenderMode.standard.name,
          'pageTransitionStyle': PageTransitionStyle.fadeThrough.name,
          'wideMenuPlacement': 'diagonal',
        }),
        domain: AppearancePreferences.domain,
        destroyKey: AppearancePreferences.version,
      );
      await pumpEventQueue();
      final third = container();
      third.read(settingsProvider);
      await pumpEventQueue();
      expect(
        third.read(settingsProvider).wideMenuPlacement,
        WideMenuPlacement.left,
      );
    },
  );

  test(
    'overview style persists and unknown values fall back to OASX',
    () async {
      final first = container();
      expect(first.read(settingsProvider).overviewStyle, OverviewStyle.oasx);
      await first
          .read(settingsProvider.notifier)
          .setOverviewStyle(OverviewStyle.solana);
      await pumpEventQueue();
      final second = container();
      second.read(settingsProvider);
      await pumpEventQueue();
      expect(second.read(settingsProvider).overviewStyle, OverviewStyle.solana);
      await database.store.write(
        AppearancePreferences.themeMode,
        jsonEncode({
          'themeMode': ThemeMode.dark.name,
          'glassRenderMode': GlassRenderMode.standard.name,
          'pageTransitionStyle': PageTransitionStyle.fadeThrough.name,
          'wideMenuPlacement': WideMenuPlacement.left.name,
          'overviewStyle': 'legacy',
        }),
        domain: AppearancePreferences.domain,
        destroyKey: AppearancePreferences.version,
      );
      await pumpEventQueue();
      final third = container();
      third.read(settingsProvider);
      await pumpEventQueue();
      expect(third.read(settingsProvider).overviewStyle, OverviewStyle.oasx);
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

  test('overview organizer preferences persist and normalize', () async {
    final first = container();
    expect(first.read(settingsProvider).overviewOrder, overviewDefaultOrder);
    expect(first.read(settingsProvider).overviewHidden, isEmpty);
    final notifier = first.read(settingsProvider.notifier);
    notifier.toggleOverviewRegion(OverviewRegion.logs);
    notifier.moveOverviewRegion(OverviewRegion.goals, OverviewRegion.pic);
    await pumpEventQueue();

    final second = container();
    second.read(settingsProvider);
    await pumpEventQueue();
    final restored = second.read(settingsProvider);
    expect(restored.overviewHidden, {OverviewRegion.logs});
    expect(restored.overviewOrder, [
      OverviewRegion.goals,
      OverviewRegion.pic,
      OverviewRegion.currentTask,
      OverviewRegion.gameResources,
      OverviewRegion.logs,
    ]);

    await database.store.write(
      AppearancePreferences.themeMode,
      jsonEncode({
        'overviewOrder': ['legacy', 'logs', 'logs', 'pic'],
        'overviewHidden': ['legacy', 'goals'],
      }),
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
    await pumpEventQueue();
    final third = container();
    third.read(settingsProvider);
    await pumpEventQueue();
    final normalized = third.read(settingsProvider);
    expect(normalized.overviewOrder, [
      OverviewRegion.logs,
      OverviewRegion.pic,
      OverviewRegion.currentTask,
      OverviewRegion.gameResources,
      OverviewRegion.goals,
    ]);
    expect(normalized.overviewHidden, {OverviewRegion.goals});
  });
}
