import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/sheet_recede.dart';

// 窗口宽高比到窄屏的判定由上层注入，themes 不直接引用 ui/common。 见 docs/architecture.md$2.5
typedef PageTransitionNarrowResolver = bool Function(Size size);

typedef PageTransitionFlipPose = ({
  double angle,
  bool visible,
  Alignment alignment,
});

@visibleForTesting
PageTransitionFlipPose pageTransitionFlipPose({
  required bool incoming,
  required PageTransitionDirection direction,
  required double progress,
}) {
  final t = progress.clamp(0.0, 1.0).toDouble();
  final sign = direction == PageTransitionDirection.up ? -1.0 : 1.0;

  if (incoming) {
    final visible = t >= 0.5;
    return (
      angle: visible ? sign * (1 - t) * math.pi : sign * math.pi / 2,
      visible: visible,
      alignment: Alignment.center,
    );
  }
  final visible = t <= 0.5;
  return (
    angle: visible ? -sign * t * math.pi : -sign * math.pi / 2,
    visible: visible,
    alignment: Alignment.center,
  );
}

// 共享轴在窄屏横向，其余布局纵向；方向由页面切换方向决定。 见 docs/openspec/changes/skeleton/design.md$5
@visibleForTesting
Axis pageTransitionSharedAxis(
  Size size,
  PageTransitionNarrowResolver narrowResolver,
) => narrowResolver(size) ? Axis.horizontal : Axis.vertical;

Axis _sharedAxisFor(
  BuildContext context,
  PageTransitionNarrowResolver narrowResolver,
) => pageTransitionSharedAxis(MediaQuery.sizeOf(context), narrowResolver);

class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder({
    this.style = PageTransitionStyle.none,
    this.directions,
    this.narrowResolver,
    Duration duration = AppMotion.page,
  }) : assert(
         style != PageTransitionStyle.sharedAxis || narrowResolver != null,
         'shared axis page transitions require a narrow layout resolver',
       ),
       transitionDuration = style == PageTransitionStyle.none
           ? Duration.zero
           : duration;

  const AppPageTransitionsBuilder.instant()
    : style = PageTransitionStyle.none,
      directions = null,
      narrowResolver = null,
      transitionDuration = Duration.zero;

  final PageTransitionStyle style;
  final PageTransitionDirections? directions;
  final PageTransitionNarrowResolver? narrowResolver;
  @override
  final Duration transitionDuration;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  bool get _instant => transitionDuration == Duration.zero;

  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    if (_instant) return null;
    return (context, animation, secondaryAnimation, allowSnapshotting, child) {
      final page = child ?? const SizedBox.shrink();
      return switch (style) {
        PageTransitionStyle.none => page,
        PageTransitionStyle.flip => _FlipMotion(
          animation: secondaryAnimation,
          directions: directions,
          incoming: false,
          child: page,
        ),
        PageTransitionStyle.fadeThrough => _FadeThroughTransition(
          animation: kAlwaysCompleteAnimation,
          secondaryAnimation: secondaryAnimation,
          child: page,
        ),
        PageTransitionStyle.sharedAxis => _SharedAxisTransition(
          animation: kAlwaysCompleteAnimation,
          secondaryAnimation: secondaryAnimation,
          directions: directions,
          narrowResolver: narrowResolver!,
          child: page,
        ),
      };
    };
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_instant) return SheetRecedePage(child: child);

    final Widget motion = switch (style) {
      PageTransitionStyle.none => child,
      PageTransitionStyle.flip => _FlipMotion(
        animation: secondaryAnimation,
        directions: directions,
        incoming: false,
        child: _FlipMotion(
          animation: animation,
          directions: directions,
          incoming: true,
          child: child,
        ),
      ),
      PageTransitionStyle.fadeThrough => _FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      ),
      PageTransitionStyle.sharedAxis => _SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        directions: directions,
        narrowResolver: narrowResolver!,
        child: child,
      ),
    };

    return SheetRecedePage(
      child: _ReplaceCompletion(
        animation: animation,
        directions: directions,
        child: motion,
      ),
    );
  }
}

// auto_route 的页面过渡读取 material_ui 主题,这里把同一套页面切换器挂到它的 Navigator 上。 见 docs/openspec/changes/skeleton/design.md$5
class AppPageTransitionsTheme extends StatelessWidget {
  const AppPageTransitionsTheme({
    super.key,
    required this.style,
    required this.directions,
    required this.narrowResolver,
    required this.instant,
    required this.child,
  });

  final PageTransitionStyle style;
  final PageTransitionDirections? directions;
  final PageTransitionNarrowResolver narrowResolver;
  final bool instant;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = instant
        ? const AppPageTransitionsBuilder.instant()
        : AppPageTransitionsBuilder(
            style: style,
            directions: directions,
            narrowResolver: narrowResolver,
          );
    return material_ui.Theme(
      data: material_ui.ThemeData(
        brightness: theme.brightness,
        platform: theme.platform,
        pageTransitionsTheme: material_ui.PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values) platform: pages,
          },
        ),
      ),
      child: child,
    );
  }
}

