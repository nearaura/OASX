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
    return Padding(
      padding: margin,
      child: GlassSurface(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: child,
      ),
    );
  }
}
