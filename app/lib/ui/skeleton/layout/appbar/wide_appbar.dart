import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/ui_state/skeleton/appbar_state.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

class WideAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const WideAppBar({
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
      AppTitleBar.sizeFor(toolbarHeight ?? kAppTitleBarDesktopHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(
      appBarStateProvider.select((state) => state.showTopMenu),
    );
    return AppTitleBar(
      transparent: transparent,
      toolbarHeight: toolbarHeight ?? kAppTitleBarDesktopHeight,
      titleSpacing: titleSpacing ?? 2,
      title: '',
      titleWidget: top || content != null
          ? null
          : SkeletonPageTitle(
              format: (state) {
                final instanceId = state.instanceId;
                final rawTitle = title ?? state.title;
                return instanceId == null
                    ? 'OASX · $rawTitle'
                    : 'OASX / ${instanceId.toUpperCase()} / $rawTitle';
              },
            ),
      leading: leading ?? const _WideMenuToggle(),
      content: content ?? (top ? const WideTopNavigation() : null),
      actions: actions,
    );
  }
}

class _WideMenuToggle extends ConsumerWidget {
  const _WideMenuToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menusVisible = ref.watch(
      appBarStateProvider.select((state) => state.menusVisible),
    );
    return IconButton(
      tooltip: menusVisible ? 'menuCollapse'.tr() : 'menuExpand'.tr(),
      icon: const Icon(Icons.menu),
      onPressed: () => ref.read(wideScreenStateProvider.notifier).toggleMenus(),
    );
  }
}
