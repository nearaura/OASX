import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/menu.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
import 'package:oasx/ui/skeleton/layout/submenu/submenu.dart';

class MediumLayout extends StatelessWidget {
  const MediumLayout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const SkeletonAppBar(),
      drawer: Drawer(
        width: MenuColumns.preferredWidth,
        backgroundColor: Colors.transparent,
        elevation: 0,
        // 抽屉里二级菜单卡片贴住抽屉底部，不再多留 10dp 底边距。 见 docs/openspec/changes/style-sidebar-appbar/design.md
        child: LiquidSurface.overlay(
          child: Builder(
            builder: (context) => const MenuColumns(
              menu: SkeletonMenu(),
              submenu: SkeletonSubmenu(),
              submenuBottomInset: false,
            ).safeArea(),
          ),
        ),
      ),
      body: mainArea.safeArea(),
    );
  }
}
