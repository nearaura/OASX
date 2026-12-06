import 'package:flutter/material.dart';

typedef MenuBuilder = Widget Function(VoidCallback? onNavigate);

class MenuColumns extends StatelessWidget {
  const MenuColumns({
    super.key,
    required this.menu,
    required this.submenu,
    this.compact = false,
  });

  static const double preferredWidth = 320;
  static const double compactWidth = 254;

  final Widget menu;
  final Widget submenu;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 72, child: menu),
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Align(alignment: Alignment.topLeft, child: submenu),
            ),
          ),
        ],
      );
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
