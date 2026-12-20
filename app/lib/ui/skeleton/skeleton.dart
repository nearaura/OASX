import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/appearance_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/common/navigator/menu_view.dart';
import 'package:oasx/ui/community/star_prompt_host.dart';
import 'package:oasx/ui/skeleton/layout/layout.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';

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
    final title = active?.title ?? '主页';

    void open(String path) {
      if (router.currentPath != path) {
        unawaited(router.replacePath(path.substring(1)));
      }
    }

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
        onSelect: ref.read(navigationProvider.notifier).browse,
      ),
      submenu: (afterSelect) => SecondaryMenu(
        primaryMenuId: groupId,
        onSelect: (path) {
          afterSelect?.call();
          if (router.currentPath == path) {
            ref.read(navigationProvider.notifier).browse(null);
          } else {
            open(path);
          }
        },
      ),
      mainArea: StarPromptHost(
        menuOpen: page != NarrowPage.main,
        child: mainArea,
      ),
      narrowPage: page,
      openMenu: () => open('/menu'),
      returnToMain: () => open(returnPath),
      status: ref.watch(showStatusTagProvider)
          ? const Chip(label: Text('演示数据')).paddingOnly(right: 16)
          : null,
    );
  }
}
