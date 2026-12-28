import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/config/args_view.dart';
import 'package:oasx/ui/connection/login_page.dart';
import 'package:oasx/ui/home/component_gallery/component_basics_view.dart';
import 'package:oasx/ui/home/component_gallery/component_feedback_view.dart';
import 'package:oasx/ui/home/component_gallery/component_layout_view.dart';
import 'package:oasx/ui/home/component_gallery/component_motion_view.dart';
import 'package:oasx/ui/home/component_gallery/component_risk_view.dart';
import 'package:oasx/ui/home/component_gallery/component_rows_view.dart';
import 'package:oasx/ui/home/home_view.dart';
import 'package:oasx/ui/home/notification_test_view.dart';
import 'package:oasx/ui/home/tool_view.dart';
import 'package:oasx/ui/notifications/notifications_view.dart';
import 'package:oasx/ui/onboarding/onboarding_page.dart';
import 'package:oasx/ui/overview/overview_view.dart';
import 'package:oasx/ui/settings/about_view.dart';
import 'package:oasx/ui/settings/appearance_view.dart';
import 'package:oasx/ui/settings/connection_settings_view.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';
import 'package:oasx/ui/skeleton/gate/storage_error_page.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/skeleton/skeleton.dart';
import 'package:oasx/ui/submenu/component_submenu_view.dart';
import 'package:oasx/ui/submenu/menu_view.dart';
import 'package:oasx/ui/tasks/task_config_view.dart';
import 'package:oasx/ui/update/oas_update_view.dart';

final appRouterProvider = Provider.autoDispose<AppRouter>((ref) {
  final router = AppRouter();
  void syncNavigation() {
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final location = router.urlState;
      final match = location.topMatch;
      if (match == null) return;
      if (match.name == LoginRoute.name) {
        ref.invalidate(navigationProvider);
        ref.invalidate(instanceOverviewProvider);
        ref.invalidate(taskArgsProvider);
        return;
      }
      final navigation = ref.read(navigationProvider.notifier);
      if (match.name == MenuRoute.name || match.name == SubmenuRoute.name) {
        navigation.openMenuRoute(match.params.optString('section'));
        return;
      }
      final destination =
          match.meta[MainDestination.metaKey] as MainDestination?;
      if (destination == null) return;
      final instanceId = match.params.optString('instanceId');
      final taskId = match.params.optString('taskId');
      final primaryMenuId = instanceId ?? destination.primaryMenuId;
      if (primaryMenuId == null) return;
      navigation.showDestination((
        path: location.uri.toString(),
        primaryMenuId: primaryMenuId,
        secondaryMenuId: taskId ?? destination.id,
        title: destination.title ?? destination.label,
        instanceId: instanceId,
        taskId: taskId,
      ));
    });
  }

  router.navigationHistory.addListener(syncNavigation);
  ref.onDispose(() {
    router.navigationHistory.removeListener(syncNavigation);
    router.dispose();
  });
  return router;
});

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  // 置位与生命周期。 见 docs/openspec/changes/root-gate/design.md$3
  bool startupComplete = false;

  @override
  List<AutoRoute> get routes => [
    AutoRoute(path: GatePage.path, page: GateRoute.page),
    AutoRoute(path: StorageErrorPage.path, page: StorageErrorRoute.page),
    AutoRoute(
      path: Skeleton.path,
      page: SkeletonRoute.page,
      children: [
        AutoRoute(
          path: OverviewView.path,
          page: OverviewRoute.page,
          meta: OverviewView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: OasUpdateView.path,
          page: OasUpdateRoute.page,
          meta: OasUpdateView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: ArgsView.path,
          page: ArgsRoute.page,
          meta: ArgsView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: TaskConfigView.path,
          page: TaskConfigRoute.page,
          meta: TaskConfigView.routeMeta,
          usesPathAsKey: true,
        ),
        AutoRoute(
          path: HomeView.path,
          page: HomeRoute.page,
          meta: HomeView.routeMeta,
        ),
        AutoRoute(
          path: ComponentBasicsView.path,
          page: ComponentGalleryBasicsRoute.page,
          meta: ComponentBasicsView.routeMeta,
        ),
        AutoRoute(
          path: ComponentRowsView.path,
          page: ComponentGalleryRowsRoute.page,
          meta: ComponentRowsView.routeMeta,
        ),
        AutoRoute(
          path: ComponentFeedbackView.path,
          page: ComponentGalleryFeedbackRoute.page,
          meta: ComponentFeedbackView.routeMeta,
        ),
        AutoRoute(
          path: ComponentLayoutView.path,
          page: ComponentGalleryLayoutRoute.page,
          meta: ComponentLayoutView.routeMeta,
        ),
        AutoRoute(
          path: ComponentMotionView.path,
          page: ComponentGalleryMotionRoute.page,
          meta: ComponentMotionView.routeMeta,
        ),
        AutoRoute(
          path: ComponentRiskView.path,
          page: ComponentGalleryRiskRoute.page,
          meta: ComponentRiskView.routeMeta,
        ),
        AutoRoute(
          path: ComponentSubmenuView.path,
          page: ComponentSubmenuViewRoute.page,
          meta: ComponentSubmenuView.routeMeta,
        ),
        AutoRoute(
          path: NotificationTestView.path,
          page: NotificationTestRoute.page,
          meta: NotificationTestView.routeMeta,
        ),
        AutoRoute(
          path: NotificationsView.path,
          page: NotificationsRoute.page,
          meta: NotificationsView.routeMeta,
        ),
        AutoRoute(
          path: ToolView.path,
          page: ToolRoute.page,
          meta: ToolView.routeMeta,
        ),
        AutoRoute(
          path: SettingsView.path,
          page: SettingsRoute.page,
          meta: SettingsView.routeMeta,
        ),
        AutoRoute(
          path: AboutView.path,
          page: AboutRoute.page,
          meta: AboutView.routeMeta,
        ),
        AutoRoute(
          path: AppearanceView.path,
          page: AppearanceRoute.page,
          meta: AppearanceView.routeMeta,
        ),
        AutoRoute(
          path: ConnectionSettingsView.path,
          page: ConnectionSettingsRoute.page,
          meta: ConnectionSettingsView.routeMeta,
        ),
        AutoRoute(path: MenuPage.path, page: MenuRoute.page),
        AutoRoute(
          path: SubmenuPage.path,
          page: SubmenuRoute.page,
          usesPathAsKey: true,
        ),
      ],
    ),
    AutoRoute(path: OnboardingPage.path, page: OnboardingRoute.page),
    AutoRoute(path: LoginPage.path, page: LoginRoute.page),
  ];
}
