import 'package:flutter/material.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/menu_logo_button.dart';

class MediumAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MediumAppBar({
    super.key,
    this.title,
    this.leading,
    this.drawerOpen = false,
    this.actions,
    this.content,
    this.toolbarHeight,
    this.titleSpacing,
    this.transparent = true,
  });

  final String? title;
  final Widget? leading;
  final bool drawerOpen;
  final Widget? actions;
  final Widget? content;
  final double? toolbarHeight;
  final double? titleSpacing;
  final bool transparent;

  @override
  Size get preferredSize =>
      AppTitleBar.sizeFor(toolbarHeight ?? kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppTitleBar(
      transparent: transparent,
      toolbarHeight: toolbarHeight ?? kToolbarHeight,
      titleSpacing: titleSpacing,
      title: '',
      titleWidget: content == null
          ? SkeletonPageTitle(
              format: (state) => 'OASX · ${title ?? state.title}',
            )
          : null,
      content: content,
      showAppIcon: leading != null,
      leading:
          leading ??
          Builder(
            builder: (context) {
              final scaffold = Scaffold.of(context);
              return MenuLogoButton(
                menusVisible: drawerOpen,
                onPressed: drawerOpen
                    ? scaffold.closeDrawer
                    : scaffold.openDrawer,
              );
            },
          ),
      actions: actions,
    );
  }
}
