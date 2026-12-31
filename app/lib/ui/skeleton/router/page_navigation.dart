import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

// navigatePath 复用根外壳；动画只替换子页，旧子页在转场结束后清理。 见 docs/openspec/changes/navigator/design.md
Future<void> navigatePathInMainArea(
  StackRouter root,
  StackRouter child,
  PageRequest request,
  LocalKey targetKey,
  List<String> Function() currentHistory,
) async {
  final previous = child.stackData.where((route) {
    final path = '/app/${route.route.stringMatch.replaceAll(r'\', '/')}';
    return !request.history.any((entry) => Uri.parse(entry).path == path);
  }).toList();
  final context = child.navigatorKey.currentContext;
  final reusesPage = child.stackData.any((route) => route.key == targetKey);
  final directions =
      (request.change == PageChange.replace && previous.isEmpty) ||
          !request.animate ||
          request.change == PageChange.back ||
          context == null ||
          reusesPage ||
          _isInstant(context)
      ? null
      : PageTransitionScope.maybeOf(context)?.directions;

  void removePrevious() {
    if (child.navigatorKey.currentState?.mounted != true) return;
    for (final route in previous) {
      final path = '/app/${route.route.stringMatch.replaceAll(r'\', '/')}';
      if (currentHistory().any((entry) => Uri.parse(entry).path == path)) {
        continue;
      }
      if (!identical(child.current, route) && child.stackData.contains(route)) {
        child.removeRoute(route);
      }
    }
  }

  directions?.begin(
    direction: request.direction,
    onComplete: () => scheduleMicrotask(removePrevious),
  );
  if (request.change != PageChange.push) root.markUrlStateForReplace();
  await root.navigatePath(request.path);
  if (directions == null) removePrevious();
}

bool _isInstant(BuildContext context) {
  final theme = Theme.of(context);
  final builder = theme.pageTransitionsTheme.builders[theme.platform];
  return AppMotion.reduced(context) ||
      (builder is AppPageTransitionsBuilder &&
          builder.transitionDuration == Duration.zero);
}
