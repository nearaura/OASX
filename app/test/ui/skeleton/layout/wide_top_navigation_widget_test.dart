import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

final class _FakeNavigation implements ShellNavigation {
  final selected = <String>[];

  @override
  void open(BuildContext context, String path) {}

  @override
  void browse(String groupId) {}

  @override
  void openPrimary(BuildContext context, String id) => selected.add(id);

  @override
  void openMenu(BuildContext context) {}

  @override
  void returnToMain(BuildContext context) {}
}

final class _FakeChrome implements DesktopWindowChrome {
  final ValueNotifier<bool> _maximized = ValueNotifier<bool>(false);

  int drags = 0;

  @override
  ValueListenable<bool> get maximized => _maximized;

  @override
  Future<void> startDragging() async => drags++;

  @override
  Future<void> minimize() async {}

  @override
  Future<void> toggleMaximize() async {}

  @override
  Future<void> close() async {}
}

List<PrimaryMenuItem> _items(int instances) => [
  (id: 'home', label: '主页', icon: Icons.home_rounded, pinned: false),
  for (var i = 0; i < instances; i++)
    (id: 'inst$i', label: '实例 $i', icon: Icons.play_circle, pinned: false),
  (id: 'settings', label: '设置', icon: Icons.settings, pinned: true),
];

Future<void> _pumpTopBar(
  WidgetTester tester,
  List<PrimaryMenuItem> items, {
  required DesktopWindowChrome chrome,
  ShellNavigation? navigation,
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        primaryMenuProvider.overrideWithValue(items),
        if (navigation != null)
          shellNavigationProvider.overrideWithValue(navigation),
      ],
      child: LiquidGlassScope(
        child: MaterialApp(
          home: DesktopWindowChromeScope(
            chrome: chrome,
            child: const Scaffold(
              appBar: AppTitleBar(title: '', content: WideTopNavigation()),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('实例较多时顶部胶囊在 AppBar 内滚动且不溢出', (tester) async {
    final chrome = _FakeChrome();
    await _pumpTopBar(tester, _items(12), chrome: chrome);

    expect(tester.takeException(), isNull);
    final scroll = find.byKey(const ValueKey('wide-top-scroll'));
    final bar = find.byKey(const ValueKey('wide-top-navigation'));
    expect(scroll, findsOneWidget);
    expect(bar, findsOneWidget);
    expect(tester.getSize(bar).height, 50);
    expect(tester.getSize(scroll).width, lessThan(tester.getSize(bar).width));

    expect(find.byKey(const ValueKey('wide-top-scroll-drag')), findsOneWidget);
    final state = tester.state<ScrollableState>(
      find.descendant(of: scroll, matching: find.byType(Scrollable)),
    );
    expect(state.position.maxScrollExtent, greaterThan(0));

    await tester.drag(bar, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(state.position.pixels, greaterThan(0));
    expect(chrome.drags, 0);
  });

  testWidgets('实例较少时顶部胶囊按内容定宽且不滚动', (tester) async {
    final chrome = _FakeChrome();
    final navigation = _FakeNavigation();
    await _pumpTopBar(
      tester,
      _items(1),
      chrome: chrome,
      navigation: navigation,
    );

    expect(tester.takeException(), isNull);
    final scroll = find.byKey(const ValueKey('wide-top-scroll'));
    final bar = find.byKey(const ValueKey('wide-top-navigation'));
    const expectedWidth = 3 * 64.0 + 12.0 * 2;
    expect(tester.getSize(bar).width, expectedWidth);
    expect(tester.getSize(scroll).width, expectedWidth);
    expect(find.byKey(const ValueKey('wide-top-scroll-drag')), findsNothing);
    final state = tester.state<ScrollableState>(
      find.descendant(of: scroll, matching: find.byType(Scrollable)),
    );
    expect(state.position.maxScrollExtent, 0);

    await tester.tap(
      find.descendant(of: bar, matching: find.byIcon(Icons.settings)).first,
    );
    await tester.pumpAndSettle();
    expect(navigation.selected, ['settings']);
  });
}
