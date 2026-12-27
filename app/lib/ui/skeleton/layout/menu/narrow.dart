import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';

class NarrowMenu extends ConsumerWidget {
  const NarrowMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    return PrimaryMenu(
      selected: selected,
      onSelect: (id) {
        final target = 'menu/${Uri.encodeComponent(id)}';
        if (context.router.currentPath != '/$target') {
          replacePathWithPageTransition(context, context.router, target);
        }
      },
    );
  }
}
