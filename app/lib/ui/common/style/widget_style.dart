import 'package:flutter/widgets.dart';

/// 链式 Widget 样式扩展。
///
/// 写法约定与取值来源见
/// docs/openspec/changes/style-system/design.md「二、写法约定」。
extension WidgetStyleX on Widget {
  /// 等价于 `Padding(padding: padding, child: this)`。
  Widget padded(EdgeInsetsGeometry padding, {Key? key}) {
    return Padding(key: key, padding: padding, child: this);
  }

  /// 等价于 `Padding(padding: EdgeInsets.all(value), child: this)`。
  Widget paddingAll(double value, {Key? key}) {
    return padded(EdgeInsets.all(value), key: key);
  }

  /// 等价于 `Padding(padding: EdgeInsets.symmetric(...), child: this)`。
  Widget paddingSymmetric({
    double horizontal = 0,
    double vertical = 0,
    Key? key,
  }) {
    return padded(
      EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical),
      key: key,
    );
  }

  /// 等价于 `Padding(padding: EdgeInsets.only(...), child: this)`。
  Widget paddingOnly({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
    Key? key,
  }) {
    return padded(
      EdgeInsets.only(left: left, top: top, right: right, bottom: bottom),
      key: key,
    );
  }

  /// 等价于
  /// `DecoratedBox(decoration: decoration, position: position, child: this)`。
  Widget decorated(
    Decoration decoration, {
    DecorationPosition position = DecorationPosition.background,
    Key? key,
  }) {
    return DecoratedBox(
      key: key,
      decoration: decoration,
      position: position,
      child: this,
    );
  }
}
