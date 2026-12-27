import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/theme_background.dart';
import 'package:oasx/ui/skeleton/layout/layout_shell_state_provider.dart';
import 'package:oasx/ui/skeleton/layout/medium.dart';
import 'package:oasx/ui/skeleton/layout/narrow.dart';
import 'package:oasx/ui/skeleton/layout/wide.dart';

class Layout extends ConsumerStatefulWidget {
  const Layout({super.key, required this.mainArea});

  final Widget mainArea;

  @override
  ConsumerState<Layout> createState() => _LayoutState();
}

class _LayoutState extends ConsumerState<Layout> {
  final _mainAreaKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
    if (ref.read(windowLayoutProvider) != layout) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(windowLayoutProvider.notifier).setLayout(layout);
      });
    }
  }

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
