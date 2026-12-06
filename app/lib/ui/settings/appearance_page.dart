import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/navigator/menu_destination.dart';
import '../../state/appearance_state.dart';

@RoutePage(name: 'AppearanceRoute')
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  static const path = 'settings/appearanceview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'appearance',
      label: '外观',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text('显示状态标签'),
          value: ref.watch(showStatusTagProvider),
          onChanged: ref.read(showStatusTagProvider.notifier).setVisible,
        ),
      ],
    );
  }
}
