import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:exui/exui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:oasx/ui/common/style/style_animation.dart';

extension WidgetGapStyle on Widget {
  GestureDetector gestures({
    Key? key,
    ValueChanged<bool>? onTapChange,
    // Tap gestures。 见 docs/openspec/changes/style-system/design.md
    GestureTapDownCallback? onTapDown,
    GestureTapUpCallback? onTapUp,
    GestureTapMoveCallback? onTapMove,
    GestureTapCancelCallback? onTapCancel,
    GestureTapCallback? onTap,

    // Secondary tap gestures。 见 docs/openspec/changes/style-system/design.md
    GestureTapDownCallback? onSecondaryTapDown,
    GestureTapUpCallback? onSecondaryTapUp,
    GestureTapCancelCallback? onSecondaryTapCancel,
    GestureTapCallback? onSecondaryTap,

    // Tertiary tap gestures。 见 docs/openspec/changes/style-system/design.md
    GestureTapDownCallback? onTertiaryTapDown,
    GestureTapUpCallback? onTertiaryTapUp,
    GestureTapCancelCallback? onTertiaryTapCancel,

    // Double tap gestures。 见 docs/openspec/changes/style-system/design.md
    GestureTapDownCallback? onDoubleTapDown,
    GestureTapCallback? onDoubleTap,
    GestureTapCancelCallback? onDoubleTapCancel,

    // Long press gestures。 见 docs/openspec/changes/style-system/design.md
    GestureLongPressDownCallback? onLongPressDown,
    GestureLongPressCancelCallback? onLongPressCancel,
    GestureLongPressCallback? onLongPress,
    GestureLongPressStartCallback? onLongPressStart,
    GestureLongPressMoveUpdateCallback? onLongPressMoveUpdate,
    GestureLongPressUpCallback? onLongPressUp,
    GestureLongPressEndCallback? onLongPressEnd,

    // Secondary long press gestures。 见 docs/openspec/changes/style-system/design.md
    GestureLongPressDownCallback? onSecondaryLongPressDown,
    GestureLongPressCancelCallback? onSecondaryLongPressCancel,
    GestureLongPressCallback? onSecondaryLongPress,
    GestureLongPressStartCallback? onSecondaryLongPressStart,
    GestureLongPressMoveUpdateCallback? onSecondaryLongPressMoveUpdate,
    GestureLongPressUpCallback? onSecondaryLongPressUp,
    GestureLongPressEndCallback? onSecondaryLongPressEnd,

    // Tertiary long press gestures。 见 docs/openspec/changes/style-system/design.md
    GestureLongPressDownCallback? onTertiaryLongPressDown,
    GestureLongPressCancelCallback? onTertiaryLongPressCancel,
    GestureLongPressCallback? onTertiaryLongPress,
    GestureLongPressStartCallback? onTertiaryLongPressStart,
    GestureLongPressMoveUpdateCallback? onTertiaryLongPressMoveUpdate,
    GestureLongPressUpCallback? onTertiaryLongPressUp,
    GestureLongPressEndCallback? onTertiaryLongPressEnd,

    // Vertical drag gestures。 见 docs/openspec/changes/style-system/design.md
    GestureDragDownCallback? onVerticalDragDown,
    GestureDragStartCallback? onVerticalDragStart,
    GestureDragUpdateCallback? onVerticalDragUpdate,
    GestureDragEndCallback? onVerticalDragEnd,
    GestureDragCancelCallback? onVerticalDragCancel,

    // Horizontal drag gestures。 见 docs/openspec/changes/style-system/design.md
    GestureDragDownCallback? onHorizontalDragDown,
    GestureDragStartCallback? onHorizontalDragStart,
    GestureDragUpdateCallback? onHorizontalDragUpdate,
    GestureDragEndCallback? onHorizontalDragEnd,
    GestureDragCancelCallback? onHorizontalDragCancel,

    // Pan gestures。 见 docs/openspec/changes/style-system/design.md
    GestureDragDownCallback? onPanDown,
    GestureDragStartCallback? onPanStart,
    GestureDragUpdateCallback? onPanUpdate,
    GestureDragEndCallback? onPanEnd,
    GestureDragCancelCallback? onPanCancel,

    // Scale gestures。 见 docs/openspec/changes/style-system/design.md
    GestureScaleStartCallback? onScaleStart,
    GestureScaleUpdateCallback? onScaleUpdate,
    GestureScaleEndCallback? onScaleEnd,

    // Force press gestures。 见 docs/openspec/changes/style-system/design.md
    GestureForcePressStartCallback? onForcePressStart,
    GestureForcePressPeakCallback? onForcePressPeak,
    GestureForcePressUpdateCallback? onForcePressUpdate,
    GestureForcePressEndCallback? onForcePressEnd,

    // Behavior and settings。 见 docs/openspec/changes/style-system/design.md
    HitTestBehavior? behavior,
    bool excludeFromSemantics = false,
    DragStartBehavior dragStartBehavior = DragStartBehavior.start,
    bool trackpadScrollCausesScale = false,
    Offset trackpadScrollToScaleFactor = kDefaultTrackpadScrollToScaleFactor,
    Set<PointerDeviceKind>? supportedDevices,
  }) => gestureDetector(
    key: key,
    onTapDown: onTapChange == null
        ? onTapDown
        : (details) {
            onTapDown?.call(details);
            onTapChange(true);
          },
    onTapUp: onTapUp,
    onTapMove: onTapMove,
    onTapCancel: onTapChange == null
        ? onTapCancel
        : () {
            onTapCancel?.call();
            onTapChange(false);
          },
    onTap: onTapChange == null
        ? onTap
        : () {
            onTap?.call();
            onTapChange(false);
          },
    onSecondaryTapDown: onSecondaryTapDown,
    onSecondaryTapUp: onSecondaryTapUp,
    onSecondaryTapCancel: onSecondaryTapCancel,
    onSecondaryTap: onSecondaryTap,
    onTertiaryTapDown: onTertiaryTapDown,
    onTertiaryTapUp: onTertiaryTapUp,
    onTertiaryTapCancel: onTertiaryTapCancel,
    onDoubleTapDown: onDoubleTapDown,
    onDoubleTap: onDoubleTap,
    onDoubleTapCancel: onDoubleTapCancel,
    onLongPressDown: onLongPressDown,
    onLongPressCancel: onLongPressCancel,
    onLongPress: onLongPress,
    onLongPressStart: onLongPressStart,
    onLongPressMoveUpdate: onLongPressMoveUpdate,
    onLongPressUp: onLongPressUp,
    onLongPressEnd: onLongPressEnd,
    onSecondaryLongPressDown: onSecondaryLongPressDown,
    onSecondaryLongPressCancel: onSecondaryLongPressCancel,
    onSecondaryLongPress: onSecondaryLongPress,
    onSecondaryLongPressStart: onSecondaryLongPressStart,
    onSecondaryLongPressMoveUpdate: onSecondaryLongPressMoveUpdate,
    onSecondaryLongPressUp: onSecondaryLongPressUp,
    onSecondaryLongPressEnd: onSecondaryLongPressEnd,
    onTertiaryLongPressDown: onTertiaryLongPressDown,
    onTertiaryLongPressCancel: onTertiaryLongPressCancel,
    onTertiaryLongPress: onTertiaryLongPress,
    onTertiaryLongPressStart: onTertiaryLongPressStart,
    onTertiaryLongPressMoveUpdate: onTertiaryLongPressMoveUpdate,
    onTertiaryLongPressUp: onTertiaryLongPressUp,
    onTertiaryLongPressEnd: onTertiaryLongPressEnd,
    onVerticalDragDown: onVerticalDragDown,
    onVerticalDragStart: onVerticalDragStart,
    onVerticalDragUpdate: onVerticalDragUpdate,
    onVerticalDragEnd: onVerticalDragEnd,
    onVerticalDragCancel: onVerticalDragCancel,
    onHorizontalDragDown: onHorizontalDragDown,
    onHorizontalDragStart: onHorizontalDragStart,
    onHorizontalDragUpdate: onHorizontalDragUpdate,
    onHorizontalDragEnd: onHorizontalDragEnd,
    onHorizontalDragCancel: onHorizontalDragCancel,
    onPanDown: onPanDown,
    onPanStart: onPanStart,
    onPanUpdate: onPanUpdate,
    onPanEnd: onPanEnd,
    onPanCancel: onPanCancel,
    onScaleStart: onScaleStart,
    onScaleUpdate: onScaleUpdate,
    onScaleEnd: onScaleEnd,
    onForcePressStart: onForcePressStart,
    onForcePressPeak: onForcePressPeak,
    onForcePressUpdate: onForcePressUpdate,
    onForcePressEnd: onForcePressEnd,
    behavior: behavior,
    excludeFromSemantics: excludeFromSemantics,
    dragStartBehavior: dragStartBehavior,
    trackpadScrollCausesScale: trackpadScrollCausesScale,
    trackpadScrollToScaleFactor: trackpadScrollToScaleFactor,
    supportedDevices: supportedDevices,
  );

