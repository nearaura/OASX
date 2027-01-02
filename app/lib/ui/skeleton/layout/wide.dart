import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/component/sidebar_reveal.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/skeleton/layout/appbar/wide_appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_menu.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
import 'package:oasx/ui/skeleton/layout/submenu/wide_submenu.dart';
import 'package:oasx/ui/ui_state/skeleton/layout_state.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

class WideLayout extends StatelessWidget {
  const WideLayout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: const WideAppBar(),
    body: _WideBody(mainArea: mainArea).safeArea(),
  );
}

class _WideBody extends ConsumerWidget {
  const _WideBody({required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placement = ref.watch(wideMenuPlacementProvider);
    final menusVisible = ref.watch(wideMenusVisibleProvider);
    final submenuWidth = ref.watch(wideSubmenuWidthProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final sidebarWidth = math.min(
          placement == WideMenuPlacement.top
              ? submenuWidth + _HorizontalSidebar._leftInset
              : MenuColumns.menuWidth + submenuWidth,
          constraints.maxWidth / 2,
        );
        return [
          SidebarReveal(
            visible: menusVisible,
            width: sidebarWidth,
            replayTrigger: placement,
            child: placement == WideMenuPlacement.top
                ? _HorizontalSidebar(maxWidth: constraints.maxWidth)
                : _VerticalSidebar(maxWidth: constraints.maxWidth),
          ),
          mainArea.expandedFlex(),
        ].row(crossAxisAlignment: CrossAxisAlignment.stretch);
      },
    );
  }
}

// 左侧竖排布局：一级竖排菜单 + 可拖宽的二级菜单。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class _VerticalSidebar extends ConsumerWidget {
  const _VerticalSidebar({required this.maxWidth});

  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submenuWidth = ref.watch(wideSubmenuWidthProvider);
    final width = math.min(MenuColumns.menuWidth + submenuWidth, maxWidth / 2);
    return [
      MenuColumns(
        menu: const MenuRevealGroup(index: 0, child: WideMenu()),
        submenu: const WideSubmenu(),
        compact: true,
        submenuWidth: submenuWidth,
      ).sizedBox(width: width),
      const _SubmenuWidthHandle().positioned(
        top: 0,
        bottom: 0,
        right: 0,
        width: 8,
      ),
    ].stack(clipBehavior: Clip.none);
  }
}

// 顶部横排布局：一级菜单在顶栏，左侧只留可拖宽的二级菜单。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class _HorizontalSidebar extends ConsumerWidget {
  const _HorizontalSidebar({required this.maxWidth});

  static const double _leftInset = 10;
  static const double _bottomInset = 10;

  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submenuWidth = ref.watch(wideSubmenuWidthProvider);
    final width = math.min(submenuWidth + _leftInset, maxWidth / 2);
    return [
      const ThemeSurface(tier: GlassTier.submenu, child: WideSubmenu())
          .paddingOnly(left: _leftInset, bottom: _bottomInset)
          .sizedBox(width: width, height: double.infinity),
      const _SubmenuWidthHandle().positioned(
        top: 0,
        bottom: 0,
        right: 0,
        width: 12,
      ),
    ].stack(clipBehavior: Clip.none);
  }
}

class _SubmenuWidthHandle extends ConsumerWidget {
  const _SubmenuWidthHandle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeLeftRight,
      child: const SizedBox.expand().gestureDetector(
        key: const ValueKey('submenu-width-resizer'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) {
          final notifier = ref.read(wideScreenStateProvider.notifier);
          final current = ref.read(wideScreenStateProvider).submenuWidth;
          notifier.setSubmenuWidth(current + details.delta.dx);
        },
      ),
    );
  }
}
