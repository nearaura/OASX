import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/themes/app_icons.dart';

@RoutePage(name: 'ConnectionSettingsRoute')
class ConnectionSettingsPage extends StatelessWidget {
  const ConnectionSettingsPage({super.key});

  static const path = 'settings/connectionview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'connection',
      label: 'menuSettingsConnection'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: 'menuSettingsConnection'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.remoteHosts,
              title: 'connectionSetAddress'.tr(),
              onTap: () => context.router.root.push(
                OnboardingRoute(fromConnection: true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
