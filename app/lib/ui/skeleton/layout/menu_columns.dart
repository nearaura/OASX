import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/surfaces/theme_surface.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

class MenuColumns extends StatelessWidget {
  const MenuColumns({
    super.key,
    required this.menu,
    required this.submenu,
    this.compact = false,
    this.submenuWidth = WideScreenState.defaultSubmenuWidth,
    this.submenuBottomInset = true,
  });

  static const double preferredWidth = 320;
  static const double menuWidth = 72;

  final Widget menu;
  final Widget submenu;
  final bool compact;
  final double submenuWidth;
  final bool submenuBottomInset;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return [
        menu.sizedBox(width: menuWidth),
        ThemeSurface(
          margin: submenuBottomInset
              ? const EdgeInsets.only(bottom: 10)
              : EdgeInsets.zero,
          tier: GlassTier.submenu,
          child: Material(
            type: MaterialType.transparency,
            child: submenu.align(alignment: Alignment.topLeft),
          ),
        ).sizedBox(width: submenuWidth),
      ].row(crossAxisAlignment: CrossAxisAlignment.stretch);
    }
    return Material(
      type: MaterialType.transparency,
      child: [
        menu.expandedFlex(2),
        const VerticalDivider(width: 1),
        ThemeSurface(
          margin: submenuBottomInset
              ? const EdgeInsets.only(bottom: 10)
              : EdgeInsets.zero,
          tier: GlassTier.submenu,
          child: Material(
            type: MaterialType.transparency,
            child: submenu.align(alignment: Alignment.topLeft),
          ),
        ).expandedFlex(3),
        const VerticalDivider(width: 1),
      ].row(crossAxisAlignment: CrossAxisAlignment.stretch),
    );
  }
}
