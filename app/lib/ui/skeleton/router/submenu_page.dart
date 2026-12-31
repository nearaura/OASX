import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart' show menuProvider;
import 'package:oasx/ui/skeleton/layout/menu/menu_page.dart';
import 'package:oasx/ui/submenu/menu_view.dart';

@RoutePage()
class SubmenuPage extends ConsumerWidget {
  const SubmenuPage({super.key, @PathParam('section') required this.section});

  static const path = 'menu/:section';
  final String section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(menuProvider).any((item) => item.id == section)) {
      return const MenuPage();
    }

    void open(String path) => ref.read(navigationProvider.notifier).open(path);

    return SubMenu(menuId: section, showLeafDisclosure: true, onLeafTap: open);
  }
}
