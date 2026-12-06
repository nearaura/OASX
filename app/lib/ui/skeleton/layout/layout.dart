import 'package:flutter/material.dart';

import 'medium.dart';
import 'menu_columns.dart';
import 'narrow.dart';
import 'wide.dart';

enum WindowLayout {
  wide,
  medium,
  narrow;

  static WindowLayout forSize(Size size) {
    final ratio = size.aspectRatio;
    if (ratio >= 1.35) return wide;
    if (ratio >= .85) return medium;
    return narrow;
  }
}

class HomeLayout extends StatefulWidget {
  const HomeLayout({
    super.key,
    required this.title,
    required this.submenuTitle,
    required this.menu,
    required this.submenu,
    required this.mainArea,
    this.status,
  });

  final String title;
  final String submenuTitle;
  final MenuBuilder menu;
  final MenuBuilder submenu;
  final Widget Function(WindowLayout layout) mainArea;
  final Widget? status;

  @override
  State<HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends State<HomeLayout> {
  final _mainAreaKey = GlobalKey();
  bool _menusVisible = true;
  NarrowPage _narrowPage = NarrowPage.main;

  void _showNarrowPage(NarrowPage page) => setState(() => _narrowPage = page);

  @override
  Widget build(BuildContext context) {
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    final mainArea = KeyedSubtree(
      key: _mainAreaKey,
      child: widget.mainArea(layout),
    );
    return switch (layout) {
      WindowLayout.wide => WideLayout(
        title: widget.title,
        status: widget.status,
        menu: widget.menu(null),
        submenu: widget.submenu(() => _showNarrowPage(NarrowPage.main)),
        mainArea: mainArea,
        menusVisible: _menusVisible,
        onToggleMenus: () => setState(() => _menusVisible = !_menusVisible),
      ),
      WindowLayout.medium => MediumLayout(
        title: widget.title,
        status: widget.status,
        menu: widget.menu(null),
        submenu: widget.submenu,
        mainArea: mainArea,
        onDestinationSelected: () => _showNarrowPage(NarrowPage.main),
      ),
      WindowLayout.narrow => NarrowLayout(
        title: widget.title,
        submenuTitle: widget.submenuTitle,
        status: widget.status,
        menu: widget.menu,
        submenu: widget.submenu,
        mainArea: mainArea,
        page: _narrowPage,
        onPageChanged: _showNarrowPage,
      ),
    };
  }
}
