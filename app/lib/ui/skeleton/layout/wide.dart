import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';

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
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(scaffoldBackgroundColor: Colors.transparent),
      child: Scaffold(
        appBar: AppTitleBar(
          toolbarHeight: 50,
          titleSpacing: 2,
          title: title,
          titleStyle: const TextStyle(fontSize: 16),
          leading: IconButton(
            tooltip: menusVisible ? '收起菜单' : '展开菜单',
            icon: const Icon(Icons.menu),
            onPressed: onToggleMenus,
          ),
          actions: status,
        ),
        body: ThemeBody(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: menusVisible
                        ? math.min(
                            MenuColumns.compactWidth,
                            constraints.maxWidth / 2,
                          )
                        : 0,
                    child: menusVisible
                        ? MenuColumns(
                            menu: menu,
                            submenu: submenu,
                            compact: true,
                          )
                        : null,
                  ),
                  Expanded(child: mainArea),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
