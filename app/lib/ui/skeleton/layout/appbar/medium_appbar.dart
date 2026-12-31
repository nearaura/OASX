import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';

class MediumAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MediumAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.content,
    this.toolbarHeight,
    this.titleSpacing,
    this.transparent = true,
  });

  final String? title;
  final Widget? leading;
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
      leading:
          leading ??
          Builder(
            builder: (context) => IconButton(
              tooltip: 'layoutOpenMenuDrawer'.tr(),
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
      actions: actions,
    );
  }
}