class _ReplaceCompletion extends StatefulWidget {
  const _ReplaceCompletion({
    required this.animation,
    required this.directions,
    required this.child,
  });

  final Animation<double> animation;
  final PageTransitionDirections? directions;
  final Widget child;

  @override
  State<_ReplaceCompletion> createState() => _ReplaceCompletionState();
}

class _ReplaceCompletionState extends State<_ReplaceCompletion> {
  int? _marker;

  @override
  void initState() {
    super.initState();
    _marker = widget.directions?.activeId;
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    final marker = _marker;
    if (status != AnimationStatus.completed || marker == null) return;
    _marker = null;
    widget.directions?.complete(marker);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _FlipMotion extends StatefulWidget {
  const _FlipMotion({
    required this.animation,
    required this.directions,
    required this.incoming,
    required this.child,
  });

  final Animation<double> animation;
  final PageTransitionDirections? directions;
  final bool incoming;
  final Widget child;

  @override
  State<_FlipMotion> createState() => _FlipMotionState();
}

class _FlipMotionState extends State<_FlipMotion> {
  late final CurvedAnimation _curve;
  late PageTransitionDirection _direction;

  @override
  void initState() {
    super.initState();
    _curve = CurvedAnimation(
      parent: widget.animation,
      curve: AppMotion.std,
      reverseCurve: AppMotion.std.flipped,
    );
    _direction = _directionNow();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    _curve.dispose();
    super.dispose();
  }

  PageTransitionDirection _directionNow() =>
      widget.animation.status == AnimationStatus.reverse
      ? PageTransitionDirection.up
      : PageTransitionDirection.down;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.forward) {
      _direction = PageTransitionDirection.down;
    } else if (status == AnimationStatus.reverse) {
      _direction = PageTransitionDirection.up;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final directions = widget.directions;
        if (directions != null && directions.isActive) {
          _direction = directions.value;
        }
        final pose = pageTransitionFlipPose(
          incoming: widget.incoming,
          direction: _direction,
          progress: _curve.value,
        );
        if (!pose.visible) {
          return IgnorePointer(
            child: ExcludeSemantics(child: Opacity(opacity: 0, child: child!)),
          );
        }

        final angle = pose.angle;
        if (angle.abs() < 1e-6) return child!;

        final shade = math.sin(angle.abs()) * (dark ? 0.22 : 0.08);
        Widget face = child!;
        if (shade > 0.001) {
          face = Stack(
            fit: StackFit.passthrough,
            children: [
              face,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: shade),
                  ),
                ),
              ),
            ],
          );
        }
        face = Transform(
          alignment: pose.alignment,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateX(angle),
          child: face,
        );
        return ClipRect(child: face);
      },
    );
  }
}

class _FadeThroughTransition extends StatelessWidget {
  const _FadeThroughTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _ZoomedFadeInFadeOut(
      animation: animation,
      child: _ZoomedFadeInFadeOut(
        animation: ReverseAnimation(secondaryAnimation),
        child: child,
      ),
    );
  }
}

class _ZoomedFadeInFadeOut extends StatelessWidget {
  const _ZoomedFadeInFadeOut({required this.animation, this.child});

  final Animation<double> animation;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DualTransitionBuilder(
      animation: animation,
      forwardBuilder: (context, animation, child) =>
          _ZoomedFadeIn(animation: animation, child: child),
      reverseBuilder: (context, animation, child) =>
          _FadeOut(animation: animation, child: child),
      child: child,
    );
  }
}

class _ZoomedFadeIn extends StatelessWidget {
  const _ZoomedFadeIn({required this.animation, this.child});

  final Animation<double> animation;
  final Widget? child;

  static final CurveTween _inCurve = CurveTween(
    curve: const Cubic(0.0, 0.0, 0.2, 1.0),
  );
  static final TweenSequence<double> _scaleIn = TweenSequence<double>([
    TweenSequenceItem<double>(
      tween: ConstantTween<double>(0.92),
      weight: 6 / 20,
    ),
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 0.92, end: 1.0).chain(_inCurve),
      weight: 14 / 20,
    ),
  ]);
  static final TweenSequence<double> _fadeInOpacity = TweenSequence<double>([
    TweenSequenceItem<double>(
      tween: ConstantTween<double>(0.0),
      weight: 6 / 20,
    ),
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0).chain(_inCurve),
      weight: 14 / 20,
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeInOpacity.animate(animation),
      child: ScaleTransition(scale: _scaleIn.animate(animation), child: child),
    );
  }
}

