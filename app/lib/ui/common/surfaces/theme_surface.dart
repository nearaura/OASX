import 'package:exui/exui.dart';
import 'package:flutter/material.dart';

import 'package:oasx/ui/themes/glass.dart';

class ThemeSurface extends StatelessWidget {
  const ThemeSurface({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  @override
  Widget build(BuildContext context) {
    final Widget surface = GlassSurface(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: child,
    );
    return surface.padding(margin);
  }
}
