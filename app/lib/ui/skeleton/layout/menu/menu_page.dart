import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';

@RoutePage()
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  static const path = 'menu';

  @override
  Widget build(BuildContext context, WidgetRef ref) => Menu(
    selected: ref.watch(
      navigationProvider.select((state) => state.active?.menuId),
    ),
    onSelect: (id) => ref
        .read(navigationProvider.notifier)
        .open(
          '/app/menu/${Uri.encodeComponent(id)}',
          change: PageChange.push,
          direction: PageTransitionDirection.up,
        ),
  );
}
