import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_basics_view.dart';
import 'package:oasx/ui/home/component_gallery/component_feedback_view.dart';
import 'package:oasx/ui/home/component_gallery/component_layout_view.dart';
import 'package:oasx/ui/home/component_gallery/component_motion_view.dart';
import 'package:oasx/ui/home/component_gallery/component_risk_view.dart';
import 'package:oasx/ui/home/component_gallery/component_rows_view.dart';
import 'package:oasx/ui/home/component_gallery/component_theme_bar.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';
import 'package:oasx/ui/submenu/menu_data.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../../store/support/storage_test_support.dart';

// 展示页是组件系统的验收面：分类页各占 home 二级菜单的一个条目， 外观切换走真实设置而不是页面自己的主题状态。 见 docs/openspec/changes/component-system/design.md
void main() {
  Future<ProviderContainer> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1400);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        ...storageOverrides(),
        settingsProvider.overrideWith(_ModeOnlySettings.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(body: page),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  test('home 二级菜单的「组件」分支直接列出七个分类页', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final branches = container.read(secondaryMenuProvider('home'));
    final group = branches.singleWhere((branch) => branch.label == '组件');
    final pages = [
      (
        view: ComponentBasicsView.path,
        label: '基础组件',
        meta: ComponentBasicsView.routeMeta,
      ),
      (
        view: ComponentRowsView.path,
        label: '列表与卡片',
        meta: ComponentRowsView.routeMeta,
      ),
      (
        view: ComponentFeedbackView.path,
        label: '反馈与空态',
        meta: ComponentFeedbackView.routeMeta,
      ),
      (
        view: ComponentLayoutView.path,
        label: '布局与滚动',
        meta: ComponentLayoutView.routeMeta,
      ),
      (
        view: ComponentMotionView.path,
        label: '动效与图形',
        meta: ComponentMotionView.routeMeta,
      ),
      (
        view: ComponentRiskView.path,
        label: '风险与系统',
        meta: ComponentRiskView.routeMeta,
      ),
      (
        view: ComponentSubmenuView.path,
        label: '子菜单',
        meta: ComponentSubmenuView.routeMeta,
      ),
    ];
    expect(group.items.length, pages.length);
    for (var i = 0; i < pages.length; i++) {
      final item = group.items[i];
      final destination = pages[i].meta[MainDestination.metaKey]!;
      expect(item.label, pages[i].label);
      expect(item.path, '/${pages[i].view}');
      expect(item.id, destination.id);
      expect(destination.primaryMenuId, 'home');
    }
  });

  testWidgets('基础组件页把状态、胶囊、搜索与面包屑都摆出来', (tester) async {
    await pumpPage(tester, const ComponentBasicsView());
    expect(find.text('StatusDot / StatusChip'), findsOneWidget);
    expect(find.text('运行中'), findsWidgets);
    expect(find.text('跟随系统'), findsOneWidget);
    expect(find.text('SearchCapsule / SearchCapsuleButton'), findsOneWidget);
    expect(find.text('BreadcrumbRow / BreadcrumbCapsule'), findsOneWidget);
  });

  testWidgets('列表与卡片页', (tester) async {
    await pumpPage(tester, const ComponentRowsView());
    expect(find.text('ListPageRow / ListPageCard'), findsOneWidget);
    expect(find.text('自动化任务'), findsWidgets);
    expect(find.text('ReadListStatus'), findsOneWidget);
  });

  testWidgets('反馈与空态页', (tester) async {
    await pumpPage(tester, const ComponentFeedbackView());
    expect(find.text('showFeedback'), findsOneWidget);
    expect(find.text('EmptyView'), findsOneWidget);
    expect(find.text('SmoothSize'), findsOneWidget);
  });

  testWidgets('布局与滚动页', (tester) async {
    await pumpPage(tester, const ComponentLayoutView());
    expect(find.text('ExpandReveal'), findsOneWidget);
    expect(find.text('ScrollEdgeFade'), findsOneWidget);
    expect(find.text('EasedKeyboardInset'), findsOneWidget);
  });

  testWidgets('动效与图形页', (tester) async {
    await pumpPage(tester, const ComponentMotionView());
    expect(find.text('Pressable'), findsOneWidget);
    expect(find.text('RollingCount'), findsOneWidget);
    expect(find.text('imageForDisplay'), findsOneWidget);
  });

  testWidgets('风险与系统页', (tester) async {
    await pumpPage(tester, const ComponentRiskView());
    expect(find.text('confirmRisk / RiskNoticeSheet'), findsOneWidget);
    expect(find.text('每次确认'), findsOneWidget);
    expect(find.text('UiTrace / uiTrace'), findsOneWidget);
  });

  testWidgets('外观切换写回设置，不自建主题状态', (tester) async {
    final container = await pumpPage(tester, const ComponentBasicsView());
    expect(find.byType(ComponentThemeBar), findsOneWidget);
    await tester.tap(find.textContaining('外观：'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('深色').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
  });
}

// 只改内存里的主题模式：测试不初始化持久化，避免遗留待处理的存储定时器。 见 docs/openspec/changes/component-system/design.md
class _ModeOnlySettings extends SettingsController {
  @override
  AppSettings build() => const AppSettings();

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    state = AppSettings(
      themeMode: mode,
      glassRenderMode: state.glassRenderMode,
    );
  }
}
