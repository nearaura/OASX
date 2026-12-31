import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/skeleton/screen/wide_screen_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar_state.dart';
import 'package:oasx/ui/skeleton/layout/menu/menu.dart';

class WideAppBar extends ConsumerWidget {
  const WideAppBar({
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
    final placement = ref.watch(
      settingsProvider.select((settings) => settings.wideMenuPlacement),
    );
    final menusVisible = ref.watch(
      wideScreenStateProvider.select((state) => state.menusVisible),
    );
    final top = placement == WideMenuPlacement.top;
    final instanceId = top
        ? null
        : ref.watch(shareStateProvider.select((state) => state.instanceId));
    final rawTitle = top ? '' : title ?? ref.watch(appBarStateProvider).title;
    final displayTitle = top
        ? ''
        : instanceId != null
        ? 'OASX / ${instanceId.toUpperCase()} / $rawTitle'
        : 'OASX · $rawTitle';
    return AppTitleBar(
      transparent: transparent,
      customWindowChrome: customWindowChrome,
      toolbarHeight: toolbarHeight ?? kAppTitleBarDesktopHeight,
      titleSpacing: titleSpacing ?? 2,
      title: displayTitle,
      leading:
          leading ??
          IconButton(
            tooltip: menusVisible ? 'menuCollapse'.tr() : 'menuExpand'.tr(),
            icon: const Icon(Icons.menu),
            onPressed: () =>
                ref.read(wideScreenStateProvider.notifier).toggleMenus(),
          ),
      content: content ?? (top ? const SkeletonMenu() : null),
      actions: actions,
    );
  }
}
