import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/submenu/submenu_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart' show menuProvider;
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/common/task_icons.dart';
import 'package:oasx/ui/submenu/menu_data.dart';
import 'package:oasx/ui/submenu/task_definition_menu.dart';
import 'package:oasx/ui/submenu/tree_node.dart';
import 'package:oasx/ui/submenu/tree_view.dart';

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

class SubMenu extends ConsumerWidget {
  const SubMenu({
    super.key,
    required this.menuId,
    required this.onLeafTap,
    this.showLeafDisclosure = false,
  });

  final String menuId;
  final ValueChanged<String> onLeafTap;
  final bool showLeafDisclosure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(navigationProvider).active;
    final selected = active?.menuId == menuId ? active?.subMenuId : null;
    if (instanceTasks.containsKey(menuId)) {
      return KeyedSubtree(
        key: const ValueKey('secondary-menu'),
        child: TaskDefinitionMenu(
          key: ValueKey(menuId),
          menuId: menuId,
          selectedId: selected,
          showLeafDisclosure: showLeafDisclosure,
          onLeafTap: onLeafTap,
        ),
      );
    }
    final branches = ref.watch(subMenuProvider(menuId));
    final expanded = ref.watch(subMenuExpansionProvider(menuId));
    final iconStyle = ref.watch(
      appearanceProvider.select((settings) => settings.submenuIconStyle),
    );
    return KeyedSubtree(
      key: const ValueKey('secondary-menu'),
      child: TreeView(
        key: ValueKey(menuId),
        selectedId: selected,
        expandedIds: expanded,
        iconStyle: iconStyle,
        showLeafDisclosure: showLeafDisclosure,
        onLeafTap: (node) {
          final path = node.path;
          if (path != null) onLeafTap(path);
        },
        onBranchTap: (node) {
          final id = node.id;
          if (id != null) {
            ref.read(subMenuExpansionProvider(menuId).notifier).toggle(id);
          }
        },
        nodes: [
          for (final branch in branches)
            if (branch.label.isEmpty)
              for (final item in branch.items)
                TreeNodeData(
                  id: item.id,
                  label: item.label,
                  path: item.path,
                  icon: item.icon,
                  tail: item.tail,
                )
            else
              TreeNodeData(
                id: branch.id,
                label: branch.label,
                icon: branch.icon,
                assetPath: taskGroupNativeAsset(),
                tail: branch.tail,
                children: [
                  for (final item in branch.items)
                    TreeNodeData(
                      id: item.id,
                      label: item.label,
                      path: item.path,
                      icon: item.icon,
                      tail: item.tail,
                    ),
                ],
              ),
        ],
      ),
    );
  }
}
