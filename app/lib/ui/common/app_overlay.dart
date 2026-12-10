import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final backgroundKey = LiquidGlassScope.of(context);
  return showDialog<T>(
    context: context,
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .18),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      elevation: 0,
      child: LiquidSurface.overlay(
        backgroundKey: backgroundKey,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: builder(context),
        ),
      ),
    ),
  );
}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final backgroundKey = LiquidGlassScope.of(context);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => LiquidSurface.overlay(
      backgroundKey: backgroundKey,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: builder(context),
        ),
      ),
    ),
  );
}

Future<T?> showAppMenu<T>({
  required BuildContext context,
  required List<(String, T)> items,
}) => showAppDialog<T>(
  context: context,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (label, value) in items)
        ListTile(
          title: Text(label),
          onTap: () => Navigator.pop(context, value),
        ),
    ],
  ),
);
