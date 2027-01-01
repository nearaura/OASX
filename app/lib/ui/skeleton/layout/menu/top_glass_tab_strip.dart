// 改自 liquid_glass_widgets 1.31.0 的 BottomBarTabItem、TabIndicator 和拖动逻辑（MIT） 见 docs/openspec/changes/style-sidebar-appbar/design.md
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:liquid_glass_widgets/theme/glass_theme_helpers.dart';
import 'package:liquid_glass_widgets/utils/draggable_indicator_physics.dart';
import 'package:liquid_glass_widgets/utils/indicator_jelly.dart'
    show IndicatorJellyBuilder;
import 'package:liquid_glass_widgets/widgets/shared/glass_focus_region.dart';
import 'package:oasx/ui/skeleton/layout/glass_capsule.dart';
import 'package:oasx/ui/skeleton/layout/menu/top_lens_content_warp.dart';

class TopGlassTabStrip extends StatefulWidget {
  const TopGlassTabStrip({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    super.key,
    this.flushLeading = false,
  });

  final bool flushLeading;
  final List<GlassTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  @override
  State<TopGlassTabStrip> createState() => _TopGlassTabStripState();
}

const _sideInset = OasxGlassCapsule.topHorizontalPadding;
const _indicatorPadding = EdgeInsets.symmetric(vertical: 4);
const _labelSize = 11.0;
const _tabInset = OasxGlassCapsule.topTabInset;
const _radius = GlassDefaults.capsuleRadius;
const _height = OasxGlassCapsule.topBarHeight;
const _horizontalLensBleed = 24.0;
const _lensEdgeClearance = 1.0;

final _pressSpring = GlassSpring.snappy(
  duration: const Duration(milliseconds: 320),
  extraBounce: 0.22,
);
final _releaseSpring = GlassSpring.bouncy(
  duration: const Duration(milliseconds: 360),
  extraBounce: 0.10,
);
final _trackingSpring = GlassSpring.smooth(
  duration: const Duration(milliseconds: 150),
);

TextStyle _labelStyle(BuildContext context, bool selected) =>
    DefaultTextStyle.of(context).style.copyWith(
      fontSize: _labelSize,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
    );

class _TabGeometry {
  _TabGeometry(this.widths) {
    var left = 0.0;
    for (final width in widths) {
      offsets.add(left);
      left += width;
    }
    width = left;
  }

  final List<double> widths;
  final offsets = <double>[];
  late final double width;

  double center(int i) => offsets[i] + widths[i] / 2;

  int hit(double x) {
    for (var i = 0; i < widths.length - 1; i++) {
      if (x < offsets[i] + widths[i]) return i;
    }
    return widths.length - 1;
  }

  double get travel => center(widths.length - 1) - center(0);

  double _fraction(double x) => (x - center(0)) / travel;

  double alignment(int i) => travel == 0 ? 0 : _fraction(center(i)) * 2 - 1;

  double alignmentAt(double x) => travel == 0
      ? 0
      : DraggableIndicatorPhysics.applyRubberBandResistance(
                  _fraction(x.clamp(0.0, width)),
                ) *
                2 -
            1;

  double _centerAt(double alignment) =>
      center(0) + (alignment + 1) / 2 * travel;

  double indexOf(double alignment) {
    if (widths.length == 1) return 0;
    final x = _centerAt(alignment);
    var cell = 0;
    while (cell < widths.length - 2 && x > center(cell + 1)) {
      cell++;
    }
    return cell + (x - center(cell)) / (center(cell + 1) - center(cell));
  }

  ({double left, double width}) lens(double alignment) {
    if (widths.length == 1) return (left: 0, width: width);
    final index = indexOf(alignment).clamp(0.0, widths.length - 1.0);
    final start = index.floor();
    final end = (start + 1).clamp(0, widths.length - 1);
    final lensWidth = ui.lerpDouble(widths[start], widths[end], index - start)!;
    return (left: _centerAt(alignment) - lensWidth / 2, width: lensWidth);
  }
}

