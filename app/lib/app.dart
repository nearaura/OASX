import 'package:flutter/material.dart';

import 'ui/skeleton/root_gate.dart';

class OasxApp extends StatelessWidget {
  const OasxApp({super.key, this.home = const RootGate()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xff176c61));
    return MaterialApp(
      title: 'OASX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: colors, useMaterial3: true),
      home: home,
    );
  }
}
