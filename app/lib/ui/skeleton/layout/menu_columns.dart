import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';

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
      return [
        menu.sizedBox(width: 72),
        ThemeSurface(
          margin: const EdgeInsets.only(bottom: 10),
          child: Material(
            type: MaterialType.transparency,
            child: submenu.align(alignment: Alignment.topLeft),
          ),
        ).expandedFlex(),
      ].row(crossAxisAlignment: CrossAxisAlignment.stretch);
    }
    return Material(
      type: MaterialType.transparency,
      child: [
        menu.expandedFlex(2),
        const VerticalDivider(width: 1),
        submenu.expandedFlex(3),
        const VerticalDivider(width: 1),
      ].row(crossAxisAlignment: CrossAxisAlignment.stretch),
    );
  }
}
