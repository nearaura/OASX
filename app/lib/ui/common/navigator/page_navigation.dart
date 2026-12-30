import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

// 需要动画时直接 replacePath 会先移除旧页;先 push 保住旧页,新页进入动画完成后再移除;「无」样式和减少动画直接替换,历史语义仍是替换。 见 docs/openspec/changes/skeleton/design.md$5
void replacePathWithPageTransition(
  BuildContext context,
  StackRouter router,
  String path, {
  PageTransitionDirection direction = PageTransitionDirection.down,
}) {
  final currentPath = path.startsWith('/') ? path : '/$path';
  if (path.isEmpty || router.currentPath == currentPath) return;

  if (_isInstant(context)) {
    unawaited(router.replacePath(path));
    return;
  }

  final directions = PageTransitionScope.maybeOf(context)?.directions;
  final previous = router.current;
  if (directions == null) {
    unawaited(router.replacePath(path));
    return;
  }

  directions.begin(
    direction: direction,
    onComplete: () {
      scheduleMicrotask(() {
        if (router.navigatorKey.currentState?.mounted != true) return;
        if (!router.stack.any((page) => identical(page.routeData, previous))) {
          return;
        }
        router.removeRoute(previous);
      });
    },
  );
  router.markUrlStateForReplace();
  unawaited(router.pushPath(path));
}

// navigatePath 复用根外壳；动画只替换子页，旧子页在转场结束后清理。 见 docs/openspec/changes/navigator/design.md
Future<void> navigatePathReplacingChild(
  StackRouter root,
  StackRouter child,
  String path,
  LocalKey targetKey,
) async {
  final previous = child.current;
  final context = child.navigatorKey.currentContext;
  final reusesPage = child.stackData.any((route) => route.key == targetKey);
  final directions = context == null || reusesPage || _isInstant(context)
      ? null
      : PageTransitionScope.maybeOf(context)?.directions;

  void removePrevious() {
    if (child.navigatorKey.currentState?.mounted == true &&
        !identical(child.current, previous) &&
        child.stackData.any((route) => identical(route, previous))) {
      child.removeRoute(previous);
    }
  }

  directions?.begin(
    direction: PageTransitionDirection.down,
    onComplete: () => scheduleMicrotask(removePrevious),
  );
  root.markUrlStateForReplace();
  await root.navigatePath(path);
  if (directions == null) removePrevious();
}

bool _isInstant(BuildContext context) {
  final theme = Theme.of(context);
  final builder = theme.pageTransitionsTheme.builders[theme.platform];
  return AppMotion.reduced(context) ||
      (builder is AppPageTransitionsBuilder &&
          builder.transitionDuration == Duration.zero);
}
