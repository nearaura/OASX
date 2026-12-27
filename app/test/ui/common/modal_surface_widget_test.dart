import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/component/discard_guard.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/themes/theme.dart';

import '../../support/settings_test_support.dart';

Future<BuildContext> _pumpHost(WidgetTester tester, {ThemeData? theme}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 600);
  addTearDown(tester.view.reset);
  late BuildContext context;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(tester.view)
          .copyWith(disableAnimations: true),
      child: ProviderScope(
        overrides: [settingsProvider.overrideWith(TestSettingsController.new)],
        child: MaterialApp(
          theme: theme ?? buildLightTheme(),
          home: Builder(
            builder: (c) {
              context = c;
              return const Scaffold();
            },
          ),
        ),
      ),
    ),
  );
  return context;
}

ThemeData _themeWithCardRadius(double radius) => buildLightTheme(
  themePack: ThemePack(
    id: 'modal-radius-$radius',
    name: 'Modal radius $radius',
    shapes: ThemeShapeSpec(cardRadius: radius),
  ),
);

double _glassRadius(WidgetTester tester) {
  final adaptive = find.byType(AdaptiveGlass);
  final LiquidShape shape;
  if (adaptive.evaluate().isNotEmpty) {
    shape = tester.widget<AdaptiveGlass>(adaptive.first).shape;
  } else {
    shape = tester
        .widget<LightweightLiquidGlass>(
          find.byType(LightweightLiquidGlass).first,
        )
        .shape;
  }
  expect(shape, isA<LiquidRoundedSuperellipse>());
  return (shape as LiquidRoundedSuperellipse).borderRadius;
}

// 外层形状只允许无描边；null 会回落到主题的圆角描边，正是要防的双层边。 见 docs/openspec/changes/add-notification-system/design.md$6
void _expectNoOuterBorder(ShapeBorder? shape) {
  expect(shape, isNotNull, reason: '外层必须显式声明无描边形状，不能回落到主题圆角');
  if (shape is OutlinedBorder) {
    expect(shape.side, BorderSide.none, reason: '外层不画描边');
  } else if (shape is Border) {
    for (final side in [shape.top, shape.right, shape.bottom, shape.left]) {
      expect(side, BorderSide.none, reason: '外层不画描边');
    }
  } else {
    fail('外层形状必须是无描边 Border 或 OutlinedBorder，实际为 ${shape.runtimeType}');
  }
}

void main() {
  testWidgets('showAppDialog 只由液态玻璃层绘制圆角与描边', (tester) async {
    final context = await _pumpHost(tester);
    unawaited(
      showAppDialog<void>(context: context, builder: (_) => const Text('模态内容')),
    );
    await tester.pumpAndSettle();

    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, Colors.transparent);
    expect(dialog.elevation, 0);
    expect(dialog.clipBehavior, Clip.none);
    _expectNoOuterBorder(dialog.shape);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.byType(GlassSurface), findsNothing);
    expect(_glassRadius(tester), AppShape.cardRadius);
  });

  testWidgets('模态圆角跟随主题 cardRadius，不写死 12', (tester) async {
    final context = await _pumpHost(tester, theme: _themeWithCardRadius(18));
    unawaited(
      showAppDialog<void>(context: context, builder: (_) => const Text('模态内容')),
    );
    await tester.pumpAndSettle();

    expect(_glassRadius(tester), 18);
    _expectNoOuterBorder(tester.widget<Dialog>(find.byType(Dialog)).shape);
  });

  testWidgets('showAppSheet 外层不画边、不裁切，圆角跟随主题', (tester) async {
    final context = await _pumpHost(tester, theme: _themeWithCardRadius(18));
    unawaited(
      showAppSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 80),
      ),
    );
    await tester.pumpAndSettle();

    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.backgroundColor, Colors.transparent);
    expect(sheet.clipBehavior, Clip.none);
    _expectNoOuterBorder(sheet.shape);
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.byType(GlassSurface), findsNothing);
    expect(_glassRadius(tester), 18);
  });

  testWidgets('showAppMenu 复用单层玻璃并返回选择', (tester) async {
    final context = await _pumpHost(tester);
    final result = showAppMenu<String>(
      context: context,
      items: [('第一项', 'one'), ('第二项', 'two')],
    );
    await tester.pumpAndSettle();

    expect(find.byType(LiquidSurface), findsOneWidget);
    _expectNoOuterBorder(tester.widget<Dialog>(find.byType(Dialog)).shape);
    await tester.tap(find.text('第二项'));
    await tester.pumpAndSettle();
    expect(await result, 'two');
  });

  testWidgets('DiscardGuard 确认框不嵌套 AlertDialog', (tester) async {
    final listenable = ValueNotifier<int>(0);
    addTearDown(listenable.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true),
        child: ProviderScope(
          overrides: [
            settingsProvider.overrideWith(TestSettingsController.new),
          ],
          child: MaterialApp(
            theme: buildLightTheme(),
            home: Builder(
              builder: (c) {
                context = c;
                return DiscardGuard(
                  listenable: listenable,
                  isDirty: () => true,
                  child: const Scaffold(body: Text('编辑内容')),
                );
              },
            ),
          ),
        ),
      ),
    );

    final result = DiscardGuard.confirmLeave(context);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.text('放弃修改？'), findsOneWidget);
    _expectNoOuterBorder(tester.widget<Dialog>(find.byType(Dialog)).shape);

    await tester.tap(find.text('放弃'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}
