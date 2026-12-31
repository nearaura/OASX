import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart'
    show menuIndexOf, menuProvider;
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/overview/overview_view.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/submenu/menu_data.dart'
    show subMenuIndexOf, subMenuIdForPath, subMenuProvider;

// 骨架内统一的导航动作入口：页面跳转、转场方向、一级菜单选择都从这里发起。 见 docs/openspec/changes/style-sidebar-appbar/design.md
final shellNavigationProvider = Provider<ShellNavigation>(ShellNavigation.new);

class ShellNavigation {
  const ShellNavigation(this._ref);

  final Ref _ref;

  PageTransitionDirection _directionFor(String path) {
    if (path == '/app/menu' || path.startsWith('/app/menu/')) {
      return PageTransitionDirection.up;
    }
    if (_ref.read(navigationProvider).isMenuRoute) {
      return PageTransitionDirection.down;
    }
    final current = _ref.read(navigationProvider).active;
    if (current == null) return PageTransitionDirection.down;
    final menu = _ref.read(menuProvider);
    final groupId = _ref
        .read(appRouterProvider)
        .resolveTarget(path)
        ?.destination
        ?.menuId;
    if (groupId == null) return PageTransitionDirection.down;
    if (current.menuId != groupId) {
      final from = menuIndexOf(menu, current.menuId);
      final to = menuIndexOf(menu, groupId);
      return to != null && from != null && to < from
          ? PageTransitionDirection.up
          : PageTransitionDirection.down;
    }
    final branches = _ref.read(subMenuProvider(groupId));
    final from = subMenuIndexOf(branches, current.subMenuId);
    final target = subMenuIdForPath(branches, path);
    final to = subMenuIndexOf(branches, target);
    return to != null && from != null && to < from
        ? PageTransitionDirection.up
        : PageTransitionDirection.down;
  }

  void open(BuildContext context, String path) {
    _open(path);
  }

  void _open(String path, {PageChange change = PageChange.replace}) {
    _ref
        .read(navigationProvider.notifier)
        .open(path, change: change, direction: _directionFor(path));
  }

  void browse(String groupId) {
    _ref.read(navigationProvider.notifier).browse(groupId);
  }

  void openMenuDefault(String id) => _open(switch (id) {
    'home' => '/app/${HomeView.path}',
    'settings' => '/app/${SettingsView.path}',
    _ =>
      '/app/${OverviewView.path.replaceFirst(':instanceId', Uri.encodeComponent(id))}',
  });

  void openMenu(BuildContext context) =>
      _open('/app/menu', change: PageChange.push);

  void returnToMenu() {
    final navigation = _ref.read(navigationProvider.notifier);
    if (navigation.history.reversed.skip(1).firstOrNull == '/app/menu') {
      navigation.back();
    } else {
      _open('/app/menu');
    }
  }

  void returnToMain(BuildContext context) =>
      _open(_ref.read(shareStateProvider).returnPath);
}
