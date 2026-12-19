import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';

// docs/openspec/changes/style-system/design.md
extension StyleAnimation on Widget {
  Widget animate(Duration duration, Curve curve, {Key? key}) =>
      _StyleAnimationScope(
        key: key,
        duration: duration,
        curve: curve,
        child: this,
      );

  Widget animatedPadding(EdgeInsetsGeometry padding, {Key? key}) =>
      _withAnimation(
        (duration, curve) => AnimatedPadding(
          key: key,
          padding: padding,
          duration: duration,
          curve: curve,
          child: this,
        ),
      );

  Widget animatedOpacity(
    double opacity, {
    Key? key,
    bool alwaysIncludeSemantics = false,
  }) => _withAnimation(
    (duration, curve) => AnimatedOpacity(
      key: key,
      opacity: opacity,
      alwaysIncludeSemantics: alwaysIncludeSemantics,
      duration: duration,
      curve: curve,
      child: this,
    ),
  );

  Widget animatedAlignment(
    AlignmentGeometry alignment, {
    Key? key,
    double? widthFactor,
    double? heightFactor,
  }) => _withAnimation(
    (duration, curve) => AnimatedAlign(
      key: key,
      alignment: alignment,
      widthFactor: widthFactor,
      heightFactor: heightFactor,
      duration: duration,
      curve: curve,
      child: this,
    ),
  );

  Widget animatedDecoration(
    Decoration decoration, {
    Key? key,
    DecorationPosition position = DecorationPosition.background,
  }) => _withAnimation(
    (duration, curve) => TweenAnimationBuilder<Decoration>(
      key: key,
      tween: DecorationTween(begin: decoration, end: decoration),
      duration: duration,
      curve: curve,
      child: this,
      builder: (context, value, child) =>
          DecoratedBox(decoration: value, position: position, child: child),
    ),
  );

  Widget animatedConstraints(BoxConstraints constraints, {Key? key}) =>
      _withAnimation(
        (duration, curve) => TweenAnimationBuilder<BoxConstraints>(
          key: key,
          tween: BoxConstraintsTween(begin: constraints, end: constraints),
          duration: duration,
          curve: curve,
          child: this,
          builder: (context, value, child) =>
              ConstrainedBox(constraints: value, child: child),
        ),
      );

  Widget animatedClipRRect({
    Key? key,
    BorderRadiusGeometry borderRadius = BorderRadius.zero,
    CustomClipper<RRect>? clipper,
    Clip clipBehavior = Clip.antiAlias,
  }) => _withAnimation(
    (duration, curve) => TweenAnimationBuilder<BorderRadiusGeometry>(
      key: key,
      tween: _RadiusTween(begin: borderRadius, end: borderRadius),
      duration: duration,
      curve: curve,
      child: this,
      builder: (context, value, child) => ClipRRect(
        borderRadius: value,
        clipper: clipper,
        clipBehavior: clipBehavior,
        child: child,
      ),
    ),
  );

  Widget animatedBackgroundBlur(double sigma, {Key? key}) => _withAnimation(
    (duration, curve) => TweenAnimationBuilder<double>(
      key: key,
      tween: Tween<double>(begin: sigma, end: sigma),
      duration: duration,
      curve: curve,
      child: this,
      builder: (context, value, child) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: value, sigmaY: value),
        child: child,
      ),
    ),
  );

  Widget animatedTransform({
    Key? key,
    required Matrix4 transform,
    Offset? origin,
    AlignmentGeometry? alignment,
    bool transformHitTests = true,
  }) => _withAnimation((duration, curve) {
    final target = Transform(
      transform: transform.clone(),
      origin: origin,
      alignment: alignment,
      transformHitTests: transformHitTests,
      child: this,
    );
    return TweenAnimationBuilder<Transform>(
      key: key,
      tween: _TransformTween(begin: target, end: target),
      duration: duration,
      curve: curve,
      builder: (context, value, child) => value,
    );
  });

  Widget animatedOverflow({
    Key? key,
    AlignmentGeometry alignment = Alignment.center,
    double? minWidth,
    double? maxWidth,
    double? minHeight,
    double? maxHeight,
  }) => _withAnimation((duration, curve) {
    final target = OverflowBox(
      alignment: alignment,
      minWidth: minWidth,
      maxWidth: maxWidth,
      minHeight: minHeight,
      maxHeight: maxHeight,
      child: this,
    );
    return TweenAnimationBuilder<OverflowBox>(
      key: key,
      tween: _OverflowTween(begin: target, end: target),
      duration: duration,
      curve: curve,
      builder: (context, value, child) => value,
    );
  });

  Widget animatedPositioned({
    Key? key,
    double? left,
    double? top,
    double? right,
    double? bottom,
    double? width,
    double? height,
  }) => _withAnimation(
    (duration, curve) => AnimatedPositioned(
      key: key,
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      width: width,
      height: height,
      duration: duration,
      curve: curve,
      child: this,
    ),
  );

  Widget animatedPositionedDirectional({
    Key? key,
    double? start,
    double? top,
    double? end,
    double? bottom,
    double? width,
    double? height,
  }) => _withAnimation(
    (duration, curve) => AnimatedPositionedDirectional(
      key: key,
      start: start,
      top: top,
      end: end,
      bottom: bottom,
      width: width,
      height: height,
      duration: duration,
      curve: curve,
      child: this,
    ),
  );
}

extension TextStyleAnimation on Text {
  Widget animatedText({Key? key}) => _withAnimation(
    (duration, curve) => TweenAnimationBuilder<Text>(
      key: key,
      tween: _TextTween(begin: this, end: this),
      duration: duration,
      curve: curve,
      builder: (context, value, child) => value,
    ),
  );
}

