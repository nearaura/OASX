import 'package:flutter/material.dart';

import 'ui/shell/home_shell.dart';
import 'ui/shell/independent_page.dart';

enum EntryScreen { main, setup, disconnected }

class OasxApp extends StatefulWidget {
  const OasxApp({super.key, this.initialScreen = EntryScreen.main});

  final EntryScreen initialScreen;

  @override
  State<OasxApp> createState() => _OasxAppState();
}

class _OasxAppState extends State<OasxApp> {
  late EntryScreen _screen = widget.initialScreen;

  void _show(EntryScreen screen) => setState(() => _screen = screen);

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xff176c61));
    return MaterialApp(
      title: 'OASX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: colors, useMaterial3: true),
      home: switch (_screen) {
        EntryScreen.main => HomeShell(
            onConfigure: () => _show(EntryScreen.setup),
          ),
        EntryScreen.setup => IndependentPage(
            key: const ValueKey(EntryScreen.setup),
            onContinue: () => _show(EntryScreen.main),
          ),
        EntryScreen.disconnected => IndependentPage(
            key: const ValueKey(EntryScreen.disconnected),
            disconnected: true,
            onContinue: () => _show(EntryScreen.setup),
          ),
      },
    );
  }
}
