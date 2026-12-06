import 'package:flutter/material.dart';

typedef MenuBuilder = Widget Function(VoidCallback? onNavigate);

class MenuColumns extends StatelessWidget {
  const MenuColumns({super.key, required this.menu, required this.submenu});

  static const double preferredWidth = 320;

  final Widget menu;
  final Widget submenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Row(
        children: [
          Expanded(flex: 2, child: menu),
          const VerticalDivider(width: 1),
          Expanded(flex: 3, child: submenu),
          const VerticalDivider(width: 1),
        ],
      ),
    );
  }
}
