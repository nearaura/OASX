// Windows 液态玻璃与启动可交互性验证：需要真实 Impeller 引擎（shader filter），
// `flutter test` 的测试引擎不支持 shader filter，只能验证降级路径。
//
// 运行（首次会编译，约 1-3 分钟）：
//   cd app
//   flutter test integration_test/liquid_glass_windows_test.dart -d windows
//
// 注意用例顺序：启动点击用例必须排在前面。premium 着色器在进程内首次使用时
// 会阻塞光栅线程数秒，若先跑玻璃渲染用例会把着色器热起来，掩盖冷启动卡顿。
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/app.dart';
import 'package:oasx/main.dart' as app;
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/themes/app_theme.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('启动后立即点击导航按钮能马上跳到目标路由', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');

    final launchAt = DateTime.now();
    await app.main();
    await tester.pump();

    // StorageGate 放行后菜单才出现；一出现就立刻点，不等 pumpAndSettle。
    final settingsButton = find.byTooltip('设置');
    while (settingsButton.evaluate().isEmpty) {
      expect(
        DateTime.now().difference(launchAt),
        lessThan(const Duration(seconds: 10)),
        reason: '启动 10 秒内应出现主导航菜单',
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    final appearedAt = DateTime.now();

    // 立即连点设置入口，确认每次点击都被处理，随后切到“外观”路由。
    for (var i = 0; i < 3; i++) {
      await tester.tap(settingsButton);
      await tester.pump();
    }
    expect(find.text('外观'), findsOneWidget);

    await tester.tap(find.text('外观'));
    late AppRouter router;
    var elapsed = Duration.zero;
    while (true) {
      await tester.pump(const Duration(milliseconds: 16));
      final element = tester.element(find.byType(OasxApp));
      router = ProviderScope.containerOf(element).read(appRouterProvider);
      elapsed = DateTime.now().difference(appearedAt);
      if (router.currentPath == '/settings/appearanceview' ||
          elapsed > const Duration(seconds: 2)) {
        break;
      }
    }

    // ignore: avoid_print
    print(
      'startup->menu=${appearedAt.difference(launchAt).inMilliseconds}ms '
      'menu->route=${elapsed.inMilliseconds}ms path=${router.currentPath}',
    );
    expect(router.currentPath, '/settings/appearanceview');
    expect(elapsed, lessThan(const Duration(milliseconds: 1000)));
  });

  testWidgets('Windows 上 LiquidSurface 走 premium 液态玻璃渲染', (tester) async {
    expect(Platform.isWindows, isTrue, reason: '该用例只能在 Windows 上运行');
    expect(
      ui.ImageFilter.isShaderFilterSupported,
      isTrue,
      reason: 'Windows 桌面应启用 Impeller shader filter',
    );

    await initializeLiquidGlass();

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          glassQualityProvider.overrideWithValue(GlassQuality.premium),
        ],
        child: LiquidGlassWidgets.wrap(
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            theme: buildLightTheme(),
            home: Scaffold(
              body: RepaintBoundary(
                key: boundaryKey,
                child: const Stack(
                  children: [
                    ColoredBox(
                      color: Color(0xFF4B67B4),
                      child: SizedBox.expand(),
                    ),
                    Center(
                      child: SizedBox(
                        width: 240,
                        height: 120,
                        child: LiquidSurface.overlay(child: SizedBox.expand()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final adaptive = tester.widget<AdaptiveGlass>(find.byType(AdaptiveGlass));
    expect(adaptive.quality, GlassQuality.premium);
    expect(find.byType(LightweightLiquidGlass), findsNothing);
    expect(GlassPerformanceMonitor.activePremiumCount, greaterThan(0));

    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    expect(bytes, isNotNull);
    final pixels = bytes!.buffer.asUint8List();
    int pixelAt(int x, int y) {
      final offset = (y * image.width + x) * 4;
      return (pixels[offset] << 24) |
          (pixels[offset + 1] << 16) |
          (pixels[offset + 2] << 8) |
          pixels[offset + 3];
    }

    // 背景角与玻璃中心：玻璃真画出来了，颜色就会和纯背景不同。
    final background = pixelAt(4, 4);
    final glassCenter = pixelAt(image.width ~/ 2, image.height ~/ 2);
    expect(glassCenter, isNot(background));
    image.dispose();
  });
}
