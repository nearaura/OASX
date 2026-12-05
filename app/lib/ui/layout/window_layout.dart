import 'package:flutter/widgets.dart';

enum WindowLayout {
  wide,
  medium,
  narrow;

  static WindowLayout forSize(Size size) {
    final ratio = size.width / size.height;
    if (size.width >= 1000 && ratio >= 1.35) return wide;
    if (size.width >= 640 && ratio >= .85) return medium;
    return narrow;
  }
}
