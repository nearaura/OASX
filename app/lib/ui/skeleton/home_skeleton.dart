import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/appearance_state.dart';
import '../overview/overview_page.dart';
import '../settings/appearance_page.dart';
import '../settings/connection_settings_page.dart';
import 'layout/layout.dart';

enum _Destination {
  overview('当前运行'),
  appearance('外观'),
  connection('连接');

  const _Destination(this.label);

  final String label;
}

enum _Section {
  overview('总览', Icons.dashboard_outlined, [_Destination.overview]),
  settings('设置', Icons.settings_outlined, [
    _Destination.appearance,
    _Destination.connection,
  ]);

  const _Section(this.label, this.icon, this.items);

  final String label;
  final IconData icon;
  final List<_Destination> items;
}

class HomeSkeleton extends ConsumerStatefulWidget {
  const HomeSkeleton({super.key, required this.onConfigure});

  final VoidCallback onConfigure;

  @override
  ConsumerState<HomeSkeleton> createState() => _HomeSkeletonState();
}

class _HomeSkeletonState extends ConsumerState<HomeSkeleton> {
  _Destination _active = _Destination.overview;
  _Section _browsing = _Section.overview;

  Widget _menu(VoidCallback? openSubmenu) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      key: const ValueKey('primary-menu'),
      padding: const EdgeInsets.all(8),
      children: [
        for (final section in _Section.values)
          ListTile(
            leading: constraints.maxWidth >= 120 ? Icon(section.icon) : null,
            title: Text(section.label),
            selected: openSubmenu == null
                ? section == _browsing
                : section.items.contains(_active),
            onTap: () {
              setState(() => _browsing = section);
              openSubmenu?.call();
            },
          ),
      ],
    ),
  );

  Widget _submenu(VoidCallback? afterSelect) => ListView(
    key: const ValueKey('secondary-menu'),
    padding: const EdgeInsets.all(8),
    children: [
      for (final item in _browsing.items)
        ListTile(
          title: Text(item.label),
          selected: item == _active,
          onTap: () {
            setState(() => _active = item);
            afterSelect?.call();
          },
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final showStatus = ref.watch(showStatusTagProvider);
    return HomeLayout(
      title: _active == _Destination.overview
          ? 'OASX · 总览'
          : 'OASX · ${_active.label}',
      submenuTitle: _browsing.label,
      menu: _menu,
      submenu: _submenu,
      mainArea: (layout) => IndexedStack(
        index: _active.index,
        sizing: StackFit.expand,
        children: [
          for (final destination in _Destination.values)
            switch (destination) {
              _Destination.overview => OverviewPage(
                narrow: layout == WindowLayout.narrow,
              ),
              _Destination.appearance => const AppearancePage(),
              _Destination.connection => ConnectionSettingsPage(
                onConfigure: widget.onConfigure,
              ),
            },
        ],
      ),
      status: showStatus
          ? const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Chip(label: Text('演示数据')),
            )
          : null,
    );
  }
}
