import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/layout/medium.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/skeleton/layout/wide.dart';

class Layout extends StatefulWidget {
  const Layout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  final _mainAreaKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    final mainArea = KeyedSubtree(key: _mainAreaKey, child: widget.mainArea);
    return LiquidGlassScope(
      child: [
        const Positioned.fill(child: ThemeBackdrop()),
        Positioned.fill(
          child: switch (layout) {
            WindowLayout.wide => WideLayout(mainArea: mainArea),
            WindowLayout.medium => MediumLayout(mainArea: mainArea),
            WindowLayout.narrow => NarrowLayout(mainArea: mainArea),
          },
        ),
      ].stack(fit: StackFit.expand),
    );
  }
}
