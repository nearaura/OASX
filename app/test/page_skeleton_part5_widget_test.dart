import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/themes/legacy_preferences.dart';
import 'package:oasx/themes/theme_library.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store/support/storage_test_support.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('direct menu links use the home fallback on wide screens', (
    tester,
  ) async {
    await openApp(
      tester,
      const Size(1440, 900),
      initialPath: '/app/menu/settings',
    );
    expect(appRouter(tester).currentPath, '/app/homeview');
  });

  testWidgets('narrow menu routes preserve the last destination', (
    tester,
  ) async {
    await openApp(tester, const Size(390, 844), freezeAnimations: false);
    final router = appRouter(tester);
    final navigation = ProviderScope.containerOf(
      tester.element(find.byType(OasxApp)),
    ).read(navigationProvider.notifier);
    navigation.open('/app/instances/oas1/argsview/daily');
    await tester.pumpAndSettle();
    final menu = find.bySemanticsIdentifier('narrow-tab-menu');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu');
    expect(find.byType(BackButton), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('primary-menu')),
        matching: find.text('设置'),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu/settings');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/menu');
    await tester.tap(find.bySemanticsIdentifier('narrow-tab-main'));
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/daily');
    navigation.open('/app/menu/settings', change: PageChange.push);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(router.currentPath, '/app/instances/oas1/argsview/daily');
    expect(find.byType(GlassTabBar), findsNothing);
  });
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
      if (!freezeAnimations)
        instanceOverviewProvider.overrideWithBuild(
          (_, _) => const OverviewState(running: false),
        ),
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
}

AppRouter appRouter(WidgetTester tester) {
  final context = tester.element(find.byType(OasxApp));
  return ProviderScope.containerOf(context).read(appRouterProvider);
}