class _FadeOut extends StatelessWidget {
  const _FadeOut({required this.animation, this.child});

  final Animation<double> animation;
  final Widget? child;

  static final CurveTween _outCurve = CurveTween(
    curve: const Cubic(0.4, 0.0, 1.0, 1.0),
  );
  static final TweenSequence<double> _fadeOutOpacity = TweenSequence<double>([
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.0, end: 0.0).chain(_outCurve),
      weight: 6 / 20,
    ),
    TweenSequenceItem<double>(
      tween: ConstantTween<double>(0.0),
      weight: 14 / 20,
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeOutOpacity.animate(animation),
      child: child,
    );
  }
}

class _SharedAxisTransition extends StatefulWidget {
  const _SharedAxisTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.directions,
    required this.narrowResolver,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final PageTransitionDirections? directions;
  final PageTransitionNarrowResolver narrowResolver;
  final Widget child;

  @override
  State<_SharedAxisTransition> createState() => _SharedAxisTransitionState();
}

class _SharedAxisTransitionState extends State<_SharedAxisTransition> {
  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
    widget.secondaryAnimation.addStatusListener(_onStatus);
    widget.directions?.addListener(_onDirection);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    widget.secondaryAnimation.removeStatusListener(_onStatus);
    widget.directions?.removeListener(_onDirection);
    super.dispose();
  }

  void _onStatus(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  void _onDirection() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final axis = _sharedAxisFor(context, widget.narrowResolver);
    final primarySign = _directionSign(widget.animation, widget.directions);
    final secondarySign = _directionSign(
      widget.secondaryAnimation,
      widget.directions,
    );

    return ClipRect(
      child: DualTransitionBuilder(
        animation: widget.animation,
        forwardBuilder: (context, animation, child) => _SharedAxisEnter(
          animation: animation,
          axis: axis,
          sign: primarySign,
          child: child,
        ),
        reverseBuilder: (context, animation, child) => _SharedAxisExit(
          animation: animation,
          axis: axis,
          sign: primarySign,
          child: child,
        ),
        child: DualTransitionBuilder(
          animation: ReverseAnimation(widget.secondaryAnimation),
          forwardBuilder: (context, animation, child) => _SharedAxisEnter(
            animation: animation,
            axis: axis,
            sign: secondarySign,
            child: child,
          ),
          reverseBuilder: (context, animation, child) => _SharedAxisExit(
            animation: animation,
            axis: axis,
            sign: secondarySign,
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

double _directionSign(
  Animation<double> animation,
  PageTransitionDirections? directions,
) {
  final direction = directions != null && directions.isActive
      ? directions.value
      : animation.status == AnimationStatus.reverse
      ? PageTransitionDirection.up
      : PageTransitionDirection.down;
  return direction == PageTransitionDirection.up ? -1.0 : 1.0;
}

class _SharedAxisEnter extends StatelessWidget {
  const _SharedAxisEnter({
    required this.animation,
    required this.axis,
    required this.sign,
    this.child,
  });

  final Animation<double> animation;
  final Axis axis;
  final double sign;
  final Widget? child;

  static final Animatable<double> _fadeInTransition = CurveTween(
    curve: Easing.legacyDecelerate,
  ).chain(CurveTween(curve: const Interval(0.3, 1.0)));

  @override
  Widget build(BuildContext context) {
    final begin = axis == Axis.horizontal
        ? Offset(sign * 30, 0)
        : Offset(0, sign * 30);
    final slide = Tween<Offset>(
      begin: begin,
      end: Offset.zero,
    ).chain(CurveTween(curve: Easing.legacy));

    return FadeTransition(
      opacity: _fadeInTransition.animate(animation),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: slide.evaluate(animation),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

class _SharedAxisExit extends StatelessWidget {
  const _SharedAxisExit({
    required this.animation,
    required this.axis,
    required this.sign,
    this.child,
  });

  final Animation<double> animation;
  final Axis axis;
  final double sign;
  final Widget? child;

  static final Animatable<double> _fadeOutTransition = _FlippedCurveTween(
    curve: Easing.legacyAccelerate,
  ).chain(CurveTween(curve: const Interval(0.0, 0.3)));

  @override
  Widget build(BuildContext context) {
    final end = axis == Axis.horizontal
        ? Offset(-sign * 30, 0)
        : Offset(0, -sign * 30);
    final slide = Tween<Offset>(
      begin: Offset.zero,
      end: end,
    ).chain(CurveTween(curve: Easing.legacy));

    return FadeTransition(
      opacity: _fadeOutTransition.animate(animation),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: slide.evaluate(animation),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

class _FlippedCurveTween extends CurveTween {
  _FlippedCurveTween({required super.curve});

  @override
  double transform(double t) => 1.0 - super.transform(t);
}