extension IconStyleAnimation on Icon {
  Widget animatedIcon({Key? key}) => _withAnimation(
    (duration, curve) => TweenAnimationBuilder<Icon>(
      key: key,
      tween: _IconTween(begin: this, end: this),
      duration: duration,
      curve: curve,
      builder: (context, value, child) => value,
    ),
  );
}

Widget _withAnimation(
  Widget Function(Duration duration, Curve curve) builder,
) => Builder(
  builder: (context) {
    final settings = context
        .dependOnInheritedWidgetOfExactType<_StyleAnimationScope>();
    if (settings == null) {
      throw FlutterError(
        'Call animate(duration, curve) around animated style methods.',
      );
    }
    return builder(settings.duration, settings.curve);
  },
);

class _StyleAnimationScope extends InheritedWidget {
  const _StyleAnimationScope({
    super.key,
    required this.duration,
    required this.curve,
    required super.child,
  });
  final Duration duration;
  final Curve curve;

  @override
  bool updateShouldNotify(_StyleAnimationScope oldWidget) =>
      duration != oldWidget.duration || curve != oldWidget.curve;
}

class _TransformTween extends Tween<Transform> {
  _TransformTween({
    required Transform super.begin,
    required Transform super.end,
  });

  @override
  Transform transform(double t) => lerp(t);

  @override
  Transform lerp(double t) => Transform(
    transform: Matrix4Tween(
      begin: begin!.transform,
      end: end!.transform,
    ).lerp(t),
    origin: begin!.origin == null
        ? end!.origin
        : Offset.lerp(begin!.origin, end!.origin, t),
    alignment: begin!.alignment == null
        ? end!.alignment
        : AlignmentGeometry.lerp(begin!.alignment, end!.alignment, t),
    transformHitTests: end!.transformHitTests,
    child: end!.child,
  );
}

class _OverflowTween extends Tween<OverflowBox> {
  _OverflowTween({
    required OverflowBox super.begin,
    required OverflowBox super.end,
  });

  @override
  OverflowBox transform(double t) => lerp(t);

  @override
  OverflowBox lerp(double t) => OverflowBox(
    alignment: AlignmentGeometry.lerp(begin!.alignment, end!.alignment, t)!,
    minWidth: end!.minWidth == null
        ? null
        : lerpDouble(begin!.minWidth ?? end!.minWidth, end!.minWidth, t),
    maxWidth: end!.maxWidth == null
        ? null
        : lerpDouble(begin!.maxWidth ?? end!.maxWidth, end!.maxWidth, t),
    minHeight: end!.minHeight == null
        ? null
        : lerpDouble(begin!.minHeight ?? end!.minHeight, end!.minHeight, t),
    maxHeight: end!.maxHeight == null
        ? null
        : lerpDouble(begin!.maxHeight ?? end!.maxHeight, end!.maxHeight, t),
    child: end!.child,
  );
}

class _TextTween extends Tween<Text> {
  _TextTween({required Text super.begin, required Text super.end});

  @override
  Text transform(double t) => lerp(t);

  @override
  Text lerp(double t) {
    if (t == 1) return end!;
    final value = end!.withStyle(
      TextStyle.lerp(
        (begin!.style ?? const TextStyle()).copyWith(
          inherit: end!.style?.inherit ?? true,
        ),
        end!.style ?? const TextStyle(),
        t,
      )!,
    );
    final lines = end!.maxLines;
    final startScaler =
        begin!.textScaler ??
        (begin!.textScaleFactor == null
            ? null
            : TextScaler.linear(begin!.textScaleFactor!));
    final endScaler =
        end!.textScaler ??
        (end!.textScaleFactor == null
            ? null
            : TextScaler.linear(end!.textScaleFactor!));
    var result = value;
    if (lines != null && begin!.maxLines != null) {
      result = result.withMaxLines(
        lerpDouble(begin!.maxLines, lines, t)!.round(),
      );
    }
    if (startScaler != null && endScaler != null) {
      result = result.withTextScaler(
        _InterpolatedTextScaler(startScaler, endScaler, t),
      );
    }
    return result;
  }
}

class _IconTween extends Tween<Icon> {
  _IconTween({required Icon super.begin, required Icon super.end});

  @override
  Icon transform(double t) => lerp(t);

  @override
  Icon lerp(double t) {
    if (t == 1) return end!;
    var result = end!;
    final color = end!.color == null
        ? null
        : Color.lerp(begin!.color ?? end!.color, end!.color, t);
    final size = end!.size == null
        ? null
        : lerpDouble(begin!.size ?? end!.size, end!.size, t);
    if (color != null) result = result.withColor(color);
    if (size != null) result = result.withSize(size);
    return result;
  }
}

class _RadiusTween extends Tween<BorderRadiusGeometry> {
  _RadiusTween({
    required BorderRadiusGeometry super.begin,
    required BorderRadiusGeometry super.end,
  });
  @override
  BorderRadiusGeometry lerp(double t) =>
      BorderRadiusGeometry.lerp(begin, end, t)!;
}

class _InterpolatedTextScaler extends TextScaler {
  const _InterpolatedTextScaler(this.begin, this.end, this.t);
  final TextScaler begin;
  final TextScaler end;
  final double t;

  @override
  double scale(double fontSize) =>
      lerpDouble(begin.scale(fontSize), end.scale(fontSize), t)!;

  @override
  double get textScaleFactor =>
      lerpDouble(begin.textScaleFactor, end.textScaleFactor, t)!;
}
