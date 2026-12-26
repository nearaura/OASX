import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/themes/glass.dart';

class ThemeSurface extends StatelessWidget {
  const ThemeSurface({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.tier = GlassTier.card,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  final GlassTier tier;
  @override
  Widget build(BuildContext context) {
    final Widget surface = GlassSurface(tier: tier, child: child);
    return surface.padding(margin);
  }
}
