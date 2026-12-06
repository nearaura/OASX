import 'package:flutter/widgets.dart';

/// 窗口宽高比断点，骨架与业务页共用。见 docs/architecture.md §2.5。
enum WindowLayout {
  wide,
  medium,
  narrow;

  static WindowLayout forSize(Size size) {
    final ratio = size.aspectRatio;
    if (ratio >= 1.35) return wide;
    if (ratio >= .85) return medium;
    return narrow;
  }
}
