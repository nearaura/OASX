import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

import 'package:oasx/ui/common/navigator/menu_destination.dart';

@RoutePage(name: 'SettingsRoute')
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  static const path = 'settingsview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'general',
      label: '常规',
      title: '设置',
    ),
  };

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
