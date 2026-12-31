import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/skeleton/screen/wide_screen_state.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/menu.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
import 'package:oasx/ui/skeleton/layout/submenu/submenu.dart';

class WideLayout extends ConsumerWidget {
  const WideLayout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placement = ref.watch(
      settingsProvider.select((settings) => settings.wideMenuPlacement),
    );
    final menusVisible = ref.watch(
      wideScreenStateProvider.select((state) => state.menusVisible),
    );
    if (placement == WideMenuPlacement.top) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const SkeletonAppBar(toolbarHeight: 50),
        body: LayoutBuilder(
          builder: (context, constraints) => [
            if (menusVisible)
              _HorizontalSidebar(maxWidth: constraints.maxWidth),
            mainArea.expandedFlex(),
          ].row(crossAxisAlignment: CrossAxisAlignment.stretch),
        ).safeArea(),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const SkeletonAppBar(toolbarHeight: 50),
      body: LayoutBuilder(
        builder: (context, constraints) => [
          if (menusVisible) _VerticalSidebar(maxWidth: constraints.maxWidth),
          if (!menusVisible) const SizedBox(width: 0),
          mainArea.expandedFlex(),
        ].row(crossAxisAlignment: CrossAxisAlignment.stretch),
      ).safeArea(),
    );
  }
}

// 左侧竖排布局：一级竖排菜单 + 可拖宽的二级菜单。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class _VerticalSidebar extends ConsumerWidget {
  const _VerticalSidebar({required this.maxWidth});

  final double maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submenuWidth = ref.watch(
      wideScreenStateProvider.select((state) => state.submenuWidth),
    );
    final width = math.min(MenuColumns.menuWidth + submenuWidth, maxWidth / 2);
    return [
      MenuColumns(
        menu: const SkeletonMenu(),
        submenu: const SkeletonSubmenu(),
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

  final double maxWidth;

  // 顶部横排下二级菜单卡片只留左侧与底部留白，右侧不留额外间距，与竖排布局一致。 见 docs/openspec/changes/style-sidebar-appbar/design.md
  static const double _leftInset = 10;
  static const double _bottomInset = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submenuWidth = ref.watch(
      wideScreenStateProvider.select((state) => state.submenuWidth),
    );
    final width = math.min(submenuWidth + _leftInset, maxWidth / 2);
    return [
      const ThemeSurface(child: SkeletonSubmenu())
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
