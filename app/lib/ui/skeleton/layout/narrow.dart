import 'package:flutter/material.dart';

import 'menu_columns.dart';

enum NarrowPage { main, menu, submenu }

class NarrowLayout extends StatelessWidget {
  const NarrowLayout({
    super.key,
    required this.title,
    required this.submenuTitle,
    required this.status,
    required this.menu,
    required this.submenu,
    required this.mainArea,
    required this.page,
    required this.onPageChanged,
  });

  final String title;
  final String submenuTitle;
  final Widget? status;
  final MenuBuilder menu;
  final MenuBuilder submenu;
  final Widget mainArea;
  final NarrowPage page;
  final ValueChanged<NarrowPage> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final showMain = page == NarrowPage.main;
    final pageTitle = switch (page) {
      NarrowPage.main => title,
      NarrowPage.menu => '菜单',
      NarrowPage.submenu => submenuTitle,
    };
    return PopScope<Object?>(
      canPop: showMain,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || showMain) return;
        onPageChanged(
          page == NarrowPage.submenu ? NarrowPage.menu : NarrowPage.main,
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(pageTitle),
          automaticallyImplyLeading: false,
          leading: page == NarrowPage.submenu
              ? BackButton(onPressed: () => onPageChanged(NarrowPage.menu))
              : null,
          actions: showMain && status != null ? [status!] : null,
        ),
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Visibility(
                visible: showMain,
                maintainState: true,
                child: mainArea,
              ),
              if (page == NarrowPage.menu)
                menu(() => onPageChanged(NarrowPage.submenu)),
              if (page == NarrowPage.submenu)
                submenu(() => onPageChanged(NarrowPage.main)),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: showMain ? 0 : 1,
          onDestinationSelected: (index) =>
              onPageChanged(index == 0 ? NarrowPage.main : NarrowPage.menu),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              label: '主视图',
            ),
            NavigationDestination(icon: Icon(Icons.menu), label: '菜单'),
          ],
        ),
      ),
    );
  }
}
