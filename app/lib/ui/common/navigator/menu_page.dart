import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'menu_destination.dart';

@RoutePage()
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  static const path = 'menu';

  @override
  Widget build(BuildContext context) => const AutoRouter();
}

@RoutePage()
class MenuIndexPage extends StatelessWidget {
  const MenuIndexPage({super.key});

  static const path = '';

  @override
  Widget build(BuildContext context) {
    final tabs = AutoTabsRouter.of(context);
    return PrimaryMenu(
      selected: MainDestination.fromTabs(tabs).section,
      onSelect: (section) => context.router.pushPath(section.segment),
    );
  }
}

@RoutePage()
class SubmenuPage extends StatelessWidget {
  const SubmenuPage({super.key, @PathParam('section') required this.section});

  static const path = ':section';
  final String section;

  @override
  Widget build(BuildContext context) {
    final group = MenuSection.forSegment(section);
    if (group == null) return const MenuIndexPage();
    final tabs = AutoTabsRouter.of(context);
    return SecondaryMenu(
      section: group,
      destination: MainDestination.fromTabs(tabs),
      onSelect: (item) => item.open(tabs),
    );
  }
}

class PrimaryMenu extends StatelessWidget {
  const PrimaryMenu({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final MenuSection selected;
  final ValueChanged<MenuSection> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        key: const ValueKey('primary-menu'),
        padding: const EdgeInsets.all(8),
        children: [
          for (final section in MenuSection.values)
            ListTile(
              leading: constraints.maxWidth < 120
                  ? null
                  : Icon(switch (section) {
                      MenuSection.overview => Icons.dashboard_outlined,
                      MenuSection.home => Icons.home_outlined,
                      MenuSection.settings => Icons.settings_outlined,
                    }),
              title: Text(section.label),
              selected: section == selected,
              onTap: () => onSelect(section),
            ),
        ],
      ),
    );
  }
}

class SecondaryMenu extends StatelessWidget {
  const SecondaryMenu({
    super.key,
    required this.section,
    required this.destination,
    required this.onSelect,
  });

  final MenuSection section;
  final MainDestination destination;
  final ValueChanged<MainDestination> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('secondary-menu'),
      padding: const EdgeInsets.all(8),
      children: [
        for (final item in section.destinations(AutoTabsRouter.of(context)))
          ListTile(
            title: Text(item.label),
            selected: item == destination,
            onTap: () => onSelect(item),
          ),
      ],
    );
  }
}
