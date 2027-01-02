import 'package:flutter/material.dart';

const _buttonSize = Size.square(36);

const overviewToolbarButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(_buttonSize),
  fixedSize: WidgetStatePropertyAll(_buttonSize),
  padding: WidgetStatePropertyAll(EdgeInsets.zero),
  iconSize: WidgetStatePropertyAll(20),
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
  ),
);

Color overviewToolbarToggleColor(BuildContext context, {required bool on}) {
  final scheme = Theme.of(context).colorScheme;
  return on
      ? scheme.onSurface
      : Color.lerp(scheme.onSurface, scheme.surface, .5)!;
}
