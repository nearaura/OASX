import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/ui_state/common/menu_groups.dart';

typedef MenuItem = ({String id, String label, IconData icon, bool pinned});

final menuProvider = Provider<List<MenuItem>>((ref) {
  ref.watch(l10nRevisionProvider);
  return [
    for (final entry in menuGroupLabels().entries)
      (
        id: entry.key,
        label: entry.value,
        icon: switch (entry.key) {
          'home' => Icons.home_rounded,
          'settings' => Icons.settings,
          _ => Icons.play_circle,
        },
        pinned: entry.key == 'settings',
      ),
  ];
});

int? menuIndexOf(List<MenuItem> items, String? id) {
  final index = items.indexWhere((item) => item.id == id);
  return index < 0 ? null : index;
}
