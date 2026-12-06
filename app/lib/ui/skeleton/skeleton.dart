import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/appearance_state.dart';
import '../common/layout/window_layout.dart';
import '../common/navigator/menu_destination.dart';
import '../common/navigator/menu_page.dart';
import 'layout/layout.dart';
import 'layout/narrow.dart';
import 'router/app_router.gr.dart';

@RoutePage(name: 'SkeletonRoute')
class Skeleton extends StatelessWidget {
  const Skeleton({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      builder: (context, child) {
        final tabs = AutoTabsRouter.of(context);
        final destination = MainDestination.fromTabs(tabs);
        final inMenu = tabs.currentChild?.name == MenuRoute.name;
        final section = inMenu
            ? MenuSection.forSegment(
                tabs.currentSegments.last.params.optString('section'),
              )
            : null;
        final page = !inMenu
            ? NarrowPage.main
            : section == null
            ? NarrowPage.menu
            : NarrowPage.submenu;
        return _HomeFrame(
          destination: destination,
          menuSection: section,
          narrowPage: page,
          mainArea: child,
          openDestination: (item) => item.open(tabs),
          openMenu: () =>
              tabs.navigate(const MenuRoute(children: [MenuIndexRoute()])),
          returnToMain: () => destination.open(tabs),
          leaveMenuOnResize: () {
            tabs.markUrlStateForReplace();
            destination.open(tabs);
          },
        );
      },
    );
  }
}

class _HomeFrame extends ConsumerStatefulWidget {
  const _HomeFrame({
    required this.destination,
    required this.menuSection,
    required this.narrowPage,
    required this.mainArea,
    required this.openDestination,
    required this.openMenu,
    required this.returnToMain,
    required this.leaveMenuOnResize,
  });

  final MainDestination destination;
  final MenuSection? menuSection;
  final NarrowPage narrowPage;
  final Widget mainArea;
  final ValueChanged<MainDestination> openDestination;
  final VoidCallback openMenu;
  final VoidCallback returnToMain;
  final VoidCallback leaveMenuOnResize;

  @override
  ConsumerState<_HomeFrame> createState() => _SkeletonState();
}

class _SkeletonState extends ConsumerState<_HomeFrame> {
  MenuSection? _browsing;

  @override
  void didUpdateWidget(_HomeFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination != widget.destination) _browsing = null;
  }

  bool _mustLeaveMenu(BuildContext context) =>
      widget.narrowPage != NarrowPage.main &&
      WindowLayout.forSize(MediaQuery.sizeOf(context)) != WindowLayout.narrow;

  @override
  Widget build(BuildContext context) {
    final showStatus = ref.watch(showStatusTagProvider);
    final section = _browsing ?? widget.destination.section;
    if (_mustLeaveMenu(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mustLeaveMenu(context)) widget.leaveMenuOnResize();
      });
    }
    return Layout(
      title: 'OASX · ${widget.destination.title ?? widget.destination.label}',
      submenuTitle: widget.menuSection?.label ?? section.label,
      menu: PrimaryMenu(
        selected: section,
        onSelect: (value) => setState(() => _browsing = value),
      ),
      submenu: (afterSelect) => SecondaryMenu(
        section: section,
        destination: widget.destination,
        onSelect: (value) {
          afterSelect?.call();
          widget.openDestination(value);
        },
      ),
      mainArea: widget.mainArea,
      narrowPage: widget.narrowPage,
      openMenu: widget.openMenu,
      returnToMain: widget.returnToMain,
      status: showStatus
          ? const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Chip(label: Text('演示数据')),
            )
          : null,
    );
  }
}
