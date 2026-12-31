import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    return SubMenu(
      menuId: groupId,
      onLeafTap: (path) =>
          ref.read(shellNavigationProvider).open(context, path),
    );
  }
}
