import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../support/settings_test_support.dart';

void main() {
  Future<BuildContext> pumpApp(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    late BuildContext context;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsProvider.overrideWith(TestSettingsController.new)],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Builder(
            builder: (c) {
              context = c;
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    return context;
  }

  testWidgets('窄屏轻提示在底部显示透明玻璃条并可关闭', (tester) async {
    final context = await pumpApp(tester, const Size(400, 800));
    showFeedback(context, '操作已保存');
    await tester.pump();

    expect(find.text('操作已保存'), findsOneWidget);
    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    final rect = tester.getRect(find.byType(LiquidSurface));
    expect(rect.left, 12);
    expect(rect.right, 388);
    expect(rect.bottom, 788);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.text('操作已保存'), findsNothing);
  });

  testWidgets('窄屏轻提示约 1 秒后自动消失', (tester) async {
    final context = await pumpApp(tester, const Size(400, 800));
    showFeedback(context, '操作已保存');
    await tester.pump();
    expect(find.text('操作已保存'), findsOneWidget);

    await tester.pump(feedbackDuration);
    await tester.pump();
    expect(find.text('操作已保存'), findsNothing);
  });

  testWidgets('中宽屏轻提示在右上角且宽度随文字自适应', (tester) async {
    final context = await pumpApp(tester, const Size(1280, 800));
    showFeedback(context, '操作已保存');
    await tester.pump();

    expect(find.byType(LiquidSurface), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
    final rect = tester.getRect(find.byType(LiquidSurface));
    expect(rect.right, 1280 - 12);
    expect(rect.top, 12);
    expect(rect.width, lessThan(300));
  });

  testWidgets('中宽屏轻提示按到达顺序排队逐条显示', (tester) async {
    final context = await pumpApp(tester, const Size(800, 600));
    showFeedback(context, '第一条');
    showFeedback(context, '第二条');
    await tester.pump();

    expect(find.text('第一条'), findsOneWidget);
    expect(find.text('第二条'), findsNothing);

    await tester.pump(feedbackDuration);
    await tester.pump();
    expect(find.text('第一条'), findsNothing);
    expect(find.text('第二条'), findsOneWidget);

    await tester.pump(feedbackDuration);
    await tester.pump();
    expect(find.text('第二条'), findsNothing);
  });
}
