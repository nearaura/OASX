import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/instance_state.dart';

typedef MenuItem = ({String id, String label, IconData icon, bool pinned});

final menuProvider = Provider<List<MenuItem>>((ref) {
  ref.watch(l10nRevisionProvider);
  return [
    (
      id: 'home',
      label: 'menuHome'.tr(),
      icon: Icons.home_rounded,
      pinned: false,
    ),
    for (final id in instanceTasks.keys)
      (id: id, label: id, icon: Icons.play_circle, pinned: false),
    (
      id: 'settings',
      label: 'menuSettings'.tr(),
      icon: Icons.settings,
      pinned: true,
    ),
  ];
});

int? menuIndexOf(List<MenuItem> items, String? id) {
  final index = items.indexWhere((item) => item.id == id);
  return index < 0 ? null : index;
}
