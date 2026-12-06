import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/appearance_state.dart';

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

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
