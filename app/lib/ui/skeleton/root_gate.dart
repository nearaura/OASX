import 'package:flutter/material.dart';

import '../connection/disconnected_page.dart';
import '../onboarding/setup_page.dart';
import 'home_skeleton.dart';
import 'router/app_router.dart';

enum EntryScreen { main, setup, disconnected }

class RootGate extends StatefulWidget {
  const RootGate({super.key, this.initialScreen});

  final EntryScreen? initialScreen;

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  late EntryScreen _screen =
      widget.initialScreen ??
      switch (const String.fromEnvironment('OASX_LAYOUT_ENTRY')) {
        'setup' => EntryScreen.setup,
        'disconnected' => EntryScreen.disconnected,
        _ => EntryScreen.main,
      };

  @override
  Widget build(BuildContext context) {
    return switch (_screen) {
      EntryScreen.main => HomeSkeleton(
        onConfigure: () => AppRouter.openHostConfiguration(context),
      ),
      EntryScreen.setup => SetupPage(
        onContinue: () => setState(() => _screen = EntryScreen.main),
      ),
      EntryScreen.disconnected => DisconnectedPage(
        onChangeHost: () => setState(() => _screen = EntryScreen.setup),
      ),
    };
  }
}
