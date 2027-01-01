import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:liquid_glass_widgets/widgets/shared/glass_effect.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/skeleton/layout/menu/top_glass_tab_strip.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';
import 'package:oasx/ui/themes/theme.dart';

final class _FakeNavigation implements ShellNavigation {
  final selected = <String>[];

  @override
  void open(BuildContext context, String path) {}

  @override
  void browse(String groupId) {}

  @override
  void openMenuDefault(String id) => selected.add(id);

  @override
  void returnToMenu() {}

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

List<MenuItem> _items(int instances) => [
  (id: 'home', label: '主页', icon: Icons.home_rounded, pinned: false),
  for (var i = 0; i < instances; i++)
    (id: 'inst$i', label: '实例 $i', icon: Icons.play_circle, pinned: false),
  (id: 'settings', label: '设置', icon: Icons.settings, pinned: true),
];

Future<void> _pumpTopBar(
  WidgetTester tester,
  List<MenuItem> items, {
  required DesktopWindowChrome chrome,
  ShellNavigation? navigation,
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        menuProvider.overrideWithValue(items),
        if (navigation != null)
          shellNavigationProvider.overrideWithValue(navigation),
      ],
      child: LiquidGlassScope(
        child: MaterialApp(
          theme: buildLightTheme(),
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

const _longLabel = '较长的实例名称 Long instance';
const _tabs = [
  GlassTab(
    icon: Icon(Icons.home_rounded),
    semanticsIdentifier: 'wide-top-home',
  ),
  GlassTab(
    icon: Icon(Icons.settings),
    semanticsIdentifier: 'wide-top-settings',
  ),
  GlassTab(
    icon: Icon(Icons.play_circle),
    label: _longLabel,
    semanticsIdentifier: 'wide-top-inst0',
  ),
  GlassTab(
    icon: Icon(Icons.play_arrow),
    label: '实例 1',
    semanticsIdentifier: 'wide-top-inst1',
  ),
];

Finder _tab(String id) => find.byKey(ValueKey('wide-top-$id'));
final _viewport = find.byKey(const ValueKey('wide-top-scroll'));
final _bar = find.byKey(const ValueKey('wide-top-navigation'));
final _lens = find.byKey(const ValueKey('wide-top-glass-lens'));

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: _viewport, matching: find.byType(Scrollable)),
    )
    .position;

Future<void> _pumpStrip(
  WidgetTester tester,
  ValueNotifier<int> selection, {
  List<GlassTab> tabs = _tabs,
  ValueChanged<int>? onSelect,
  GlassQuality quality = GlassQuality.premium,
}) async {
  await tester.pumpWidget(
    GlassTheme(
      data: GlassThemeData(light: GlassThemeVariant(quality: quality)),
      child: MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: 'AppBar font'),
            child: ValueListenableBuilder<int>(
              valueListenable: selection,
              builder: (context, index, _) => TopGlassTabStrip(
                tabs: tabs,
                selectedIndex: index,
                onTabSelected: (index) {
                  selection.value = index;
                  onSelect?.call(index);
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectLensCovers(WidgetTester tester, Finder tab) {
  final indicator = tester.widget<AnimatedGlassIndicator>(_lens);
  final rect = tester.getRect(tab);
  expect(indicator.paintGlass, isTrue);
  expect(indicator.thickness, greaterThan(0));
  expect(indicator.exactWidth, closeTo(rect.width, .01));
  expect(
    tester.getRect(_bar).left + 12 + indicator.exactOffset!,
    closeTo(rect.left, .01),
  );
}

void main() {
  testWidgets('AppBar 内顺序为主页、设置、实例，点击传给导航且不触发拖窗', (tester) async {
    final chrome = _FakeChrome();
    final navigation = _FakeNavigation();
    await _pumpTopBar(
      tester,
      _items(3),
      chrome: chrome,
      navigation: navigation,
    );
    expect(tester.getSize(find.byType(AppTitleBar)).height, 50);
    expect(tester.getSize(_bar).height, 50);
    expect(
      tester.getCenter(_tab('home')).dx,
      lessThan(tester.getCenter(_tab('settings')).dx),
    );
    expect(
      tester.getCenter(_tab('settings')).dx,
      lessThan(tester.getCenter(_tab('inst0')).dx),
    );
    expect(
      find.descendant(of: _tab('home'), matching: find.text('主页')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _tab('settings'), matching: find.text('设置')),
      findsOneWidget,
    );
    await tester.tap(_tab('inst0'));
    await tester.pumpAndSettle();
    expect(navigation.selected, ['inst0']);
    expect(chrome.drags, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('按内容定宽，切换选中不抖动，内容居中且继承 AppBar 字体', (tester) async {
    final selection = ValueNotifier(0);
    addTearDown(selection.dispose);
    await _pumpStrip(tester, selection);
    final home = _tab('home');
    final instance = _tab('inst0');
    final widths = [
      for (final tab in [home, instance]) tester.getSize(tab).width,
    ];
    expect(widths.last, greaterThan(widths.first));
    expect(tester.getSize(_viewport), tester.getSize(_bar));
    expect(_position(tester).maxScrollExtent, 0);
    final label = find.descendant(
      of: instance,
      matching: find.text(_longLabel),
    );
    final icon = find.descendant(
      of: instance,
      matching: find.byIcon(Icons.play_circle),
    );
    expect(tester.widget<Text>(label).style!.fontFamily, 'AppBar font');
    expect(tester.widget<Text>(label).style!.fontWeight, FontWeight.w500);
    final content = tester.getRect(icon).expandToInclude(tester.getRect(label));
    expect(content.center.dx, closeTo(tester.getCenter(instance).dx, 1));
    expect(content.center.dy, closeTo(tester.getCenter(instance).dy, 1));
    _expectLensCovers(tester, home);

    await tester.tap(instance);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final moving = tester.widget<AnimatedGlassIndicator>(_lens);
    expect(moving.exactWidth, inExclusiveRange(widths.first, widths.last));
    expect(moving.velocity.abs(), greaterThan(0));
    await tester.pumpAndSettle();
    expect(selection.value, 2);
    expect([
      for (final tab in [home, instance]) tester.getSize(tab).width,
    ], widths);
    _expectLensCovers(tester, instance);
    expect(find.byType(AdaptiveGlass), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final overflow in [false, true]) {
    testWidgets('从选中镜头拖选，横向溢出：$overflow', (tester) async {
      if (overflow) {
        await tester.binding.setSurfaceSize(const Size(360, 300));
        addTearDown(() => tester.binding.setSurfaceSize(null));
      }
      final selection = ValueNotifier(0);
      addTearDown(selection.dispose);
      final selections = <int>[];
      await _pumpStrip(tester, selection, onSelect: selections.add);
      expect(_position(tester).maxScrollExtent > 0, overflow);
      final from = tester.getCenter(_tab('home'));
      final to = tester.getCenter(_tab('inst0'));
      final gesture = await tester.startGesture(
        from,
        kind: overflow ? PointerDeviceKind.mouse : PointerDeviceKind.touch,
      );
      await gesture.moveTo(to);
      await tester.pump();
      await gesture.moveBy(const Offset(1, 0));
      await tester.pump(const Duration(milliseconds: 220));
      expect(selection.value, 0);
      expect(_position(tester).pixels, 0);
      final lens = tester.widget<AnimatedGlassIndicator>(_lens);
      expect(lens.exactWidth, greaterThan(tester.getSize(_tab('home')).width));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(selections, [2]);
      expect(_position(tester).pixels, 0);
      _expectLensCovers(tester, _tab('inst0'));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (quality, overflow) in [
    (GlassQuality.standard, false),
    (GlassQuality.standard, true),
    (GlassQuality.premium, false),
    (GlassQuality.premium, true),
  ]) {
    testWidgets(
      'Lifted glass stays inside the top bar: $quality, overflow: $overflow',
      (tester) async {
        if (overflow) {
          await tester.binding.setSurfaceSize(const Size(360, 300));
          addTearDown(() => tester.binding.setSurfaceSize(null));
        }
        final selection = ValueNotifier(0);
        addTearDown(selection.dispose);
        await _pumpStrip(tester, selection, quality: quality);
        expect(_position(tester).maxScrollExtent > 0, overflow);
        final bar = tester.getRect(_bar);
        final glass = find.descendant(
          of: _lens,
          matching: find.byType(GlassEffect),
        );
        final restHeight = tester.getRect(glass).height;
        final gesture = await tester.startGesture(
          tester.getCenter(_tab('home')),
        );
        await gesture.moveTo(tester.getCenter(_tab('inst0')));
        await tester.pump();
        await gesture.moveBy(const Offset(4, -12));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final rect = tester.getRect(glass);
          expect(rect.top, greaterThan(bar.top));
          expect(rect.bottom, lessThan(bar.bottom));
        }
        expect(tester.getRect(glass).height, greaterThan(restHeight));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(selection.value, 2);
        expect(tester.getRect(glass).center.dy, closeTo(bar.center.dy, .01));
      },
    );
  }

  testWidgets('初始选中项滚入视野，从非选中项滑动只滚动，缩放窗口不跳回', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final selection = ValueNotifier(8);
    addTearDown(selection.dispose);
    final tabs = [
      ..._tabs,
      for (var i = 2; i < 12; i++)
        GlassTab(
          icon: const Icon(Icons.play_circle),
          label: 'Long instance $i',
          semanticsIdentifier: 'wide-top-inst$i',
        ),
    ];
    await _pumpStrip(tester, selection, tabs: tabs);
    final selected = _tab('inst6');
    final viewport = tester.getRect(_viewport);
    expect(_position(tester).pixels, greaterThan(0));
    expect(tester.getRect(selected).left, greaterThanOrEqualTo(viewport.left));
    expect(
      tester.getRect(selected).right,
      lessThanOrEqualTo(viewport.right + .01),
    );
    final initial = _position(tester).pixels;
    final oldExtent = _position(tester).maxScrollExtent;
    await tester.dragFrom(
      viewport.centerLeft + const Offset(44, 0),
      const Offset(110, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    final scrolled = _position(tester).pixels;
    expect(scrolled, lessThan(initial));
    expect(selection.value, 8);
    await tester.binding.setSurfaceSize(const Size(470, 300));
    await tester.pumpAndSettle();
    expect(_position(tester).pixels, scrolled);
    expect(_position(tester).maxScrollExtent, oldExtent - 50);
    expect(tester.takeException(), isNull);
  });
}
