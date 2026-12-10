import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/themes/backdrop.dart';

class ThemeBody extends StatelessWidget {
  const ThemeBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      GlassBackgroundSource(child: AppBackdrop(child: child));
}

class ThemeBackground extends StatelessWidget {
  const ThemeBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AppBackdrop(child: child);
}
