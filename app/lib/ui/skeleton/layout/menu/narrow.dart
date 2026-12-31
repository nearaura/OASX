import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';

class NarrowMenu extends ConsumerWidget {
  const NarrowMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    return Menu(
      selected: selected,
      onSelect: (id) => ref
          .read(navigationProvider.notifier)
          .open(
            '/app/menu/${Uri.encodeComponent(id)}',
            change: PageChange.push,
            direction: PageTransitionDirection.up,
          ),
    );
  }
}
