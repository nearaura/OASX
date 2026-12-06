import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'menu_columns.dart';

class WideLayout extends StatelessWidget {
  const WideLayout({
    super.key,
    required this.title,
    required this.status,
    required this.menu,
    required this.submenu,
    required this.mainArea,
    required this.menusVisible,
    required this.onToggleMenus,
  });

  final String title;
  final Widget? status;
  final Widget menu;
  final Widget submenu;
  final Widget mainArea;
  final bool menusVisible;
  final VoidCallback onToggleMenus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: menusVisible ? '收起菜单' : '展开菜单',
          icon: const Icon(Icons.menu),
          onPressed: onToggleMenus,
        ),
        actions: status == null ? null : [status!],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: menusVisible
                    ? math.min(
                        MenuColumns.preferredWidth,
                        constraints.maxWidth / 2,
                      )
                    : 0,
                child: menusVisible
                    ? MenuColumns(menu: menu, submenu: submenu)
                    : null,
              ),
              Expanded(child: mainArea),
            ],
          ),
        ),
      ),
    );
  }
}
