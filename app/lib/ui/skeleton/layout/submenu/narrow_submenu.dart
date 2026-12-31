import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';
import 'package:oasx/ui/submenu/menu_view.dart';

class NarrowSubmenu extends ConsumerWidget {
  const NarrowSubmenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(
      shareStateProvider.select(
        (state) => state.menuSection ?? state.selectedGroupId,
      ),
    );
    return SubMenu(
      menuId: groupId,
      showLeafDisclosure: true,
      onLeafTap: (path) =>
          ref.read(shellNavigationProvider).open(context, path),
    );
  }
}
