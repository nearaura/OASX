import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/skeleton/layout/appbar/medium_appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/medium_menu.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
import 'package:oasx/ui/skeleton/layout/submenu/medium_submenu.dart';

class MediumLayout extends StatefulWidget {
  const MediumLayout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  State<MediumLayout> createState() => _MediumLayoutState();
}

class _MediumLayoutState extends State<MediumLayout> {
  bool _drawerOpen = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: MediumAppBar(drawerOpen: _drawerOpen),
      onDrawerChanged: (open) => setState(() => _drawerOpen = open),
      drawer: Drawer(
        width: MenuColumns.preferredWidth,
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: LiquidSurface.overlay(
          child: Builder(
            builder: (context) => const MenuColumns(
              menu: MediumMenu(),
              submenu: MediumSubmenu(),
              submenuBottomInset: false,
            ).safeArea(),
          ),
        ),
      ),
      body: widget.mainArea.safeArea(),
    );
  }
}
