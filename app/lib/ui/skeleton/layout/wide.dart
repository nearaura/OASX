import 'dart:math' as math;

import 'package:chinese_font_library/chinese_font_library.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
    final textTheme = theme.textTheme.apply(
      fontFamily: 'LatoLato',
      fontFamilyFallback: const ['sans-serif'],
    );
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: Colors.transparent,
        textTheme: kIsWeb
            ? textTheme
            : textTheme.useSystemChineseFont(theme.brightness),
      ),
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 50,
          titleSpacing: 2,
          title: Text(title, style: const TextStyle(fontSize: 16)),
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: menusVisible ? '收起菜单' : '展开菜单',
            icon: const Icon(Icons.menu),
            onPressed: onToggleMenus,
          ),
          actions: status == null ? null : [status!],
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
