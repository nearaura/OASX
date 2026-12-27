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

class _ModeOnlySettings extends SettingsController {@override AppSettings build() => const AppSettings(); @override Future<void> setThemeMode(ThemeMode mode) async {state = AppSettings(themeMode: mode, glassRenderMode: state.glassRenderMode);}}

void main() {
  Future<ProviderContainer> pumpPage(WidgetTester tester, Widget page) async {tester.view.devicePixelRatio = 1; tester.view.physicalSize = const Size(900, 1400); addTearDown(tester.view.reset); final container = ProviderContainer(overrides: [...storageOverrides(), settingsProvider.overrideWith(_ModeOnlySettings.new)]); addTearDown(container.dispose); await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp(theme: buildLightTheme(), home: Scaffold(body: page)))); await tester.pump(); return container;}
  test('home 二级菜单的「组件」分支直接列出七个分类页', () {final container = ProviderContainer(); addTearDown(container.dispose); final branches = container.read(secondaryMenuProvider('home')); final group = branches.singleWhere((branch) => branch.label == '组件'); final pages = [(view: ComponentBasicsView.path, label: '基础组件', meta: ComponentBasicsView.routeMeta), (view: ComponentRowsView.path, label: '列表与卡片', meta: ComponentRowsView.routeMeta), (view: ComponentFeedbackView.path, label: '反馈与空态', meta: ComponentFeedbackView.routeMeta), (view: ComponentLayoutView.path, label: '布局与滚动', meta: ComponentLayoutView.routeMeta), (view: ComponentMotionView.path, label: '动效与图形', meta: ComponentMotionView.routeMeta), (view: ComponentRiskView.path, label: '风险与系统', meta: ComponentRiskView.routeMeta), (view: ComponentSubmenuView.path, label: '子菜单', meta: ComponentSubmenuView.routeMeta)]; expect(group.items.length, pages.length); for (var i = 0; i < pages.length; i++) {final item = group.items[i]; final destination = pages[i].meta[MainDestination.metaKey]!; expect(item.label, pages[i].label); expect(item.path, '/${pages[i].view}'); expect(item.id, destination.id); expect(destination.primaryMenuId, 'home');}});
}
