import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';
import 'package:oasx/ui/submenu/menu_view.dart';

class WideSubmenu extends ConsumerWidget {
  const WideSubmenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    return SecondaryMenu(
      primaryMenuId: groupId,
      onLeafTap: (path) {
        if (context.router.currentPath == path) {
          ref.read(navigationProvider.notifier).browse(null);
          return;
        }
        ref.read(shellNavigationProvider).open(context, path);
      },
    );
  }
}
