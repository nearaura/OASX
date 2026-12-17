import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// 只补 exui 1.0.11 没有、而 styled_widget 0.4.1 原有的链式效果。
///
/// 不重复 exui 已有能力：padding、装饰盒、裁剪、尺寸、对齐、expanded/flexible、
/// positioned、safeArea、opacity、gestureDetector 等继续用 `package:exui/exui.dart`。
/// 逐项对照见 `docs/openspec/changes/style-system/styled-widget-mapping.md`。
extension WidgetGapStyle on Widget {
  /// styled_widget 的 `parent`：把当前 widget 交给一个父级构造器。
  Widget parent(Widget Function({required Widget child}) parent) =>
      parent(child: this);

  /// 方向相关的 padding；exui 的 padding 只接受 [EdgeInsets]。
  Widget paddingDirectional({
    Key? key,
    double? all,
    double? horizontal,
    double? vertical,
    double? top,
    double? bottom,
    double? start,
    double? end,
  }) => Padding(
    key: key,
    padding: EdgeInsetsDirectional.only(
      top: top ?? vertical ?? all ?? 0.0,
      bottom: bottom ?? vertical ?? all ?? 0.0,
      start: start ?? horizontal ?? all ?? 0.0,
      end: end ?? horizontal ?? all ?? 0.0,
    ),
    child: this,
  );

  Widget offstage({Key? key, bool offstage = true}) =>
      Offstage(key: key, offstage: offstage, child: this);

  Widget backgroundBlur(double sigma, {Key? key}) => BackdropFilter(
    key: key,
    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    child: this,
  );

  Widget borderRadiusDirectional({
    Key? key,
    double? all,
    double? topStart,
    double? topEnd,
    double? bottomStart,
    double? bottomEnd,
  }) => DecoratedBox(
    key: key,
    decoration: BoxDecoration(
      borderRadius: BorderRadiusDirectional.only(
        topStart: Radius.circular(topStart ?? all ?? 0.0),
        topEnd: Radius.circular(topEnd ?? all ?? 0.0),
        bottomStart: Radius.circular(bottomStart ?? all ?? 0.0),
        bottomEnd: Radius.circular(bottomEnd ?? all ?? 0.0),
      ),
    ),
    child: this,
  );

  Widget clipRect({
    Key? key,
    CustomClipper<Rect>? clipper,
    Clip clipBehavior = Clip.hardEdge,
  }) => ClipRect(
    key: key,
    clipper: clipper,
    clipBehavior: clipBehavior,
    child: this,
  );

  Widget elevation(
    double elevation, {
    Key? key,
    BorderRadiusGeometry borderRadius = BorderRadius.zero,
    Color shadowColor = const Color(0xFF000000),
  }) => Material(
    key: key,
    color: Colors.transparent,
    elevation: elevation,
    borderRadius: borderRadius,
    shadowColor: shadowColor,
    child: this,
  );

