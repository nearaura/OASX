import 'package:flutter/material.dart';

import 'package:oasx/ui/common/style/widget_style.dart';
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
    return GlassSurface(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      child: child,
    ).padded(margin);
  }
}
