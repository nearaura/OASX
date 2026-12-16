import 'package:flutter/widgets.dart';

/// 链式文字样式扩展，返回新的 [Text]。
///
/// 文字方法必须排在 Widget 包装方法之前；合并规则与保留的属性见
/// docs/openspec/changes/style-system/design.md「二、写法约定」。
extension TextStyleX on Text {
  /// 把 [style] 合并到当前 `style` 上，保留 Text 的其他全部属性。
  Text textStyle(TextStyle style) {
    return _copy(style: (this.style ?? const TextStyle()).merge(style));
  }

  Text textColor(Color color) => textStyle(TextStyle(color: color));

  Text fontSize(double size) => textStyle(TextStyle(fontSize: size));

  Text fontWeight(FontWeight weight) =>
      textStyle(TextStyle(fontWeight: weight));

  Text bold() => fontWeight(FontWeight.bold);

  Text italic() => textStyle(const TextStyle(fontStyle: FontStyle.italic));

  Text _copy({required TextStyle? style}) {
    final span = textSpan;
    if (span != null) {
      return Text.rich(
        span,
        key: key,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        // 保留原值以与迁移前完全等价。
        // ignore: deprecated_member_use
        textScaleFactor: textScaleFactor,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        semanticsIdentifier: semanticsIdentifier,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        hyphens: hyphens,
        selectionColor: selectionColor,
      );
    }
    return Text(
      data!,
      key: key,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      // 保留原值以与迁移前完全等价。
      // ignore: deprecated_member_use
      textScaleFactor: textScaleFactor,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      hyphens: hyphens,
      selectionColor: selectionColor,
    );
  }
}
