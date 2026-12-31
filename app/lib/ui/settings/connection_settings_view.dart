import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_icons.dart';

@RoutePage(name: 'ConnectionSettingsRoute')
class ConnectionSettingsView extends ConsumerWidget {
  const ConnectionSettingsView({super.key});

  static const path = 'settings/connectionview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'settings',
      id: 'connection',
      label: 'menuSettingsConnection',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: 'menuSettingsConnection'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.remoteHosts,
              title: 'connectionSetAddress'.tr(),
              onTap: () => ref
                  .read(navigationProvider.notifier)
                  .open('/onboarding', rememberReturn: true),
            ),
          ],
        ),
      ],
    );
  }
}
