import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart'
    show primaryMenuIndexOf, primaryMenuProvider;
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/common/navigator/page_navigation.dart';
import 'package:oasx/ui/community/star_prompt_host.dart';
import 'package:oasx/ui/skeleton/app_update_host.dart';
import 'package:oasx/ui/skeleton/layout/layout.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';
import 'package:oasx/ui/submenu/menu_data.dart'
    show secondaryMenuIndexOf, secondaryMenuIdForPath, secondaryMenuProvider;
import 'package:oasx/ui/submenu/menu_view.dart';

@RoutePage(name: 'SkeletonRoute')
class Skeleton extends StatelessWidget {
  const Skeleton({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context) =>
      AutoRouter(builder: (_, child) => _MainFrame(mainArea: child));
}

class _MainFrame extends ConsumerWidget {
  const _MainFrame({required this.mainArea});

  final Widget mainArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(l10nRevisionProvider);
    final router = AutoRouter.of(context, watch: true);
    final current = router.current;
    final navigation = ref.watch(navigationProvider);
    final active = navigation.active;
    final submenuId = current.params.optString('section');
    final submenu = ref
        .watch(primaryMenuProvider)
        .where((item) => item.id == submenuId)
        .firstOrNull;
    final page = switch (current.name) {
      MenuRoute.name => NarrowPage.menu,
      SubmenuRoute.name =>
        submenu == null ? NarrowPage.menu : NarrowPage.submenu,
      _ => NarrowPage.main,
    };
    final groupId =
        navigation.browsingGroupId ?? active?.primaryMenuId ?? 'home';
    final returnPath = active?.path ?? '/homeview';
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    final instanceId = active?.instanceId;
    // navigation state 存词条 key，显示时按当前译文现算。 见 docs/openspec/changes/dynamic-l10n/design.md
    final title = (active?.title ?? 'menuHome').tr();

    PageTransitionDirection directionFor(String path) {
      if (path == '/menu' || path.startsWith('/menu/')) {
        return PageTransitionDirection.up;
      }
      if (router.current.name == MenuRoute.name ||
          router.current.name == SubmenuRoute.name) {
        return PageTransitionDirection.down;
      }
      final current = ref.read(navigationProvider).active;
      if (current == null) return PageTransitionDirection.down;
      final primary = ref.read(primaryMenuProvider);
      if (current.primaryMenuId != groupId) {
        final from = primaryMenuIndexOf(primary, current.primaryMenuId);
        final to = primaryMenuIndexOf(primary, groupId);
        return to != null && from != null && to < from
            ? PageTransitionDirection.up
            : PageTransitionDirection.down;
      }
      final branches = ref.read(secondaryMenuProvider(groupId));
      final from = secondaryMenuIndexOf(branches, current.secondaryMenuId);
      final target = secondaryMenuIdForPath(branches, path);
      final to = secondaryMenuIndexOf(branches, target);
      return to != null && from != null && to < from
          ? PageTransitionDirection.up
          : PageTransitionDirection.down;
    }

    void open(String path) {
      final target = path.startsWith('/') ? path.substring(1) : path;
      replacePathWithPageTransition(
        context,
        router,
        target,
        direction: directionFor(path),
      );
    }

    final navigationNotifier = ref.read(navigationProvider.notifier);

    void selectPrimary(String id) => navigationNotifier.browse(id);

    if (page != NarrowPage.main &&
        WindowLayout.forSize(MediaQuery.sizeOf(context)) !=
            WindowLayout.narrow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted &&
            WindowLayout.forSize(MediaQuery.sizeOf(context)) !=
                WindowLayout.narrow &&
            (router.current.name == MenuRoute.name ||
                router.current.name == SubmenuRoute.name)) {
          open(returnPath);
        }
      });
    }

    return Layout(
      title: layout == WindowLayout.wide && instanceId != null
          ? 'OASX / ${instanceId.toUpperCase()} / $title'
          : 'OASX · $title',
      submenuTitle: submenu?.label ?? '',
      menu: PrimaryMenu(
        selected: groupId,
        compact: layout == WindowLayout.wide,
        onSelect: selectPrimary,
      ),
      submenu: (afterSelect) => SecondaryMenu(
        primaryMenuId: groupId,
        onLeafTap: (path) {
          afterSelect?.call();
          if (router.currentPath == path) {
            navigationNotifier.browse(null);
          } else {
            open(path);
          }
        },
      ),
      mainArea: AppUpdateHost(
        menuOpen: page != NarrowPage.main,
        child: StarPromptHost(
          menuOpen: page != NarrowPage.main,
          child: mainArea,
        ),
      ),
      narrowPage: page,
      openMenu: () => open('/menu'),
      returnToMain: () => open(returnPath),
    );
  }
}
