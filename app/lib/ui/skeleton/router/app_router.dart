import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/instance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';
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
  var applyingRequest = false;
  var applied = Future<void>.value();
  ref.listen(navigationProvider.select((state) => state.requestedPath), (
    _,
    path,
  ) {
    if (path == null) return;
    applied = applied.then((_) async {
      if (!ref.mounted ||
          ref.read(navigationProvider).requestedPath != path ||
          router.currentUrl == path) {
        return;
      }
      applyingRequest = true;
      try {
        await router._replaceMainAreaDestination(path);
      } finally {
        applyingRequest = false;
      }
    });
  });
  void syncNavigation() {
    if (applyingRequest) return;
    scheduleMicrotask(() {
      if (!ref.mounted || applyingRequest) return;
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
      final destination = _destinationFromMatch(location.uri.toString(), match);
      if (destination != null) navigation.showDestination(destination);
    });
  }

  router.navigationHistory.addListener(syncNavigation);
  ref.onDispose(() {
    router.navigationHistory.removeListener(syncNavigation);
    router.dispose();
  });
  return router;
});

ActiveDestination? _destinationFromMatch(String path, RouteMatch match) {
  final meta = match.meta[MainDestination.metaKey] as MainDestination?;
  if (meta == null) return null;
  final instanceId = match.params.optString('instanceId');
  final taskId = match.params.optString('taskId');
  final menuId = instanceId ?? meta.primaryMenuId;
  if (menuId == null) return null;
  return (
    path: path,
    primaryMenuId: menuId,
    secondaryMenuId: taskId ?? meta.id,
    title: meta.title ?? meta.label,
    instanceId: instanceId,
    taskId: taskId,
  );
}

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  // 置位与生命周期。 见 docs/openspec/changes/root-gate/design.md$3
  bool startupComplete = false;

  ActiveDestination? mainDestinationFor(String path) {
    final match = _mainAreaMatch(path);
    return match == null ? null : _destinationFromMatch(path, match);
  }

  RouteMatch? _mainAreaMatch(String path) {
    final uri = Uri.tryParse(path);
    if (uri == null || !path.startsWith('/') || path.startsWith('//')) {
      return null;
    }
    final root = matcher.matchUri(uri)?.lastOrNull;
    return root?.name == SkeletonRoute.name ? root?.children?.lastOrNull : null;
  }

  Future<void> _replaceMainAreaDestination(String path) async {
    final child = innerRouterOf<StackRouter>(SkeletonRoute.name);
    final match = _mainAreaMatch(path);
    if (child == null || match == null) return;
    await navigatePathReplacingChild(this, child, path, match.key);
  }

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
