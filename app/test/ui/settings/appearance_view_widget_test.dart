import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/settings/appearance_view.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../store/support/storage_test_support.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('appearance icon style picker previews, selects, and persists', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          userThemesProvider.overrideWith((ref) async => []),
          wallpaperAccentProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: AppearanceView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final style in SubmenuIconStyle.values) {
      final card = find.byKey(ValueKey('submenu-icon-style-${style.name}'));
      expect(card, findsOneWidget);
    }

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppearanceView)),
    );
    expect(
      container.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.semiBold,
    );

    await tester.tap(find.byKey(const ValueKey('submenu-icon-style-filled')));
    await tester.pump();
    expect(
      container.read(appearanceProvider).submenuIconStyle,
      SubmenuIconStyle.filled,
    );

    final selected = tester
        .widgetList<Semantics>(
          find.ancestor(
            of: find.byKey(const ValueKey('submenu-icon-style-filled')),
            matching: find.byType(Semantics),
          ),
        )
        .where((widget) => widget.properties.selected == true);
    expect(selected, isNotEmpty);
  });

  testWidgets('submenu icon style cards wrap on a narrow viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          userThemesProvider.overrideWith((ref) async => []),
          wallpaperAccentProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: AppearanceView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final style in SubmenuIconStyle.values) {
      expect(
        find.byKey(ValueKey('submenu-icon-style-${style.name}')),
        findsOneWidget,
      );
    }
    final none = find.byKey(const ValueKey('submenu-icon-style-none'));
    final filled = find.byKey(const ValueKey('submenu-icon-style-filled'));
    expect(
      tester.getTopLeft(filled).dy,
      greaterThan(tester.getTopLeft(none).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('submenu fill setting is separate from card fill setting', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          userThemesProvider.overrideWith((ref) async => []),
          wallpaperAccentProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: AppearanceView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final submenuFill = find.byKey(const ValueKey('submenu-fill'));
    expect(submenuFill, findsOneWidget);
    expect(
      find.byKey(const ValueKey('submenu-icon-style-none')),
      findsOneWidget,
    );

    await tester.ensureVisible(submenuFill);
    await tester.pumpAndSettle();
    final slider = tester.widget<Slider>(
      find.descendant(of: submenuFill, matching: find.byType(Slider)),
    );
    expect(slider.value, closeTo(0.35, 1e-6));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppearanceView)),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Slider).last),
    );
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pump();
    expect(
      container.read(appearanceProvider).cardFillFor(Brightness.light),
      isNull,
    );
    expect(
      container.read(appearanceProvider).submenuFillFor(Brightness.light),
      isNotNull,
    );
  });

  testWidgets('overview preset tile switches between OASX and Solana', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localeTestValue = const Locale('zh', 'CN');
    addTearDown(dispatcher.clearLocaleTestValue);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          userThemesProvider.overrideWith((ref) async => []),
          wallpaperAccentProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: AppearanceView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppearanceView)),
    );
    final tile = find.byKey(const ValueKey('appearance-overview-style'));
    expect(tile, findsOneWidget);
    expect(container.read(settingsProvider).overviewStyle, OverviewStyle.oasx);
    expect(
      find.descendant(of: tile, matching: find.text('OASX 经典')),
      findsOneWidget,
    );

    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Solana 总览'), findsOneWidget);
    await tester.tap(find.text('Solana 总览'));
    await tester.pumpAndSettle();

    expect(
      container.read(settingsProvider).overviewStyle,
      OverviewStyle.solana,
    );
    expect(
      find.descendant(of: tile, matching: find.text('Solana 总览')),
      findsOneWidget,
    );
  });
}
