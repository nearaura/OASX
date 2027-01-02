import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/menu_logo_button.dart';
import 'package:oasx/ui/skeleton/layout/glass_capsule.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/skeleton/layout/menu_columns.dart';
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
    final alignTopMenu = top && leading == null && content == null;
    // 首项内部水平内边距已占掉 topTabInset，补齐到 Logo 后 12dp。 见 docs/openspec/changes/animated-logo/specs/animated-logo/spec.md
    const logoTrailingGap = 12.0 - OasxGlassCapsule.topTabInset;
    const topLogoWidth =
        MenuLogoButton.leftInset + MenuLogoButton.imageSize + logoTrailingGap;
    final logoWidth = alignTopMenu
        ? topLogoWidth
        : top
        ? 48.0
        : MenuColumns.menuWidth;
    return AppTitleBar(
      transparent: transparent,
      toolbarHeight: toolbarHeight ?? kAppTitleBarDesktopHeight,
      titleSpacing: alignTopMenu ? 0 : titleSpacing ?? 2,
      leadingWidth: leading == null ? logoWidth : null,
      contentSpacing: alignTopMenu ? 0 : 8,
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
      leading: leading ?? _WideMenuToggle(width: logoWidth, centered: !top),
      showAppIcon: leading != null,
      content:
          content ??
          (top ? WideTopNavigation(flushLeading: alignTopMenu) : null),
      actions: actions,
    );
  }
}

class _WideMenuToggle extends ConsumerWidget {
  const _WideMenuToggle({required this.width, required this.centered});

  final double width;
  final bool centered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menusVisible = ref.watch(
      appBarStateProvider.select((state) => state.menusVisible),
    );
    return MenuLogoButton(
      key: const ValueKey('wide-menu-toggle'),
      menusVisible: menusVisible,
      width: width,
      centered: centered,
      onPressed: () => ref.read(wideScreenStateProvider.notifier).toggleMenus(),
    );
  }
}
