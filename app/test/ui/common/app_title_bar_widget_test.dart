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

  testWidgets('AppBar 支持自定义标题、leading 和 actions，且保持默认高度', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          appBar: AppTitleBar(
            title: '自定义标题',
            leading: BackButton(),
            actions: IconButton(
              tooltip: '自定义动作',
              onPressed: null,
              icon: Icon(Icons.bolt),
            ),
            toolbarHeight: 56,
          ),
        ),
      ),
    );

    expect(find.text('自定义标题'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byTooltip('自定义动作'), findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)).toolbarHeight, 56);
  });

  testWidgets('AppBar 支持在 logo 右侧使用自定义 content 并保持高度', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(
      MaterialApp(
        home: DesktopWindowChromeScope(
          chrome: _FakeChrome(),
          child: const Scaffold(
            appBar: AppTitleBar(
              title: 'OASX · 外观',
              content: SizedBox(
                key: ValueKey('appbar-content'),
                width: 260,
                child: Text('一级菜单'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('OASX · 外观'), findsNothing);
    expect(find.byKey(const ValueKey('appbar-content')), findsOneWidget);
    expect(find.text('一级菜单'), findsOneWidget);
    expect(
      tester.widget<AppTitleBar>(find.byType(AppTitleBar)).preferredSize.height,
      50,
    );
  });

  testWidgets('Windows 自绘标题栏高度固定为 50', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(
      MaterialApp(
        home: DesktopWindowChromeScope(
          chrome: _FakeChrome(),
          child: const Scaffold(
            appBar: AppTitleBar(title: '高度检查', toolbarHeight: 70),
          ),
        ),
      ),
    );

    expect(
      tester.widget<AppTitleBar>(find.byType(AppTitleBar)).preferredSize.height,
      50,
    );
  });
}
