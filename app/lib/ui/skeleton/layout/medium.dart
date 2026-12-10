import 'package:flutter/material.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';

class MediumLayout extends StatelessWidget {
  const MediumLayout({
    super.key,
    required this.title,
    required this.status,
    required this.menu,
    required this.submenu,
    required this.mainArea,
  });

  final String title;
  final Widget? status;
  final Widget menu;
  final MenuBuilder submenu;
  final Widget mainArea;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: '打开菜单抽屉',
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: status == null ? null : [status!],
      ),
      drawer: Drawer(
        width: MenuColumns.preferredWidth,
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: LiquidSurface.overlay(
          child: SafeArea(
            child: Builder(
              builder: (context) => MenuColumns(
                menu: menu,
                submenu: submenu(Scaffold.of(context).closeDrawer),
              ),
            ),
          ),
        ),
      ),
      body: ThemeBody(child: SafeArea(child: mainArea)),
    );
  }
}
