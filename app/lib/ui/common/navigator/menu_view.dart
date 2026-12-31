import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';

@RoutePage()
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  static const path = 'menu';

  @override
  Widget build(BuildContext context, WidgetRef ref) => Menu(
    selected: ref.watch(navigationProvider).active?.menuId,
    onSelect: (id) => ref
        .read(navigationProvider.notifier)
        .open(
          '/app/menu/${Uri.encodeComponent(id)}',
          change: PageChange.push,
          direction: PageTransitionDirection.up,
        ),
  );
}

class Menu extends ConsumerWidget {
  const Menu({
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
    final items = ref.watch(menuProvider);

    if (compact) {
      final destinations = items.where((item) => !item.pinned).toList();
      final pinned = items.where((item) => item.pinned).toList();
      final selectedIndex = destinations.indexWhere(
        (item) => item.id == selected,
      );
      final pinnedSelected = pinned.indexWhere((item) => item.id == selected);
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
        trailing: pinned.isEmpty
            ? const SizedBox.shrink()
            : [
                for (var index = 0; index < pinned.length; index++)
                  [
                        Icon(
                          pinned[index].icon,
                          color: index == pinnedSelected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pinned[index].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]
                      .column(mainAxisSize: MainAxisSize.min)
                      .gestureDetector(
                        key: ValueKey('primary-menu-${pinned[index].id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(pinned[index].id),
                      )
                      .padding(
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      ),
              ].column(mainAxisSize: MainAxisSize.min),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    Widget tile(MenuItem item) => ListTile(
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
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
    );
  }
}
