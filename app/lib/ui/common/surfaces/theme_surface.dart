import 'package:flutter/material.dart';
import 'package:mix/mix.dart';
import '../../themes/styles/panel_style.dart';

class ThemeSurface extends StatelessWidget {
  const ThemeSurface({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Box(style: panelStyle, child: child),
  );
}
