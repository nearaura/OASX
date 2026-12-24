import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/sheet_recede.dart';

typedef PageTransitionPose = ({
  double angle,
  bool visible,
  Alignment alignment,
});

@visibleForTesting
PageTransitionPose pageTransitionPose({
  required PageTransitionStyle style,
  required bool incoming,
  required PageTransitionDirection direction,
  required double progress,
}) {
  final t = progress.clamp(0.0, 1.0).toDouble();
  final sign = direction == PageTransitionDirection.up ? -1.0 : 1.0;

  switch (style) {
    case PageTransitionStyle.none:
      return (angle: 0.0, visible: true, alignment: Alignment.center);
    case PageTransitionStyle.pageTurn:
      if (!incoming) {
        return (angle: 0.0, visible: true, alignment: Alignment.center);
      }
      return (
        angle: sign * (1 - t) * math.pi / 2,
        visible: true,
        alignment: sign > 0 ? Alignment.bottomCenter : Alignment.topCenter,
      );
    case PageTransitionStyle.flip:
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
    case PageTransitionStyle.cube:
      return (
        angle: incoming
            ? sign * (1 - t) * math.pi / 2
            : -sign * t * math.pi / 2,
        visible: true,
        alignment: Alignment.center,
      );
  }
}

class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder({
    this.style = PageTransitionStyle.none,
    this.directions,
    Duration duration = AppMotion.page,
  }) : transitionDuration = style == PageTransitionStyle.none
           ? Duration.zero
           : duration;

  const AppPageTransitionsBuilder.instant()
    : style = PageTransitionStyle.none,
      directions = null,
      transitionDuration = Duration.zero;

  final PageTransitionStyle style;
  final PageTransitionDirections? directions;
  @override
  final Duration transitionDuration;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  bool get _instant => transitionDuration == Duration.zero;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => _instant
      ? null
      : (context, animation, secondaryAnimation, allowSnapshotting, child) =>
            _PageMotion(
              animation: secondaryAnimation,
              style: style,
              directions: directions,
              incoming: false,
              child: child ?? const SizedBox.shrink(),
            );

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_instant) return SheetRecedePage(child: child);

    return SheetRecedePage(
      child: _PageMotion(
        animation: secondaryAnimation,
        style: style,
        directions: directions,
        incoming: false,
        child: _PageMotion(
          animation: animation,
          style: style,
          directions: directions,
          incoming: true,
          child: child,
        ),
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
    required this.instant,
    required this.child,
  });

  final PageTransitionStyle style;
  final PageTransitionDirections? directions;
  final bool instant;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = instant
        ? const AppPageTransitionsBuilder.instant()
        : AppPageTransitionsBuilder(style: style, directions: directions);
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

class _PageMotion extends StatefulWidget {
  const _PageMotion({
    required this.animation,
    required this.style,
    required this.directions,
    required this.incoming,
    required this.child,
  });

  final Animation<double> animation;
  final PageTransitionStyle style;
  final PageTransitionDirections? directions;
  final bool incoming;
  final Widget child;

  @override
  State<_PageMotion> createState() => _PageMotionState();
}

class _PageMotionState extends State<_PageMotion> {
  late final CurvedAnimation _curve;
  late PageTransitionDirection _direction;
  int? _marker;

  @override
  void initState() {
    super.initState();
    _curve = CurvedAnimation(
      parent: widget.animation,
      curve: AppMotion.std,
      reverseCurve: AppMotion.std.flipped,
    );
    _direction = _directionNow();
    if (widget.incoming) {
      _marker = widget.directions?.activeId;
    }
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
    } else if (status == AnimationStatus.completed && widget.incoming) {
      final marker = _marker;
      if (marker != null) widget.directions?.complete(marker);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.incoming && widget.style == PageTransitionStyle.pageTurn) {
      return widget.child;
    }

    final dark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final directions = widget.directions;
        if (directions != null && directions.isActive) {
          _direction = directions.value;
        }
        final pose = pageTransitionPose(
          style: widget.style,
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
