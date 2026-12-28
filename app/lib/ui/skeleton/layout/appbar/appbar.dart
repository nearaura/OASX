import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/platform/platform_state_provider.dart';
import 'package:oasx/state/skeleton/platform/platform_state_resolver.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar_state.dart';
import 'package:oasx/ui/skeleton/layout/appbar/medium_appbar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/narrow_appbar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/wide_appbar.dart';
import 'package:oasx/ui/skeleton/layout/layout_shell_state_provider.dart';

// AppBar 唯一入口：按当前窗口布局选择实现；保留 title/leading/actions/content 等定制接口。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SkeletonAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const SkeletonAppBar({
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
  Size get preferredSize => Size.fromHeight(
    resolvePlatformState().usesCustomWindowChrome
        ? kAppTitleBarDesktopHeight
        : (toolbarHeight ?? kToolbarHeight),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(windowLayoutProvider);
    final customChrome = ref.watch(
      platformShellStateProvider.select(
        (state) => state.usesCustomWindowChrome,
      ),
    );
    final title = this.title ?? ref.watch(appBarStateProvider).title;
    return switch (layout) {
      WindowLayout.wide => WideAppBar(
        title: title,
        leading: leading,
        actions: actions,
        content: content,
        toolbarHeight: toolbarHeight,
        titleSpacing: titleSpacing,
        transparent: transparent,
        customWindowChrome: customChrome,
      ),
      WindowLayout.medium => MediumAppBar(
        title: title,
        leading: leading,
        actions: actions,
        content: content,
        toolbarHeight: toolbarHeight,
        titleSpacing: titleSpacing,
        transparent: transparent,
        customWindowChrome: customChrome,
      ),
      WindowLayout.narrow => NarrowAppBar(
        title: title,
        leading: leading,
        actions: actions,
        content: content,
        toolbarHeight: toolbarHeight,
        titleSpacing: titleSpacing,
        transparent: transparent,
        customWindowChrome: customChrome,
      ),
    };
  }
}
