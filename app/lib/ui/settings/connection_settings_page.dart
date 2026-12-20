import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';

@RoutePage(name: 'ConnectionSettingsRoute')
class ConnectionSettingsPage extends StatelessWidget {
  const ConnectionSettingsPage({super.key});

  static const path = 'settings/connectionview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'connection',
      label: '连接',
    ),
  };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: '连接',
          children: [
            SettingsTile(
              icon: Icons.dns_outlined,
              title: '设置 OAS 地址',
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
