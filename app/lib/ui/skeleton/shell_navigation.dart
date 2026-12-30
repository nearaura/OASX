import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart'
    show primaryMenuIndexOf, primaryMenuProvider;
import 'package:oasx/ui/common/navigator/page_navigation.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/overview/overview_view.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/skeleton/router/app_router.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/submenu/menu_data.dart'
    show secondaryMenuIndexOf, secondaryMenuIdForPath, secondaryMenuProvider;

// 骨架内统一的导航动作入口：页面跳转、转场方向、一级菜单选择都从这里发起。 见 docs/openspec/changes/style-sidebar-appbar/design.md
final shellNavigationProvider = Provider<ShellNavigation>(ShellNavigation.new);

class ShellNavigation {
  const ShellNavigation(this._ref);

  final Ref _ref;

  PageTransitionDirection _directionFor(BuildContext context, String path) {
    final router = AutoRouter.of(context);
    if (path == '/menu' || path.startsWith('/menu/')) {
      return PageTransitionDirection.up;
    }
    if (router.current.name == MenuRoute.name ||
        router.current.name == SubmenuRoute.name) {
      return PageTransitionDirection.down;
    }
    final current = _ref.read(navigationProvider).active;
    if (current == null) return PageTransitionDirection.down;
    final primary = _ref.read(primaryMenuProvider);
    final groupId = _ref.read(shareStateProvider).selectedGroupId;
    if (current.primaryMenuId != groupId) {
      final from = primaryMenuIndexOf(primary, current.primaryMenuId);
      final to = primaryMenuIndexOf(primary, groupId);
      return to != null && from != null && to < from
          ? PageTransitionDirection.up
          : PageTransitionDirection.down;
    }
    final branches = _ref.read(secondaryMenuProvider(groupId));
    final from = secondaryMenuIndexOf(branches, current.secondaryMenuId);
    final target = secondaryMenuIdForPath(branches, path);
    final to = secondaryMenuIndexOf(branches, target);
    return to != null && from != null && to < from
        ? PageTransitionDirection.up
        : PageTransitionDirection.down;
  }

  void open(BuildContext context, String path) {
    final target = path.startsWith('/') ? path.substring(1) : path;
    replacePathWithPageTransition(
      context,
      AutoRouter.of(context),
      target,
      direction: _directionFor(context, path),
    );
  }

  void browse(String groupId) {
    _ref.read(navigationProvider.notifier).browse(groupId);
  }

  void openPrimary(String id) {
    final path = switch (id) {
      'home' => '/${HomeView.path}',
      'settings' => '/${SettingsView.path}',
      _ =>
        '/${OverviewView.path.replaceFirst(':instanceId', Uri.encodeComponent(id))}',
    };
    final destination = _ref.read(appRouterProvider).mainDestinationFor(path);
    if (destination != null) {
      _ref.read(navigationProvider.notifier).requestDestination(destination);
    }
  }

  void openMenu(BuildContext context) => open(context, '/menu');

  void returnToMain(BuildContext context) =>
      open(context, _ref.read(shareStateProvider).returnPath);
}