class _TopGlassTabStripState extends State<TopGlassTabStrip> {
  final _scroll = ScrollController();
  final _trackKey = GlobalKey();
  late bool _classic;
  double get _iconSize => _classic ? 24 : 27.5;
  double get _gap => _classic ? 4 : 2;
  late _TabGeometry _geometry;
  double? _dragAlignment;
  double _barSwayOffset = 0;
  Offset? _pressOffset;
  bool _dragEngaged = false;
  bool _initialRevealPending = true;
  int? _pointer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _classic =
        (GlassTheme.maybeOf(context)?.data.style ?? GlassStyle.ios27) ==
        GlassStyle.classic;
    _geometry = _measure(context, _iconSize, _gap);
  }

  @override
  void didUpdateWidget(covariant TopGlassTabStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.tabs, oldWidget.tabs)) {
      _geometry = _measure(context, _iconSize, _gap);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  _TabGeometry _measure(BuildContext context, double iconSize, double gap) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    );
    double width(GlassTab tab) {
      final label = tab.label;
      if (label == null) return iconSize + 2 * _tabInset;
      var width = 0.0;
      for (final selected in [false, true]) {
        painter.text = TextSpan(
          text: label,
          style: _labelStyle(context, selected),
        );
        painter.layout();
        width = math.max(width, painter.width);
      }
      return iconSize + gap + width.ceilToDouble() + 2 * _tabInset;
    }

    final geometry = _TabGeometry(widget.tabs.map(width).toList());
    painter.dispose();
    return geometry;
  }

  double _localX(Offset point) =>
      (_trackKey.currentContext!.findRenderObject()! as RenderBox)
          .globalToLocal(point)
          .dx;

  void _trackDrag(Offset point) {
    final x = _localX(point);
    final overdrag = x - x.clamp(0.0, _geometry.width);
    final resisted = overdrag / (1 + overdrag.abs() * 0.015);
    setState(() {
      _dragAlignment = _geometry.alignmentAt(x);
      _barSwayOffset = (resisted * 0.048).clamp(-2.0, 2.0);
    });
  }

  void _endDrag(double velocity) {
    final alignment = _dragAlignment;
    if (alignment == null) return;
    final rawVelocity = velocity / _geometry.width;
    final nearest = _geometry.indexOf(alignment).round();
    final fling = rawVelocity > 0.5 ? 1 : (rawVelocity < -0.5 ? -1 : 0);
    final target = (nearest + fling).clamp(0, widget.tabs.length - 1);
    setState(() {
      _dragAlignment = null;
      _barSwayOffset = 0;
    });
    widget.onTabSelected(target);
  }

  void _startPress(PointerDownEvent event, bool overflow) {
    if (_pointer != null || (event.buttons & kPrimaryButton) == 0) return;
    if (overflow &&
        _geometry.hit(_localX(event.position)) != widget.selectedIndex) {
      return;
    }
    setState(() {
      _pointer = event.pointer;
      _pressOffset = Offset.zero;
      _dragEngaged = false;
    });
  }

  void _movePress(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    final offset = _pressOffset! + event.delta;
    if (_dragEngaged || offset.distanceSquared >= 9) {
      setState(() {
        _dragEngaged = true;
        _pressOffset = offset;
      });
    } else {
      _pressOffset = offset;
    }
  }

  void _endPress(PointerEvent event) {
    if (_pointer != event.pointer) return;
    setState(() {
      _pointer = null;
      _pressOffset = null;
    });
  }

  double get _leadingInset => widget.flushLeading ? 0 : _sideInset;

  void _revealInitialSelection() {
    if (!_initialRevealPending) return;
    _initialRevealPending = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final index = widget.selectedIndex;
      final left = _leadingInset + _geometry.offsets[index];
      final right = left + _geometry.widths[index];
      final position = _scroll.position;
      final target = math.min(left, right - position.viewportDimension);
      if (target > position.pixels) {
        position.jumpTo(target.clamp(0.0, position.maxScrollExtent));
      }
    });
  }

  Widget _withPressFeedback(Widget Function(double) buildContent) {
    final pressed = _pressOffset != null;
    final offset = _pressOffset ?? Offset.zero;
    final magnitude = offset.distance;
    final stretch = magnitude <= 3
        ? Offset.zero
        : offset *
              ((1 - 3 / magnitude) / (1 + (magnitude - 3) * 0.0004)) *
              0.0108;
    return SpringBuilder(
      spring: _dragAlignment != null ? _trackingSpring : _releaseSpring,
      value: _barSwayOffset,
      builder: (context, sway, child) => Transform.translate(
        offset: Offset(sway, 0),
        transformHitTests: false,
        child: child,
      ),
      child: OffsetSpringBuilder(
        value: stretch,
        spring: pressed ? _trackingSpring : _releaseSpring,
        builder: (context, offset, child) => SpringBuilder(
          value: pressed ? 1.04 : 1.0,
          spring: pressed ? _pressSpring : _releaseSpring,
          builder: (context, press, child) {
            final x = offset.dx.abs() / _geometry.width;
            final y = offset.dy.abs() / _height;
            final volume = math.sqrt(
              (1 + math.sqrt(x * x + y * y) * 0.5) / ((1 + x) * (1 + y)),
            );
            final pressScale = press == 1 ? 1.00001 : press;
            final stretchY = (1 + y) * volume;
            final halfHeight =
                (OasxGlassCapsule.topCapsuleHeight / 2 - _lensEdgeClearance) /
                pressScale;
            final dy = offset.dy.clamp(1 - halfHeight, halfHeight - 1);
            return Transform.scale(
              scale: pressScale,
              transformHitTests: false,
              child: Transform.translate(
                offset: Offset(offset.dx, dy),
                transformHitTests: false,
                child: Transform.scale(
                  scaleX: (1 + x) * volume,
                  scaleY: stretchY,
                  transformHitTests: false,
                  child: buildContent((halfHeight - dy.abs()) / stretchY),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classic = _classic;
    final iconSize = _iconSize;
    final gap = _gap;
    _revealInitialSelection();
    final width = _geometry.width;
    final dark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final cupertino = CupertinoTheme.of(context);
    Color resolve(Color color) => color is CupertinoDynamicColor
        ? (dark ? color.darkColor : color.color)
        : color;
    final label = resolve(
      cupertino.textTheme.textStyle.color ?? CupertinoColors.label,
    );
    final selected = classic ? label : resolve(cupertino.primaryColor);
    final quality = GlassThemeHelpers.resolveQuality(
      context,
      fallback: GlassQuality.premium,
    );
    final nativeLens =
        quality == GlassQuality.premium &&
            ui.ImageFilter.isShaderFilterSupported
        ? IndicatorLensOptics.native
        : null;
    final expansion = EdgeInsets.symmetric(
      horizontal: classic ? 12 : 11,
      vertical:
          quality == GlassQuality.standard || quality == GlassQuality.minimal
          ? 10.5
          : 8,
    );
    final target = _geometry.alignment(widget.selectedIndex);
    final dragging = _dragAlignment != null;
    final tabs = _tabs(iconSize: iconSize, gap: gap, color: label);
    Widget content(double lensHalfHeight) => VelocitySpringBuilder(
      value: _dragAlignment ?? target,
      springWhenActive: GlassSpring.interactive(),
      springWhenReleased: GlassSpring.snappy(
        duration: const Duration(milliseconds: 350),
      ),
      active: dragging,
      builder: (context, value, velocity, child) => IndicatorJellyBuilder(
        target: _dragAlignment ?? target,
        lead: value,
        itemCount: widget.tabs.length,
        dragging: dragging,
        cellWidth: _geometry.travel / math.max(1, widget.tabs.length - 1),
        builder: (context, jelly, child) => SpringBuilder(
          spring: GlassSpring.snappy(
            duration: const Duration(milliseconds: 300),
          ),
          value:
              _pressOffset != null || dragging || (value - target).abs() > 0.05
              ? 1
              : 0,
          builder: (context, lift, child) => _buildHighQualityMode(
            geometry: _geometry.lens(value),
            alignment: Alignment(value, 0),
            velocity: velocity,
            lift: lift,
            isResting:
                lift < 0.01 &&
                (value - target).abs() < 0.001 &&
                jelly.isIdentity,
            jelly: jelly,
            nativeLens: nativeLens,
            quality: quality,
            expansion: expansion,
            lensHalfHeight: lensHalfHeight,
            indicatorColor:
                (dark ? CupertinoColors.white : CupertinoColors.black)
                    .withValues(alpha: .1),
            unselectedContent: child!,
            selectedContent: _tabs(
              iconSize: iconSize,
              gap: gap,
              color: selected,
              lens: true,
              index: _geometry.indexOf(value),
              magnification: ui.lerpDouble(1.0, 1.16, lift)!,
              uniformScale: nativeLens != null,
            ),
          ),
          child: child,
        ),
        child: child,
      ),
      child: tabs,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final overflow =
            width + _leadingInset + _sideInset > constraints.maxWidth;
        final track = RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            _TabDragRecognizer:
                GestureRecognizerFactoryWithHandlers<_TabDragRecognizer>(
                  _TabDragRecognizer.new,
                  (drag) {
                    drag.allows = (position) =>
                        !overflow ||
                        _geometry.hit(_localX(position)) ==
                            widget.selectedIndex;
                    drag.onStart = (details) =>
                        _trackDrag(details.globalPosition);
                    drag.onUpdate = (details) =>
                        _trackDrag(details.globalPosition);
                    drag.onEnd = (details) =>
                        _endDrag(details.velocity.pixelsPerSecond.dx);
                    drag.onCancel = () => _endDrag(0);
                  },
                ),
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new,
                  (tap) {
                    void select(Offset position) =>
                        widget.onTabSelected(_geometry.hit(_localX(position)));
                    tap.onTapDown = overflow
                        ? null
                        : (details) => select(details.globalPosition);
                    tap.onTapUp = overflow
                        ? (details) => select(details.globalPosition)
                        : null;
                  },
                ),
          },
          child: _withPressFeedback(content),
        );
        final bar = Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _startPress(event, overflow),
          onPointerMove: _movePress,
          onPointerUp: _endPress,
          onPointerCancel: _endPress,
          child: track,
        ).sizedBox(key: _trackKey, width: width, height: _height);
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              ...ScrollConfiguration.of(context).dragDevices,
              PointerDeviceKind.mouse,
            },
          ),
          child: SingleChildScrollView(
            key: const ValueKey('wide-top-scroll'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            clipBehavior: overflow ? Clip.hardEdge : Clip.none,
            child: bar
                .padding(
                  EdgeInsets.fromLTRB(
                    _leadingInset,
                    OasxGlassCapsule.topVerticalPadding,
                    _sideInset,
                    OasxGlassCapsule.topVerticalPadding,
                  ),
                )
                .sizedBox(
                  key: const ValueKey('wide-top-navigation'),
                  height: OasxGlassCapsule.topCapsuleHeight,
                ),
          ),
        );
      },
    );
  }

  Widget _tabs({
    required double iconSize,
    required double gap,
    required Color color,
    bool lens = false,
    bool uniformScale = false,
    double magnification = 1,
    double index = 0,
  }) => [
    for (var i = 0; i < widget.tabs.length; i++)
      _tab(
        widget.tabs[i],
        iconSize: iconSize,
        gap: gap,
        color: color,
        selected: lens,
        width: _geometry.widths[i],
        scale: uniformScale
            ? magnification
            : _tabProximityScale(index, i, magnification),
        index: i,
      ),
  ].row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr);

  static double _tabProximityScale(double pillTabIndex, int i, double scale) {
    final dist = (pillTabIndex - i).abs();
    final t = 1.0 - ((dist - 0.52) / 0.36).clamp(0.0, 1.0);
    final proximity = t * t * (3.0 - 2.0 * t);
    return ui.lerpDouble(1.0, scale, proximity) ?? 1.0;
  }

  Widget _tab(
    GlassTab tab, {
    required double iconSize,
    required double gap,
    required Color color,
    required bool selected,
    required double width,
    required double scale,
    required int index,
  }) {
    final content = Builder(
      builder: (context) => [
        IconTheme(
          data: IconThemeData(size: iconSize, color: color),
          child: tab.icon!,
        ),
        if (tab.label case final label?)
          Text(
            label,
            maxLines: 1,
            style: _labelStyle(context, selected).copyWith(color: color),
          ),
      ].row(mainAxisSize: MainAxisSize.min, spacing: gap),
    );
    final cell = content
        .fittedBox(fit: BoxFit.scaleDown)
        .center()
        .sizedBox(width: width, height: _height);
    if (selected) return Transform.scale(scale: scale, child: cell);
    return GlassFocusRegion(
      key: ValueKey<String>(tab.semanticsIdentifier ?? index.toString()),
      enabled: true,
      isButton: true,
      tracksSelection: true,
      isSelected: index == widget.selectedIndex,
      semanticLabel: tab.semanticLabel,
      semanticsIdentifier: tab.semanticsIdentifier,
      onKeyboardActivate: () => widget.onTabSelected(index),
      semanticOnTap: () => widget.onTabSelected(index),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: cell,
    );
  }

  Widget _buildHighQualityMode({
    required ({double left, double width}) geometry,
    required Alignment alignment,
    required double velocity,
    required double lift,
    required bool isResting,
    required IndicatorJelly jelly,
    required IndicatorLensOptics? nativeLens,
    required GlassQuality quality,
    required EdgeInsets expansion,
    required double lensHalfHeight,
    required Color indicatorColor,
    required Widget unselectedContent,
    required Widget selectedContent,
  }) {
    final availableHalfHeight = lensHalfHeight / jelly.scaleY;
    final indicatorPadding = EdgeInsets.symmetric(
      vertical: math.max(
        _indicatorPadding.top,
        _height / 2 - availableHalfHeight,
      ),
    );
    final fittedExpansion = lift > 0
        ? EdgeInsets.symmetric(
            horizontal: expansion.left,
            vertical: math.min(
              expansion.top,
              (availableHalfHeight - (_height / 2 - indicatorPadding.top)) /
                  lift,
            ),
          )
        : expansion;
    final clipBehavior = isResting
        ? Clip.antiAlias
        : Clip.antiAliasWithSaveLayer;
    JellyClipper clipper({bool inverse = false}) => JellyClipper(
      itemCount: widget.tabs.length,
      alignment: alignment,
      thickness: lift,
      expansion: fittedExpansion,
      transform: Matrix4.identity(),
      jelly: jelly,
      borderRadius: _radius,
      exactWidth: geometry.width,
      exactOffset: geometry.left,
      indicatorPadding: indicatorPadding,
      inverse: inverse,
    );
    final selectedClipper = clipper();
    final filterBleed = Offset(
      _horizontalLensBleed,
      lensHalfHeight - _height / 2,
    );
    final selected = IgnorePointer(
      child: ExcludeFocus(child: ExcludeSemantics(child: selectedContent)),
    );
    AnimatedGlassIndicator indicator({
      required bool glass,
      bool fill = false,
      bool? shadow,
    }) => AnimatedGlassIndicator(
      key: glass ? const ValueKey('wide-top-glass-lens') : null,
      velocity: velocity,
      jelly: jelly,
      itemCount: widget.tabs.length,
      alignment: alignment,
      thickness: glass ? 1 : lift,
      quality: quality,
      indicatorColor: indicatorColor,
      isBackgroundIndicator: false,
      paintBackground: fill,
      paintGlass: glass,
      paintInnerShadow: shadow,
      lensOptics: glass ? nativeLens : null,
      padding: indicatorPadding,
      expansion: glass ? fittedExpansion * lift : fittedExpansion,
      borderRadius: _radius,
      exactWidth: geometry.width,
      exactOffset: geometry.left,
    );
    final dark = GlassTheme.brightnessOf(context) == Brightness.dark;
    final glow = GlassThemeData.of(context).glowColorsFor(context);
    return [
      GlassGlow(
        clipper: const ShapeBorderClipper(
          shape: LiquidRoundedRectangle(borderRadius: _radius),
        ),
        glowColor: dark ? const Color(0x1FFFFFFF) : const Color(0x26FFFFFF),
        glowRadius: 1.6,
        glowBlurRadius: 16,
        glowSpreadRadius: glow.glowSpreadRadius,
        glowOpacity: glow.glowOpacity,
        child: [
          indicator(glass: false, fill: true),
          unselectedContent.clipPath(
            clipBehavior: Clip.antiAlias,
            clipper: clipper(inverse: true),
          ),
          if (nativeLens == null)
            selected.clipPath(
              clipBehavior: clipBehavior,
              clipper: selectedClipper,
            ),
        ].stack(clipBehavior: Clip.none, fit: StackFit.expand),
      ).positioned(left: 0, top: 0, right: 0, bottom: 0),
      indicator(glass: true, shadow: nativeLens == null ? null : false),
      if (nativeLens != null) ...[
        TopLensContentWarp(
          optics: nativeLens,
          lift: lift,
          clipBehavior: clipBehavior,
          backdrop: GlassTheme.brightnessOf(context) == Brightness.dark
              ? const Color(0xFF2A2A2C)
              : const Color(0xFFF5F5F7),
          lensGeometry: (size) {
            final lens = selectedClipper.lensGeometry(
              Size(
                size.width - 2 * filterBleed.dx,
                size.height - 2 * filterBleed.dy,
              ),
            );
            return (
              rrect: lens.rrect.shift(filterBleed),
              transform:
                  Matrix4.translationValues(filterBleed.dx, filterBleed.dy, 0)
                    ..multiply(lens.transform)
                    ..translateByDouble(-filterBleed.dx, -filterBleed.dy, 0, 1),
            );
          },
          child: [
            selected.positioned(
              left: filterBleed.dx,
              top: filterBleed.dy,
              right: filterBleed.dx,
              bottom: filterBleed.dy,
            ),
          ].stack(clipBehavior: Clip.none, fit: StackFit.expand),
        ).positioned(
          left: -filterBleed.dx,
          top: -filterBleed.dy,
          right: -filterBleed.dx,
          bottom: -filterBleed.dy,
        ),
        if (lift > 0.05) indicator(glass: false, shadow: true),
      ],
    ].stack(clipBehavior: Clip.none, fit: StackFit.expand);
  }
}

class _TabDragRecognizer extends HorizontalDragGestureRecognizer {
  late bool Function(Offset) allows;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      allows(event.position) && super.isPointerAllowed(event);
}
