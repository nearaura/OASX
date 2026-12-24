import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';

import 'package:oasx/state/instance_state.dart';

typedef PrimaryMenuItem = ({
  String id,
  String label,
  IconData icon,
  bool pinned,
});
typedef SecondaryMenuItem = ({String id, String label, String path});
typedef MenuBranch = ({String label, List<SecondaryMenuItem> items});

final primaryMenuProvider = Provider<List<PrimaryMenuItem>>((ref) {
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

final secondaryMenuProvider = Provider.autoDispose
    .family<List<MenuBranch>, String>((ref, primaryMenuId) {
      ref.watch(l10nRevisionProvider);
      switch (primaryMenuId) {
        case 'home':
          return [
            (
              label: '',
              items: [
                (id: 'home', label: 'menuHome'.tr(), path: '/homeview'),
                (
                  id: 'updater',
                  label: 'menuOasUpdate'.tr(),
                  path: '/updaterview',
                ),
                (id: 'tools', label: 'menuTools'.tr(), path: '/toolview'),
                (
                  id: 'notification_test',
                  label: 'menuNotificationTest'.tr(),
                  path: '/notificationtestview',
                ),
                (
                  id: 'notifications',
                  label: 'menuNotifications'.tr(),
                  path: '/notificationsview',
                ),
              ],
            ),
            (
              label: 'menuComponents'.tr(),
              items: [
                (
                  id: 'component_gallery_basics',
                  label: 'menuComponentBasics'.tr(),
                  path: '/componentbasicsview',
                ),
                (
                  id: 'component_gallery_rows',
                  label: 'menuComponentRows'.tr(),
                  path: '/componentrowsview',
                ),
                (
                  id: 'component_gallery_feedback',
                  label: 'menuComponentFeedback'.tr(),
                  path: '/componentfeedbackview',
                ),
                (
                  id: 'component_gallery_layout',
                  label: 'menuComponentLayout'.tr(),
                  path: '/componentlayoutview',
                ),
                (
                  id: 'component_gallery_motion',
                  label: 'menuComponentMotion'.tr(),
                  path: '/componentmotionview',
                ),
                (
                  id: 'component_gallery_risk',
                  label: 'menuComponentRisk'.tr(),
                  path: '/componentriskview',
                ),
              ],
            ),
          ];
        case 'settings':
          return [
            (
              label: '',
              items: [
                (
                  id: 'general',
                  label: 'menuSettingsGeneral'.tr(),
                  path: '/settingsview',
                ),
                (
                  id: 'appearance',
                  label: 'menuSettingsAppearance'.tr(),
                  path: '/settings/appearanceview',
                ),
                (
                  id: 'connection',
                  label: 'menuSettingsConnection'.tr(),
                  path: '/settings/connectionview',
                ),
                (
                  id: 'about',
                  label: 'menuSettingsAbout'.tr(),
                  path: '/settings/aboutview',
                ),
              ],
            ),
          ];
      }
      final tasks = instanceTasks[primaryMenuId];
      if (tasks == null) return const [];
      final base = '/instances/${Uri.encodeComponent(primaryMenuId)}';
      return [
        (
          label: '',
          items: [
            (
              id: 'overview',
              label: 'menuOverview'.tr(),
              path: '$base/overview',
            ),
          ],
        ),
        (
          label: 'menuTasks'.tr(),
          items: [
            for (final task in tasks.entries)
              (
                id: task.key,
                label: task.value,
                path: '$base/argsview/${Uri.encodeComponent(task.key)}',
              ),
          ],
        ),
      ];
    });

int? primaryMenuIndexOf(List<PrimaryMenuItem> items, String? id) {
  final index = items.indexWhere((item) => item.id == id);
  return index < 0 ? null : index;
}

int? secondaryMenuIndexOf(List<MenuBranch> branches, String? id) {
  var offset = 0;
  for (final branch in branches) {
    final index = branch.items.indexWhere((item) => item.id == id);
    if (index >= 0) return offset + index;
    offset += branch.items.length;
  }
  return null;
}

String? secondaryMenuIdForPath(List<MenuBranch> branches, String path) {
  final target = path.startsWith('/') ? path : '/$path';
  for (final branch in branches) {
    for (final item in branch.items) {
      if (item.path == target) return item.id;
    }
  }
  return null;
}
