import 'package:flutter/material.dart';

import '../layout/window_layout.dart';
import '../overview/overview_page.dart';

enum _Section {
  overview('总览', Icons.dashboard_outlined, ['当前运行']),
  settings('设置', Icons.settings_outlined, ['外观', '连接']);

  const _Section(this.label, this.icon, this.items);

  final String label;
  final IconData icon;
  final List<String> items;
}

enum _NarrowView { main, menu, submenu }

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.onConfigure});

  final VoidCallback onConfigure;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  _Section _active = _Section.overview;
  _Section _browsing = _Section.overview;
  int _item = 0;
  int _panel = 0;
  bool _menusVisible = true;
  bool _running = true;
  bool _showStatus = true;
  _NarrowView _view = _NarrowView.main;

  void _select(int item) => setState(() {
        _active = _browsing;
        _item = item;
        _view = _NarrowView.main;
      });

  void _openMenu() => setState(() => _view = _NarrowView.menu);

  void _openMain() => setState(() => _view = _NarrowView.main);

  void _browse(_Section section, {required bool narrow}) => setState(() {
        _browsing = section;
        if (narrow) _view = _NarrowView.submenu;
      });

  Widget _menu({required bool narrow}) => ListView(
        key: const ValueKey('primary-menu'),
        padding: const EdgeInsets.all(8),
        children: [
          for (final section in _Section.values)
            ListTile(
              leading: Icon(section.icon),
              title: Text(section.label),
              selected: section == (narrow ? _active : _browsing),
              onTap: () => _browse(section, narrow: narrow),
            ),
        ],
      );

  Widget _submenu({VoidCallback? afterSelect}) => ListView(
        key: const ValueKey('secondary-menu'),
        padding: const EdgeInsets.all(8),
        children: [
          for (var i = 0; i < _browsing.items.length; i++)
            ListTile(
              title: Text(_browsing.items[i]),
              selected: _active == _browsing && _item == i,
              onTap: () {
                _select(i);
                afterSelect?.call();
              },
            ),
        ],
      );

  Widget _menuColumns(BuildContext context, {VoidCallback? afterSelect}) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Row(
        children: [
          SizedBox(width: 128, child: _menu(narrow: false)),
          const VerticalDivider(width: 1),
          Expanded(child: _submenu(afterSelect: afterSelect)),
          const VerticalDivider(width: 1),
        ],
      ),
    );
  }

  Widget _mainArea(bool narrow) {
    if (_active == _Section.overview) {
      return OverviewPage(
        narrow: narrow,
        panel: _panel,
        onPanelChanged: (value) => setState(() => _panel = value),
        running: _running,
        onToggle: () => setState(() => _running = !_running),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_item == 0)
          SwitchListTile(
            title: const Text('显示状态标签'),
            value: _showStatus,
            onChanged: (value) => setState(() => _showStatus = value),
          )
        else
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('设置 OAS 地址'),
            onTap: widget.onConfigure,
            trailing: const Icon(Icons.chevron_right),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    final narrow = layout == WindowLayout.narrow;
    final medium = layout == WindowLayout.medium;
    final view = narrow ? _view : _NarrowView.main;
    final title = switch (view) {
      _NarrowView.main => _active == _Section.overview
          ? 'OASX · 总览'
          : 'OASX · ${_active.items[_item]}',
      _NarrowView.menu => '菜单',
      _NarrowView.submenu => _browsing.label,
    };
    return PopScope<Object?>(
      canPop: view == _NarrowView.main,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (view == _NarrowView.submenu) _openMenu();
        if (view == _NarrowView.menu) _openMain();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          automaticallyImplyLeading: false,
          leading: switch (layout) {
            WindowLayout.wide => IconButton(
                tooltip: _menusVisible ? '收起菜单' : '展开菜单',
                icon: const Icon(Icons.menu),
                onPressed: () => setState(() => _menusVisible = !_menusVisible),
              ),
            WindowLayout.medium => Builder(
                builder: (context) => IconButton(
                  tooltip: '打开菜单抽屉',
                  icon: const Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            WindowLayout.narrow => view == _NarrowView.submenu
                ? BackButton(onPressed: _openMenu)
                : null,
          },
          actions: [
            if (view == _NarrowView.main && _showStatus)
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Chip(label: Text('演示数据')),
              ),
          ],
        ),
        drawer: medium
            ? Drawer(
                width: 320,
                child: SafeArea(
                  child: Builder(
                    builder: (context) => _menuColumns(
                      context,
                      afterSelect: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          child: switch (view) {
            _NarrowView.menu => _menu(narrow: true),
            _NarrowView.submenu => _submenu(),
            _NarrowView.main => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (layout == WindowLayout.wide && _menusVisible)
                    SizedBox(width: 320, child: _menuColumns(context)),
                  Expanded(child: _mainArea(narrow)),
                ],
              ),
          },
        ),
        bottomNavigationBar: narrow
            ? NavigationBar(
                selectedIndex: view == _NarrowView.main ? 0 : 1,
                onDestinationSelected: (index) {
                  if (index == 0) {
                    _openMain();
                  } else {
                    _openMenu();
                  }
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    label: '主视图',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu),
                    label: '菜单',
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
