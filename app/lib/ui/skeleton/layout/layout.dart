import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/layout/medium.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/skeleton/layout/wide.dart';

class Layout extends StatefulWidget {
  const Layout({
    super.key,
    required this.title,
    required this.submenuTitle,
    required this.menu,
    required this.submenu,
    required this.mainArea,
    required this.narrowPage,
    required this.openMenu,
    required this.returnToMain,
    this.status,
  });

  final String title;
  final String submenuTitle;
  final Widget menu;
  final MenuBuilder submenu;
  final Widget mainArea;
  final NarrowPage narrowPage;
  final VoidCallback openMenu;
  final VoidCallback returnToMain;
  final Widget? status;

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  final _mainAreaKey = GlobalKey();
  bool _menusVisible = true;

  @override
  Widget build(BuildContext context) {
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    final mainArea = KeyedSubtree(key: _mainAreaKey, child: widget.mainArea);
    return LiquidGlassScope(
      child: [
        const Positioned.fill(child: ThemeBackdrop()),
        Positioned.fill(
          child: switch (layout) {
            WindowLayout.wide => WideLayout(
              title: widget.title,
              status: widget.status,
              menu: widget.menu,
              submenu: widget.submenu(null),
              mainArea: mainArea,
              menusVisible: _menusVisible,
              onToggleMenus: () =>
                  setState(() => _menusVisible = !_menusVisible),
            ),
            WindowLayout.medium => MediumLayout(
              title: widget.title,
              status: widget.status,
              menu: widget.menu,
              submenu: widget.submenu,
              mainArea: mainArea,
            ),
            WindowLayout.narrow => NarrowLayout(
              title: widget.title,
              submenuTitle: widget.submenuTitle,
              status: widget.status,
              mainArea: mainArea,
              page: widget.narrowPage,
              openMenu: widget.openMenu,
              returnToMain: widget.returnToMain,
            ),
          },
        ),
      ].stack(fit: StackFit.expand),
    );
  }
}