  Widget neumorphism({
    Key? key,
    required double elevation,
    BorderRadius borderRadius = BorderRadius.zero,
    Color backgroundColor = const Color(0xffEDF1F5),
    double curve = 0.0,
  }) {
    final offset = elevation / 2;
    final colorOffset = (40 * curve).toInt();
    int adjust(int channel) => (channel + colorOffset).clamp(0, 255);
    final base = [
      (backgroundColor.r * 255).round(),
      (backgroundColor.g * 255).round(),
      (backgroundColor.b * 255).round(),
    ];
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(
              adjust(base[0]),
              adjust(base[1]),
              adjust(base[2]),
              1.0,
            ),
            Color.fromRGBO(
              adjust(base[0] - 2 * colorOffset),
              adjust(base[1] - 2 * colorOffset),
              adjust(base[2] - 2 * colorOffset),
              1.0,
            ),
          ],
        ),
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.white,
            blurRadius: elevation.abs(),
            offset: Offset(-offset, -offset),
          ),
          BoxShadow(
            color: const Color(0xAAA3B1C6),
            blurRadius: elevation.abs(),
            offset: Offset(offset, offset),
          ),
        ],
      ),
      child: this,
    );
  }

  Widget ripple({
    Key? key,
    Color? focusColor,
    Color? hoverColor,
    Color? highlightColor,
    Color? splashColor,
    InteractiveInkFeatureFactory? splashFactory,
    double? radius,
    ShapeBorder? customBorder,
    bool enableFeedback = true,
    bool excludeFromSemantics = false,
    FocusNode? focusNode,
    bool canRequestFocus = true,
    bool autoFocus = false,
    bool enable = true,
  }) => Builder(
    key: key,
    builder: (context) {
      if (!enable) return this;
      final gestures = context.findAncestorWidgetOfExactType<GestureDetector>();
      return Material(
        color: Colors.transparent,
        child: InkWell(
          focusColor: focusColor,
          hoverColor: hoverColor,
          highlightColor: highlightColor,
          splashColor: splashColor,
          splashFactory: splashFactory,
          radius: radius,
          customBorder: customBorder,
          enableFeedback: enableFeedback,
          excludeFromSemantics: excludeFromSemantics,
          focusNode: focusNode,
          canRequestFocus: canRequestFocus,
          autofocus: autoFocus,
          onTap: gestures?.onTap,
          child: this,
        ),
      );
    },
  );

  Widget rotate({
    Key? key,
    required double angle,
    Offset? origin,
    AlignmentGeometry alignment = Alignment.center,
    bool transformHitTests = true,
  }) => Transform.rotate(
    key: key,
    angle: angle,
    origin: origin,
    alignment: alignment,
    transformHitTests: transformHitTests,
    child: this,
  );

  Widget scale({
    Key? key,
    double? all,
    double? x,
    double? y,
    Offset? origin,
    AlignmentGeometry alignment = Alignment.center,
    bool transformHitTests = true,
  }) => Transform(
    key: key,
    transform: Matrix4.diagonal3Values(x ?? all ?? 0, y ?? all ?? 0, 1.0),
    alignment: alignment,
    origin: origin,
    transformHitTests: transformHitTests,
    child: this,
  );

  Widget translate({
    Key? key,
    required Offset offset,
    bool transformHitTests = true,
  }) => Transform.translate(
    key: key,
    offset: offset,
    transformHitTests: transformHitTests,
    child: this,
  );

  Widget transform({
    Key? key,
    required Matrix4 transform,
    Offset? origin,
    AlignmentGeometry? alignment,
    bool transformHitTests = true,
  }) => Transform(
    key: key,
    transform: transform,
    origin: origin,
    alignment: alignment,
    transformHitTests: transformHitTests,
    child: this,
  );

  Widget overflow({
    Key? key,
    AlignmentGeometry alignment = Alignment.center,
    double? minWidth,
    double? maxWidth,
    double? minHeight,
    double? maxHeight,
  }) => OverflowBox(
    key: key,
    alignment: alignment,
    minWidth: minWidth,
    maxWidth: maxWidth,
    minHeight: minHeight,
    maxHeight: maxHeight,
    child: this,
  );

  Widget scrollable({
    Key? key,
    Axis scrollDirection = Axis.vertical,
    bool reverse = false,
    bool? primary,
    ScrollPhysics? physics,
    ScrollController? controller,
    DragStartBehavior dragStartBehavior = DragStartBehavior.start,
    EdgeInsetsGeometry? padding,
  }) => SingleChildScrollView(
    key: key,
    scrollDirection: scrollDirection,
    reverse: reverse,
    primary: primary,
    physics: physics,
    controller: controller,
    dragStartBehavior: dragStartBehavior,
    padding: padding,
    child: this,
  );

  Widget positionedDirectional({
    Key? key,
    double? start,
    double? end,
    double? top,
    double? bottom,
    double? width,
    double? height,
  }) => PositionedDirectional(
    key: key,
    start: start,
    end: end,
    top: top,
    bottom: bottom,
    width: width,
    height: height,
    child: this,
  );

  Semantics semanticsLabel(String label, {Key? key}) =>
      Semantics.fromProperties(
        key: key,
        properties: SemanticsProperties(label: label),
        child: this,
      );

  Widget aspectRatio({Key? key, required double aspectRatio}) =>
      AspectRatio(key: key, aspectRatio: aspectRatio, child: this);

  Widget fractionallySizedBox({
    Key? key,
    AlignmentGeometry alignment = Alignment.center,
    double? widthFactor,
    double? heightFactor,
  }) => FractionallySizedBox(
    key: key,
    alignment: alignment,
    widthFactor: widthFactor,
    heightFactor: heightFactor,
    child: this,
  );

  Widget card({
    Key? key,
    Color? color,
    double? elevation,
    ShapeBorder? shape,
    bool borderOnForeground = true,
    EdgeInsetsGeometry? margin,
    Clip? clipBehavior,
    bool semanticContainer = true,
  }) => Card(
    key: key,
    color: color,
    elevation: elevation,
    shape: shape,
    borderOnForeground: borderOnForeground,
    margin: margin,
    clipBehavior: clipBehavior,
    semanticContainer: semanticContainer,
    child: this,
  );

  Widget limitedBox({
    Key? key,
    double maxWidth = double.infinity,
    double maxHeight = double.infinity,
  }) => LimitedBox(
    key: key,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    child: this,
  );
}

extension TextGapStyle on Text {
  /// styled_widget 的 elevation 阴影公式；exui 的 styled 只能接收现成 shadows。
  ///
  /// [Text.rich] 的 span 树无法由 Text 的 data 构造保留，返回原对象。
  Text textElevation(
    double elevation, {
    double angle = 0.0,
    Color color = const Color(0x33000000),
    double opacityRatio = 1.0,
  }) {
    if (textSpan != null) return this;
    final x = elevation;
    final opacity =
        (math.pow(x, 1 / 16) / math.sqrt(math.pow(x, 2) + 2) + 0.2) *
        opacityRatio;
    final shadow = Shadow(
      color: color.withValues(alpha: opacity),
      blurRadius: elevation,
      offset: Offset(math.sin(angle) * elevation, math.cos(angle) * elevation),
    );
    return Text(
      data ?? '',
      key: key,
      style: (style ?? const TextStyle()).copyWith(shadows: [shadow]),
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

extension ListWidgetGapStyle on List<Widget> {
  Widget toWrap({
    Key? key,
    Axis direction = Axis.horizontal,
    WrapAlignment alignment = WrapAlignment.start,
    double spacing = 0.0,
    WrapAlignment runAlignment = WrapAlignment.start,
    double runSpacing = 0.0,
    WrapCrossAlignment crossAxisAlignment = WrapCrossAlignment.start,
    TextDirection? textDirection,
    VerticalDirection verticalDirection = VerticalDirection.down,
    Clip clipBehavior = Clip.none,
  }) => Wrap(
    key: key,
    direction: direction,
    alignment: alignment,
    spacing: spacing,
    runAlignment: runAlignment,
    runSpacing: runSpacing,
    crossAxisAlignment: crossAxisAlignment,
    textDirection: textDirection,
    verticalDirection: verticalDirection,
    clipBehavior: clipBehavior,
    children: this,
  );
}