  // styled_widget 的 `parent`：把当前 widget 交给一个父级构造器。 见 docs/openspec/changes/style-system/design.md
  Widget parent(Widget Function({required Widget child}) parent) =>
      parent(child: this);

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
    bool animate = false,
  }) {
    final offset = elevation / 2;
    final colorOffset = (40 * curve).toInt();
    int adjust(int channel) => (channel + colorOffset).clamp(0, 255);
    final base = [
      (backgroundColor.r * 255).round(),
      (backgroundColor.g * 255).round(),
      (backgroundColor.b * 255).round(),
    ];
    final decoration = BoxDecoration(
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
    );
    return animate
        ? animatedDecoration(decoration, key: key)
        : decoratedBox(key: key, decoration: decoration);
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
    FilterQuality? filterQuality,
    Offset? origin,
    AlignmentGeometry? alignment,
    bool transformHitTests = true,
  }) => Transform(
    key: key,
    transform: transform,
    filterQuality: filterQuality,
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
    Color? shadowColor,
    Color? surfaceTintColor,
    double? elevation,
    ShapeBorder? shape,
    bool borderOnForeground = true,
    EdgeInsetsGeometry? margin,
    Clip? clipBehavior,
    bool semanticContainer = true,
  }) => Card(
    key: key,
    color: color,
    shadowColor: shadowColor,
    surfaceTintColor: surfaceTintColor,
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
  Text textElevation(
    double elevation, {
    double angle = 0.0,
    Color color = const Color(0x33000000),
    double opacityRatio = 1.0,
  }) {
    return textStyle(
      (style ?? const TextStyle()).copyWith(
        shadows: [_textElevationShadow(elevation, angle, color, opacityRatio)],
      ),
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

Shadow _textElevationShadow(
  double elevation,
  double angle,
  Color color,
  double opacityRatio,
) => Shadow(
  color: color.withValues(
    alpha:
        (math.pow(elevation, 1 / 16) / math.sqrt(math.pow(elevation, 2) + 2) +
            0.2) *
        opacityRatio,
  ),
  blurRadius: elevation,
  offset: Offset(math.sin(angle) * elevation, math.cos(angle) * elevation),
);

extension TextSpanGapStyle on TextSpan {
  TextSpan textStyle(TextStyle value) => TextSpan(
    text: text,
    children: children,
    style: (style ?? const TextStyle())
        .merge(value.copyWith(inherit: true))
        .copyWith(inherit: value.inherit),
    recognizer: recognizer,
    mouseCursor: mouseCursor,
    onEnter: onEnter,
    onExit: onExit,
    semanticsLabel: semanticsLabel,
    semanticsIdentifier: semanticsIdentifier,
    locale: locale,
    spellOut: spellOut,
  );

  TextSpan _styled(TextStyle value) =>
      textStyle(value.copyWith(inherit: style?.inherit ?? true));

  TextSpan bold() => fontWeight(FontWeight.bold);
  TextSpan italic() => _styled(const TextStyle(fontStyle: FontStyle.italic));
  TextSpan fontWeight(FontWeight? value) =>
      _styled(TextStyle(fontWeight: value));
  TextSpan fontSize(double? value) => _styled(TextStyle(fontSize: value));
  TextSpan fontFamily(String? value) => _styled(TextStyle(fontFamily: value));
  TextSpan letterSpacing(double? value) =>
      _styled(TextStyle(letterSpacing: value));
  TextSpan wordSpacing(double? value) => _styled(TextStyle(wordSpacing: value));
  TextSpan textColor(Color? value) => _styled(TextStyle(color: value));
  TextSpan textBaseline(TextBaseline? value) =>
      _styled(TextStyle(textBaseline: value));
  TextSpan textShadow({
    Color color = const Color(0x33000000),
    double blurRadius = 0,
    Offset offset = Offset.zero,
  }) => _styled(
    TextStyle(
      shadows: [Shadow(color: color, blurRadius: blurRadius, offset: offset)],
    ),
  );
  TextSpan textElevation(
    double elevation, {
    double angle = 0,
    Color color = const Color(0x33000000),
    double opacityRatio = 1,
  }) => _styled(
    TextStyle(
      shadows: [_textElevationShadow(elevation, angle, color, opacityRatio)],
    ),
  );
}
