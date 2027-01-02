import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store/support/storage_test_support.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'primary menu keeps Material icons while submenu follows the icon style',
    (tester) async {
      await openApp(
        tester,
        const Size(1440, 900),
        initialPath: '/app/homeview',
      );
      final primary = find.byKey(const ValueKey('primary-menu'));
      final primaryIcons = [
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
      ];
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        findsNWidgets(4),
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
        findsOneWidget,
      );
      expect(tester.widget<Icon>(primaryIcons.first).color, isNull);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OasxApp)),
      );
      await container
          .read(appearanceProvider.notifier)
          .selectSubmenuIconStyle(SubmenuIconStyle.filled);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.home_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.play_circle)),
        findsNWidgets(4),
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(Icons.settings)),
        findsOneWidget,
      );
      final secondary = find.byKey(const ValueKey('secondary-menu'));
      final filledHome = AppIcons.resolve(
        AppIcons.home,
        SubmenuIconStyle.filled,
      );
      expect(
        find.descendant(of: primary, matching: find.byIcon(filledHome)),
        findsNothing,
      );
      expect(
        find.descendant(of: secondary, matching: find.byIcon(filledHome)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: secondary, matching: find.byIcon(AppIcons.home)),
        findsNothing,
      );
    },
  );
}

Future<void> openApp(
  WidgetTester tester,
  Size size, {
  EntryScreen initialScreen = EntryScreen.main,
  String? initialPath,
  Color? wallpaperAccent,
  List<Override> overrides = const [],
  bool freezeAnimations = true,
}) async {
  final dispatcher = tester.binding.platformDispatcher;
  dispatcher.localeTestValue = const Locale('zh', 'CN');
  addTearDown(dispatcher.clearLocaleTestValue);
  final path =
      initialPath ??
      (initialScreen == EntryScreen.main
          ? '/app/instances/oas1/overview'
          : '/');
  dispatcher.defaultRouteNameTestValue = path;
  addTearDown(dispatcher.clearDefaultRouteNameTestValue);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = ProviderScope(
    overrides: [
      ...storageOverrides(),
      // 这些测试只验页面骨架，OTA 缓存读取在 test/l10n 单独覆盖。 见 docs/architecture.md
      l10nReadyProvider.overrideWith((ref) async {}),
      storageMigrationProvider.overrideWithValue(migrateLegacyPreferences),
      userThemesProvider.overrideWith((ref) async => []),
      wallpaperAccentProvider.overrideWith((ref) async => wallpaperAccent),
      ...overrides,
    ],
    child: OasxApp(initialScreen: initialScreen),
  );
  await tester.pumpWidget(
    freezeAnimations
        ? MediaQuery(
            data: MediaQueryData.fromView(tester.view)
                .copyWith(disableAnimations: true),
            child: app,
          )
        : app,
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 400));
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OasxApp)),
  );
  await container
      .read(settingsProvider.notifier)
      .setWideMenuPlacement(WideMenuPlacement.left);
  await tester.pumpAndSettle();
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}
