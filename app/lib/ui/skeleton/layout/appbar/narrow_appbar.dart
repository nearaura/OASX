import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';
import 'package:oasx/ui/ui_state/skeleton/appbar_state.dart';

class NarrowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NarrowAppBar({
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
              format: (state) {
                final rawTitle = title ?? state.title;
                return state.isMenuRoute ? rawTitle : 'OASX · $rawTitle';
              },
            )
          : null,
      content: content,
      leading: leading ?? const _MenuBackButton(),
      actions: actions,
    );
  }
}

class _MenuBackButton extends ConsumerWidget {
  const _MenuBackButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(
      appBarStateProvider.select((state) => state.showBackButton),
    );
    return visible
        ? BackButton(
            onPressed: () => ref.read(shellNavigationProvider).returnToMenu(),
          )
        : const SizedBox.shrink();
  }
}
