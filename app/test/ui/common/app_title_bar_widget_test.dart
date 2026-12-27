import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';

final class _FakeChrome implements DesktopWindowChrome {
  final ValueNotifier<bool> _maximized = ValueNotifier<bool>(false);

  int drags = 0;
  int minimizes = 0;
  int toggles = 0;
  int closes = 0;

  @override
  ValueListenable<bool> get maximized => _maximized;

  @override
  Future<void> startDragging() async => drags++;

  @override
  Future<void> minimize() async => minimizes++;

  @override
  Future<void> toggleMaximize() async => toggles++;

  @override
  Future<void> close() async => closes++;
}

Widget _app(DesktopWindowChrome chrome) => MaterialApp(
  home: DesktopWindowChromeScope(
    chrome: chrome,
    child: const Scaffold(appBar: AppTitleBar(title: 'OASX / OAS1 / 总览')),
  ),
);

void main() {
  testWidgets('Windows 顶栏是可拖拽的自绘标题栏', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final chrome = _FakeChrome();

    await tester.pumpWidget(_app(chrome));

    expect(find.text('OASX / OAS1 / 总览'), findsOneWidget);
    expect(find.byKey(const ValueKey('window-drag-area')), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const ValueKey('window-minimize')), findsOneWidget);
    expect(find.byKey(const ValueKey('window-maximize')), findsOneWidget);
    expect(find.byKey(const ValueKey('window-close')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('window-minimize')));
    await tester.tap(find.byKey(const ValueKey('window-maximize')));
    await tester.tap(find.byKey(const ValueKey('window-close')));
    expect(chrome.minimizes, 1);
    expect(chrome.toggles, 1);
    expect(chrome.closes, 1);

    expect(tester.widget<Icon>(find.byIcon(Icons.crop_square)).size, 16);

    chrome._maximized.value = true;
    await tester.pump();
    expect(find.byIcon(Icons.filter_none), findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.filter_none)).size, 13);

    await tester.tap(find.byKey(const ValueKey('window-drag-area')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('window-drag-area')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(chrome.toggles, 2);
  });

  testWidgets('非 Windows 平台沿用 AppBar', (tester) async {
    await tester.pumpWidget(_app(_FakeChrome()));

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byKey(const ValueKey('window-drag-area')), findsNothing);
    expect(find.byKey(const ValueKey('window-close')), findsNothing);
  });
}
