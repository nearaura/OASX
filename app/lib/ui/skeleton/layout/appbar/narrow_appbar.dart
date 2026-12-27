import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar_state.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';

class NarrowAppBar extends ConsumerWidget {
  const NarrowAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.content,
    this.toolbarHeight,
    this.titleSpacing,
    this.transparent = true,
    required this.customWindowChrome,
  });

  final String? title;
  final Widget? leading;
  final Widget? actions;
  final Widget? content;
  final double? toolbarHeight;
  final double? titleSpacing;
  final bool transparent;
  final bool customWindowChrome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(shareStateProvider);
    final rawTitle = title ?? ref.watch(appBarStateProvider).title;
    final displayTitle = share.isMenuRoute ? rawTitle : 'OASX · $rawTitle';
    return AppTitleBar(
      transparent: transparent,
      customWindowChrome: customWindowChrome,
      title: displayTitle,
      content: content,
      toolbarHeight: toolbarHeight ?? kToolbarHeight,
      titleSpacing: titleSpacing,
      leading:
          leading ??
          (share.isMenuRoute && share.menuSection != null
              ? BackButton(
                  onPressed: () =>
                      ref.read(shellNavigationProvider).openMenu(context),
                )
              : null),
      actions: actions,
    );
  }
}
