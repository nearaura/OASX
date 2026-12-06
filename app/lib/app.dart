import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/overview/overview_view.dart';
import 'ui/skeleton/root_gate.dart';
import 'ui/skeleton/router/app_router.dart';
import 'ui/skeleton/router/app_router.gr.dart';

class OasxApp extends ConsumerWidget {
  const OasxApp({super.key, this.initialScreen, this.showOverviewDemo = false});

  final EntryScreen? initialScreen;
  final bool showOverviewDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xff176c61));
    return ProviderScope(
      overrides: [showOverviewDemoProvider.overrideWithValue(showOverviewDemo)],
      child: MaterialApp.router(
        title: 'OASX',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: colors, useMaterial3: true),
        routerConfig: router.config(
          deepLinkBuilder: (link) {
            if (link.path != '/') return link;
            return switch (RootGate.resolve(initialScreen)) {
              EntryScreen.main => link,
              EntryScreen.setup => DeepLink.single(SetupRoute()),
              EntryScreen.disconnected => DeepLink.single(
                const DisconnectedRoute(),
              ),
            };
          },
        ),
      ),
    );
  }
}
