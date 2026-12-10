import 'package:flutter/material.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';

enum NarrowPage { main, menu, submenu }

class NarrowLayout extends StatelessWidget {
  const NarrowLayout({
    super.key,
    required this.title,
    required this.submenuTitle,
    required this.status,
    required this.mainArea,
    required this.page,
    required this.openMenu,
    required this.returnToMain,
  });

  final String title;
  final String submenuTitle;
  final Widget? status;
  final Widget mainArea;
  final NarrowPage page;
  final VoidCallback openMenu;
  final VoidCallback returnToMain;

  @override
  Widget build(BuildContext context) {
    final showMain = page == NarrowPage.main;
    final pageTitle = switch (page) {
      NarrowPage.main => title,
      NarrowPage.menu => '菜单',
      NarrowPage.submenu => submenuTitle,
    };
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(pageTitle),
        automaticallyImplyLeading: false,
        leading: page == NarrowPage.submenu
            ? BackButton(onPressed: openMenu)
            : null,
        actions: showMain && status != null ? [status!] : null,
      ),
      body: ThemeBody(child: SafeArea(child: mainArea)),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: LiquidSurface.bottomBar(
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: showMain ? 0 : 1,
            onDestinationSelected: (index) =>
                index == 0 ? returnToMain() : openMenu(),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                label: '主视图',
              ),
              NavigationDestination(icon: Icon(Icons.menu), label: '菜单'),
            ],
          ),
        ),
      ),
    );
  }
}
