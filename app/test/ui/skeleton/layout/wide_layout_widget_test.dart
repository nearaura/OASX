import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/skeleton/layout/wide.dart';
import 'package:oasx/ui/themes/theme.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

import '../../../store/support/storage_test_support.dart';

final _toggle = find.byKey(const ValueKey('wide-menu-toggle'));
final _logoFrame = find
    .ancestor(
      of: find.byKey(const ValueKey('menu-logo-frame')),
      matching: find.byType(Positioned),
    )
    .first;

double? _logoOffset(WidgetTester tester) =>
    tester.widget<Positioned>(_logoFrame).left;

Future<ProviderContainer> _pumpWideLayout(
  WidgetTester tester, {
  bool disableAnimations = false,
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...storageOverrides(),
        l10nReadyProvider.overrideWith((ref) async {}),
      ],
      child: LiquidGlassScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: disableAnimations),
            child: child!,
          ),
          home: const WideLayout(
            mainArea: SizedBox.expand(key: ValueKey('main-area')),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(WideLayout)),
  );
  await container
      .read(settingsProvider.notifier)
      .setWideMenuPlacement(WideMenuPlacement.left);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('竖排菜单快速切换时 Logo 改播目标状态独立序列', (tester) async {
    await _pumpWideLayout(tester);
    expect(_logoOffset(tester), -330);

    await tester.tap(_toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final inProgress = _logoOffset(tester);
    expect(inProgress, allOf(lessThan(-360), greaterThan(-690)));

    await tester.tap(_toggle);
    await tester.pump();
    expect(_logoOffset(tester), -30);
    await tester.pumpAndSettle();
    expect(_logoOffset(tester), -330);
  });

  testWidgets('减少动画时菜单收起后直接显示侧脸终态', (tester) async {
    await _pumpWideLayout(tester, disableAnimations: true);
    await tester.tap(_toggle);
    await tester.pump();
    expect(_logoOffset(tester), -690);
    await tester.pumpAndSettle();
  });

  testWidgets('顶部横排的收起按钮会收起并恢复二级菜单', (tester) async {
    final container = await _pumpWideLayout(tester);
    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('wide-top-navigation')), findsOneWidget);
    expect(find.byKey(const ValueKey('secondary-menu')), findsOneWidget);

    expect(_toggle, findsOneWidget);
    expect(_logoOffset(tester), -330);
    expect(
      tester
          .widget<IconButton>(
            find.descendant(of: _toggle, matching: find.byType(IconButton)),
          )
          .tooltip,
      'menuCollapse'.tr(),
    );
    await tester.tap(_toggle);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('secondary-menu')), findsNothing);
    expect(_logoOffset(tester), -690);
    expect(
      tester
          .widget<IconButton>(
            find.descendant(of: _toggle, matching: find.byType(IconButton)),
          )
          .tooltip,
      'menuExpand'.tr(),
    );
    expect(find.byKey(const ValueKey('main-area')), findsOneWidget);
    expect(find.byKey(const ValueKey('wide-top-navigation')), findsOneWidget);

    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('secondary-menu')), findsOneWidget);
  });

  testWidgets('顶部横排菜单与窗口左边框保留间距并可拖宽', (tester) async {
    final container = await _pumpWideLayout(tester);
    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();

    final scaffold = tester.widget(find.byType(Scaffold));
    final appBar = tester.widget(find.byType(AppTitleBar));
    final scaffoldLeft = tester.getRect(find.byType(Scaffold)).left;
    final submenuLeft = tester
        .getRect(find.byKey(const ValueKey('secondary-menu')))
        .left;
    expect(submenuLeft - scaffoldLeft, 10);
    final logo = find.byKey(const ValueKey('menu-logo'));
    expect(tester.getRect(logo).left, submenuLeft);
    expect(tester.getSize(logo), const Size.square(30));

    final mainRect = tester.getRect(find.byKey(const ValueKey('main-area')));
    final surfaceRect = tester.getRect(find.byType(ThemeSurface));
    expect(surfaceRect.top, mainRect.top);
    expect(surfaceRect.bottom, mainRect.bottom - 10);
    expect(surfaceRect.right, mainRect.left);

    final resizer = find.byKey(const ValueKey('submenu-width-resizer'));
    final sidebar = find
        .ancestor(of: resizer, matching: find.byType(Stack))
        .first;
    final initialWidth = tester.getSize(sidebar).width;
    expect(initialWidth, 190);
    await tester.drag(resizer, const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(sidebar).width, initialWidth + 20);
    expect(tester.widget(find.byType(Scaffold)), same(scaffold));
    expect(tester.widget(find.byType(AppTitleBar)), same(appBar));
  });

  testWidgets('竖排 Logo 与一级菜单图标共用中心线', (tester) async {
    await _pumpWideLayout(tester);
    final logo = find.byKey(const ValueKey('menu-logo'));
    final railIcon = find
        .descendant(
          of: find.byKey(const ValueKey('primary-menu')),
          matching: find.byType(Icon),
        )
        .first;
    final center = tester.getCenter(railIcon).dx;
    expect(tester.getCenter(logo).dx, center);

    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    expect(tester.getCenter(logo).dx, center);
  });

  testWidgets('顶部 Logo 到首项在不同宽度下都留 12 dp', (tester) async {
    final container = await _pumpWideLayout(tester);
    await container
        .read(settingsProvider.notifier)
        .setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();

    final logo = find.byKey(const ValueKey('menu-logo'));
    final homeIcon = find.descendant(
      of: find.byKey(const ValueKey('wide-top-home')),
      matching: find.byType(Icon),
    );
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [800.0, 360.0]) {
      await tester.binding.setSurfaceSize(Size(width, 600));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(homeIcon).left - tester.getRect(logo).right,
        closeTo(12, .5),
      );
    }
  });

  testWidgets('换菜单位置时保留二级菜单的收起状态和宽度', (tester) async {
    final container = await _pumpWideLayout(tester);
    final settings = container.read(settingsProvider.notifier);
    final topMenu = find.byKey(const ValueKey('wide-top-navigation'));
    final submenu = find.byKey(const ValueKey('secondary-menu'));
    final resizer = find.byKey(const ValueKey('submenu-width-resizer'));
    final sidebar = find
        .ancestor(of: resizer, matching: find.byType(Stack))
        .first;

    await settings.setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();
    final initialWidth = tester.getSize(sidebar).width;
    await tester.drag(resizer, const Offset(20, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(sidebar).width, initialWidth + 20);
    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    expect(submenu, findsNothing);
    final wideState = container.read(wideScreenStateProvider);

    await settings.setWideMenuPlacement(WideMenuPlacement.left);
    await tester.pumpAndSettle();
    expect(topMenu, findsNothing);
    expect(submenu, findsNothing);
    expect(container.read(wideScreenStateProvider), same(wideState));
    await settings.setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();
    expect(topMenu, findsOneWidget);
    expect(submenu, findsNothing);
    expect(container.read(wideScreenStateProvider), same(wideState));
    await tester.tap(_toggle);
    await tester.pumpAndSettle();
    expect(submenu, findsOneWidget);
    expect(tester.getSize(sidebar).width, initialWidth + 20);
  });

  testWidgets('二级菜单卡片在两个菜单位置都使用子菜单材质', (tester) async {
    final container = await _pumpWideLayout(tester);
    final settings = container.read(settingsProvider.notifier);
    GlassTier tier() =>
        tester.widget<ThemeSurface>(find.byType(ThemeSurface)).tier;

    await settings.setWideMenuPlacement(WideMenuPlacement.left);
    await tester.pumpAndSettle();
    expect(tier(), GlassTier.submenu);

    await settings.setWideMenuPlacement(WideMenuPlacement.top);
    await tester.pumpAndSettle();
    expect(tier(), GlassTier.submenu);
  });
}
