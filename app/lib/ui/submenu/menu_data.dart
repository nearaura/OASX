import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/themes/app_icons.dart';

class SubMenuItem {
  const SubMenuItem({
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

class SubMenuBranch {
  const SubMenuBranch({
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
  final List<SubMenuItem> items;
}

final subMenuProvider = Provider.autoDispose
    .family<List<SubMenuBranch>, String>((ref, menuId) {
      ref.watch(l10nRevisionProvider);
      switch (menuId) {
        case 'home':
          return [
            SubMenuBranch(
              id: 'home_shortcuts',
              label: '',
              icon: AppIcons.home,
              items: [
                SubMenuItem(
                  id: 'home',
                  label: 'menuConsole'.tr(),
                  path: '/app/homeview',
                  icon: AppIcons.home,
                ),
                SubMenuItem(
                  id: 'route_tree',
                  label: 'menuRouteTree'.tr(),
                  path: '/app/routetreeview',
                  icon: AppIcons.panel,
                ),
                SubMenuItem(
                  id: 'updater',
                  label: 'menuOasUpdate'.tr(),
                  path: '/app/updaterview',
                  icon: AppIcons.refresh,
                ),
                SubMenuItem(
                  id: 'tools',
                  label: 'menuTools'.tr(),
                  path: '/app/toolview',
                  icon: AppIcons.tool,
                ),
                SubMenuItem(
                  id: 'notification_test',
                  label: 'menuNotificationTest'.tr(),
                  path: '/app/notificationtestview',
                  icon: AppIcons.notificationsOn,
                ),
                SubMenuItem(
                  id: 'notifications',
                  label: 'menuNotifications'.tr(),
                  path: '/app/notificationsview',
                  icon: AppIcons.notifications,
                ),
              ],
            ),
            SubMenuBranch(
              id: 'components',
              label: 'menuComponents'.tr(),
              icon: AppIcons.panel,
              items: [
                SubMenuItem(
                  id: 'component_gallery_basics',
                  label: 'menuComponentBasics'.tr(),
                  path: '/app/componentbasicsview',
                  icon: AppIcons.plugin,
                ),
                SubMenuItem(
                  id: 'component_gallery_rows',
                  label: 'menuComponentRows'.tr(),
                  path: '/app/componentrowsview',
                  icon: AppIcons.pluginInventory,
                ),
                SubMenuItem(
                  id: 'component_gallery_feedback',
                  label: 'menuComponentFeedback'.tr(),
                  path: '/app/componentfeedbackview',
                  icon: AppIcons.feedback,
                ),
                SubMenuItem(
                  id: 'component_gallery_layout',
                  label: 'menuComponentLayout'.tr(),
                  path: '/app/componentlayoutview',
                  icon: AppIcons.sidebar,
                ),
                SubMenuItem(
                  id: 'component_gallery_motion',
                  label: 'menuComponentMotion'.tr(),
                  path: '/app/componentmotionview',
                  icon: AppIcons.replay,
                ),
                SubMenuItem(
                  id: 'component_gallery_risk',
                  label: 'menuComponentRisk'.tr(),
                  path: '/app/componentriskview',
                  icon: AppIcons.riskWarning,
                ),
                SubMenuItem(
                  id: 'component_submenu',
                  label: 'menuComponentSubmenu'.tr(),
                  path: '/app/componentsubmenuview',
                  icon: AppIcons.menu,
                ),
                SubMenuItem(
                  id: 'args_fixture',
                  label: 'menuComponentArgsFixture'.tr(),
                  path: '/app/argsfixtureview',
                  icon: AppIcons.todo,
                ),
                SubMenuItem(
                  id: 'args_legacy_fixture',
                  label: 'menuComponentArgsLegacyFixture'.tr(),
                  path: '/app/argslegacyfixtureview',
                  icon: AppIcons.replay,
                ),
              ],
            ),
          ];
        case 'settings':
          return [
            SubMenuBranch(
              id: 'settings_shortcuts',
              label: '',
              icon: AppIcons.configure,
              items: [
                SubMenuItem(
                  id: 'general',
                  label: 'menuSettingsGeneral'.tr(),
                  path: '/app/settings/generalview',
                  icon: AppIcons.configure,
                ),
                SubMenuItem(
                  id: 'appearance',
                  label: 'menuSettingsAppearance'.tr(),
                  path: '/app/settings/appearanceview',
                  icon: AppIcons.theme,
                ),
                SubMenuItem(
                  id: 'connection',
                  label: 'menuSettingsConnection'.tr(),
                  path: '/app/settings/connectionview',
                  icon: AppIcons.link,
                ),
                SubMenuItem(
                  id: 'about',
                  label: 'menuSettingsAbout'.tr(),
                  path: '/app/settings/aboutview',
                  icon: AppIcons.info,
                ),
              ],
            ),
          ];
      }
      return const [];
    });

int? subMenuIndexOf(List<SubMenuBranch> branches, String? id) {
  var offset = 0;
  for (final branch in branches) {
    final index = branch.items.indexWhere((item) => item.id == id);
    if (index >= 0) return offset + index;
    offset += branch.items.length;
  }
  return null;
}

String? subMenuIdForPath(List<SubMenuBranch> branches, String path) {
  final target = path.startsWith('/') ? path : '/$path';
  for (final branch in branches) {
    for (final item in branch.items) {
      if (item.path == target) return item.id;
    }
  }
  return null;
}
