import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/args/args_fixture_view.dart';
import 'package:oasx/ui/args/args_legacy_fixture_view.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_basics_view.dart';
import 'package:oasx/ui/home/component_gallery/component_feedback_view.dart';
import 'package:oasx/ui/home/component_gallery/component_layout_view.dart';
import 'package:oasx/ui/home/component_gallery/component_motion_view.dart';
import 'package:oasx/ui/home/component_gallery/component_risk_view.dart';
import 'package:oasx/ui/home/component_gallery/component_rows_view.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';
import 'package:oasx/ui/submenu/menu_data.dart';

void main() {
  test('home 二级菜单的「组件」分支直接列出九个展示页', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final branches = container.read(subMenuProvider('home'));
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
      (
        view: ArgsFixtureView.path,
        label: '参数夹具',
        meta: ArgsFixtureView.routeMeta,
      ),
      (
        view: ArgsLegacyFixtureView.path,
        label: '旧版兼容夹具',
        meta: ArgsLegacyFixtureView.routeMeta,
      ),
    ];
    expect(group.items.length, pages.length);
    for (var i = 0; i < pages.length; i++) {
      final item = group.items[i];
      final destination = pages[i].meta[MainDestination.metaKey]!;
      expect(item.label, pages[i].label);
      expect(item.path, '/app/${pages[i].view}');
      expect(item.id, destination.id);
      expect(destination.menuId, 'home');
    }
  });
}
