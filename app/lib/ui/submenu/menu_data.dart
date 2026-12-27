import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/themes/app_icons.dart';

class SecondaryMenuItem {
  const SecondaryMenuItem({
    required this.id,
    required this.label,
    required this.path,
    required this.icon,
    this.tail,
  });

  final String id;
  final String label;
  final String path;
  final IconData icon;
  final String? tail;
}

class SubmenuBranch {
  const SubmenuBranch({
    required this.id,
    required this.label,
    required this.icon,
    this.tail,
    required this.items,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? tail;
  final List<SecondaryMenuItem> items;
}

final secondaryMenuProvider = Provider.autoDispose
    .family<List<SubmenuBranch>, String>((ref, primaryMenuId) {
      ref.watch(l10nRevisionProvider);
      switch (primaryMenuId) {
        case 'home':
          return [
            SubmenuBranch(
              id: 'home_shortcuts',
              label: '',
              icon: AppIcons.home,
              items: [
                SecondaryMenuItem(
                  id: 'home',
                  label: 'menuHome'.tr(),
                  path: '/homeview',
                  icon: AppIcons.home,
                ),
                SecondaryMenuItem(
                  id: 'updater',
                  label: 'menuOasUpdate'.tr(),
                  path: '/updaterview',
                  icon: AppIcons.refresh,
                ),
                SecondaryMenuItem(
                  id: 'tools',
                  label: 'menuTools'.tr(),
                  path: '/toolview',
                  icon: AppIcons.tool,
                ),
                SecondaryMenuItem(
                  id: 'notification_test',
                  label: 'menuNotificationTest'.tr(),
                  path: '/notificationtestview',
                  icon: AppIcons.notificationsOn,
                ),
                SecondaryMenuItem(
                  id: 'notifications',
                  label: 'menuNotifications'.tr(),
                  path: '/notificationsview',
                  icon: AppIcons.notifications,
                ),
              ],
            ),
            SubmenuBranch(
              id: 'components',
              label: 'menuComponents'.tr(),
              icon: AppIcons.panel,
              items: [
                SecondaryMenuItem(
                  id: 'component_gallery_basics',
                  label: 'menuComponentBasics'.tr(),
                  path: '/componentbasicsview',
                  icon: AppIcons.plugin,
                ),
                SecondaryMenuItem(
                  id: 'component_gallery_rows',
                  label: 'menuComponentRows'.tr(),
                  path: '/componentrowsview',
                  icon: AppIcons.pluginInventory,
                ),
                SecondaryMenuItem(
                  id: 'component_gallery_feedback',
                  label: 'menuComponentFeedback'.tr(),
                  path: '/componentfeedbackview',
                  icon: AppIcons.feedback,
                ),
                SecondaryMenuItem(
                  id: 'component_gallery_layout',
                  label: 'menuComponentLayout'.tr(),
                  path: '/componentlayoutview',
                  icon: AppIcons.sidebar,
                ),
                SecondaryMenuItem(
                  id: 'component_gallery_motion',
                  label: 'menuComponentMotion'.tr(),
                  path: '/componentmotionview',
                  icon: AppIcons.replay,
                ),
                SecondaryMenuItem(
                  id: 'component_gallery_risk',
                  label: 'menuComponentRisk'.tr(),
                  path: '/componentriskview',
                  icon: AppIcons.riskWarning,
                ),
                SecondaryMenuItem(
                  id: 'component_submenu',
                  label: 'menuComponentSubmenu'.tr(),
                  path: '/componentsubmenuview',
                  icon: AppIcons.menu,
                ),
              ],
            ),
          ];
        case 'settings':
          return [
            SubmenuBranch(
              id: 'settings_shortcuts',
              label: '',
              icon: AppIcons.configure,
              items: [
                SecondaryMenuItem(
                  id: 'general',
                  label: 'menuSettingsGeneral'.tr(),
                  path: '/settings/generalview',
                  icon: AppIcons.configure,
                ),
                SecondaryMenuItem(
                  id: 'appearance',
                  label: 'menuSettingsAppearance'.tr(),
                  path: '/settings/appearanceview',
                  icon: AppIcons.theme,
                ),
                SecondaryMenuItem(
                  id: 'connection',
                  label: 'menuSettingsConnection'.tr(),
                  path: '/settings/connectionview',
                  icon: AppIcons.link,
                ),
                SecondaryMenuItem(
                  id: 'about',
                  label: 'menuSettingsAbout'.tr(),
                  path: '/settings/aboutview',
                  icon: AppIcons.info,
                ),
              ],
            ),
          ];
      }
      return const [];
    });

int? secondaryMenuIndexOf(List<SubmenuBranch> branches, String? id) {
  var offset = 0;
  for (final branch in branches) {
    final index = branch.items.indexWhere((item) => item.id == id);
    if (index >= 0) return offset + index;
    offset += branch.items.length;
  }
  return null;
}

String? secondaryMenuIdForPath(List<SubmenuBranch> branches, String path) {
  final target = path.startsWith('/') ? path : '/$path';
  for (final branch in branches) {
    for (final item in branch.items) {
      if (item.path == target) return item.id;
    }
  }
  return null;
}
