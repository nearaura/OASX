import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';
import 'package:oasx/ui/common/navigator/tree_node.dart';
import 'package:oasx/ui/common/navigator/tree_view.dart';

@RoutePage()
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  static const path = 'menu';

  @override
  Widget build(BuildContext context, WidgetRef ref) => PrimaryMenu(
    selected: ref.watch(navigationProvider).active?.primaryMenuId,
    onSelect: (id) => replacePathWithPageTransition(
      context,
      context.router,
      'menu/${Uri.encodeComponent(id)}',
    ),
  );
}

@RoutePage()
class SubmenuPage extends ConsumerWidget {
  const SubmenuPage({super.key, @PathParam('section') required this.section});

  static const path = 'menu/:section';
  final String section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(primaryMenuProvider).any((item) => item.id == section)) {
      return const MenuPage();
    }
    return SecondaryMenu(
      primaryMenuId: section,
      onSelect: (path) => replacePathWithPageTransition(
        context,
        context.router,
        path.substring(1),
      ),
    );
  }
}

class PrimaryMenu extends ConsumerWidget {
  const PrimaryMenu({
    super.key,
    required this.selected,
    required this.onSelect,
    this.compact = false,
  });

  final String? selected;
  final ValueChanged<String> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(primaryMenuProvider);

    if (compact) {
      final destinations = items.where((item) => !item.pinned).toList();
      final selectedIndex = destinations.indexWhere(
        (item) => item.id == selected,
      );
      return NavigationRail(
        key: const ValueKey('primary-menu'),
        minWidth: 72,
        labelType: NavigationRailLabelType.all,
        useIndicator: true,
        backgroundColor: Colors.transparent,
        scrollable: true,
        trailingAtBottom: true,
        selectedIndex: selectedIndex < 0 ? null : selectedIndex,
        onDestinationSelected: (index) => onSelect(destinations[index].id),
        destinations: [
          for (final item in destinations)
            NavigationRailDestination(
              icon: Icon(item.icon),
              label: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        trailing: [
          for (final item in items)
            if (item.pinned)
              IconButton(
                tooltip: item.label,
                isSelected: item.id == selected,
                icon: Icon(item.icon),
                onPressed: () => onSelect(item.id),
              ),
        ].column(mainAxisSize: MainAxisSize.min).paddingOnly(bottom: 8),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    Widget tile(PrimaryMenuItem item) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      minLeadingWidth: 24,
      horizontalTitleGap: 8,
      leading: Icon(item.icon),
      title: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      selected: item.id == selected,
      selectedColor: scheme.primary,
      selectedTileColor: Colors.transparent,
      onTap: () => onSelect(item.id),
    );

    return Material(
      key: const ValueKey('primary-menu'),
      type: MaterialType.transparency,
      child: [
        ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final item in items)
              if (!item.pinned) tile(item),
          ],
        ).expandedFlex(),
        for (final item in items)
          if (item.pinned) tile(item),
      ].column(),
    );
  }
}

class SecondaryMenu extends ConsumerWidget {
  const SecondaryMenu({
    super.key,
    required this.primaryMenuId,
    required this.onSelect,
  });

  final String primaryMenuId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(secondaryMenuProvider(primaryMenuId));
    final active = ref.watch(navigationProvider).active;
    final selected = active?.primaryMenuId == primaryMenuId
        ? active?.secondaryMenuId
        : null;
    return KeyedSubtree(
      key: const ValueKey('secondary-menu'),
      child: TreeView(
        key: ValueKey(primaryMenuId),
        selectedId: selected,
        onTap: onSelect,
        nodes: [
          for (final branch in branches)
            if (branch.label.isEmpty)
              for (final item in branch.items)
                TreeNodeData(label: item.label, path: item.path, id: item.id)
            else
              TreeNodeData(
                label: branch.label,
                children: [
                  for (final item in branch.items)
                    TreeNodeData(
                      label: item.label,
                      path: item.path,
                      id: item.id,
                    ),
                ],
              ),
        ],
      ),
    );
  }
}
