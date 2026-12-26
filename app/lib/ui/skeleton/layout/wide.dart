import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';

class WideLayout extends StatefulWidget {
  const WideLayout({
    super.key,
    required this.title,
    required this.menu,
    required this.submenu,
    required this.mainArea,
    required this.menusVisible,
    required this.onToggleMenus,
  });

  final String title;
  final Widget menu;
  final Widget submenu;
  final Widget mainArea;
  final bool menusVisible;
  final VoidCallback onToggleMenus;

  @override
  State<WideLayout> createState() => _WideLayoutState();
}

class _WideLayoutState extends State<WideLayout> {
  double _submenuWidth = MenuColumns.defaultSubmenuWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppTitleBar(
        transparent: true,
        toolbarHeight: 50,
        titleSpacing: 2,
        title: widget.title,
        leading: IconButton(
          tooltip: widget.menusVisible
              ? 'menuCollapse'.tr()
              : 'menuExpand'.tr(),
          icon: const Icon(Icons.menu),
          onPressed: widget.onToggleMenus,
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => [
          widget.menusVisible
              ? [
                  MenuColumns(
                    menu: widget.menu,
                    submenu: widget.submenu,
                    compact: true,
                    submenuWidth: _submenuWidth,
                  ).sizedBox(
                    width: math.min(
                      MenuColumns.primaryMenuWidth + _submenuWidth,
                      constraints.maxWidth / 2,
                    ),
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.resizeLeftRight,
                    child: const SizedBox.expand().gestureDetector(
                      key: const ValueKey('submenu-width-resizer'),
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          _submenuWidth = (_submenuWidth + details.delta.dx)
                              .clamp(
                                MenuColumns.defaultSubmenuWidth,
                                MenuColumns.maximumSubmenuWidth,
                              );
                        });
                      },
                    ),
                  ).positioned(top: 0, bottom: 0, right: 0, width: 8),
                ].stack(clipBehavior: Clip.none)
              : const SizedBox(width: 0),
          widget.mainArea.expandedFlex(),
        ].row(crossAxisAlignment: CrossAxisAlignment.stretch),
      ).safeArea(),
    );
  }
}
