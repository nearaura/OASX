import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/skeleton/layout/layout_shell_state_provider.dart';
import 'package:oasx/ui/skeleton/layout/menu/medium_menu.dart';
import 'package:oasx/ui/skeleton/layout/menu/narrow.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_menu.dart';

// 一级菜单唯一入口：按当前窗口布局选择实现，平台差异由各实现读取平台状态处理。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SkeletonMenu extends ConsumerWidget {
  const SkeletonMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(windowLayoutProvider);
    return switch (layout) {
      WindowLayout.wide => const WideMenu(),
      WindowLayout.medium => const MediumMenu(),
      WindowLayout.narrow => const NarrowMenu(),
    };
  }
}
