import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

enum NarrowPage { main, menu, submenu }

class NarrowLayout extends StatelessWidget {
  const NarrowLayout({
    super.key,
    required this.title,
    required this.submenuTitle,
    required this.mainArea,
    required this.page,
    required this.openMenu,
    required this.returnToMain,
  });

  final String title;
  final String submenuTitle;
  final Widget mainArea;
  final NarrowPage page;
  final VoidCallback openMenu;
  final VoidCallback returnToMain;

  @override
  Widget build(BuildContext context) {
    final showMain = page == NarrowPage.main;
    final pageTitle = switch (page) {
      NarrowPage.main => title,
      NarrowPage.menu => 'menuLabel'.tr(),
      NarrowPage.submenu => submenuTitle,
    };
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      appBar: AppTitleBar(
        transparent: true,
        title: pageTitle,
        leading: page == NarrowPage.submenu
            ? BackButton(onPressed: openMenu)
            : null,
      ),
      body: mainArea.safeArea(),
      bottomNavigationBar: LiquidSurface.bottomBar(
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedIndex: showMain ? 0 : 1,
          onDestinationSelected: (index) =>
              index == 0 ? returnToMain() : openMenu(),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              label: 'navMainView'.tr(),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu),
              label: 'menuLabel'.tr(),
            ),
          ],
        ),
      ).padding(const EdgeInsets.fromLTRB(8, 0, 8, 8)),
    );
  }
}
