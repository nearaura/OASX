import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/skeleton/layout/layout_shell_state_provider.dart';
import 'package:oasx/ui/skeleton/layout/submenu/medium_submenu.dart';
import 'package:oasx/ui/skeleton/layout/submenu/narrow_submenu.dart';
import 'package:oasx/ui/skeleton/layout/submenu/wide_submenu.dart';

// 二级菜单唯一入口：按当前窗口布局选择实现，平台差异由各实现读取平台状态处理。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SkeletonSubmenu extends ConsumerWidget {
  const SkeletonSubmenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(windowLayoutProvider);
    return switch (layout) {
      WindowLayout.wide => const WideSubmenu(),
      WindowLayout.medium => const MediumSubmenu(),
      WindowLayout.narrow => const NarrowSubmenu(),
    };
  }
}
