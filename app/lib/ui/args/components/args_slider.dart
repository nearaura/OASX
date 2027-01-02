import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/state/args/args/args_validator.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/typography.dart';

class ArgsSlider extends StatefulWidget {
  const ArgsSlider({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final ArgsFieldSchema field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final bool enabled;

  @override
  State<ArgsSlider> createState() => _ArgsSliderState();
}

class _ArgsSliderState extends State<ArgsSlider> {
  static const _thumbRadius = 14.0;
  late double _draft;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _draft = _initialValue(widget.value, _sliderBounds(widget.field));
  }

  @override
  void didUpdateWidget(ArgsSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && widget.value != oldWidget.value) {
      _draft = _initialValue(widget.value, _sliderBounds(widget.field));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _sliderBounds(widget.field);
    final current = _draft.clamp(bounds.min, bounds.max).toDouble();
    final hasRange = bounds.max > bounds.min;
    final enabled = widget.enabled && hasRange;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final readoutStyle = AppType.tabular(theme.textTheme.bodyMedium!).copyWith(
      fontWeight: FontWeight.w600,
      color: enabled ? colors.onSurface : colors.onSurfaceVariant,
    );
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => Listener(
                  onPointerCancel: (_) {
                    if (!_dragging) return;
                    setState(() {
                      _dragging = false;
                      _draft = _initialValue(widget.value, bounds);
                    });
                  },
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    onTapUp: enabled
                        ? (details) {
                            final width =
                                constraints.maxWidth - 2 * _thumbRadius;
                            final fraction =
                                ((details.localPosition.dx - _thumbRadius) /
                                        width)
                                    .clamp(0.0, 1.0);
                            final rtl =
                                Directionality.of(context) == TextDirection.rtl;
                            _commit(
                              bounds.atFraction(rtl ? 1 - fraction : fraction),
                            );
                          }
                        : null,
                    child: GlassSlider(
                      label: widget.field.title,
                      value: hasRange ? current : 0,
                      min: hasRange ? bounds.min : 0,
                      max: hasRange ? bounds.max : 1,
                      divisions: bounds.divisions,
                      thumbRadius: _thumbRadius,
                      activeColor: colors.primary,
                      inactiveColor: colors.outlineVariant,
                      thumbColor: colors.surfaceContainerLowest,
                      semanticFormatterCallback: (value) =>
                          _displayValue(hasRange ? value : bounds.min),
                      onChanged: enabled
                          ? (value) => setState(() {
                              _draft = value;
                              _dragging = true;
                            })
                          : null,
                      onChangeEnd: enabled ? _commit : null,
                    ),
                  ),
                ),
              ),
              if (enabled && _dragging)
                Positioned(
                  bottom: 2 * _thumbRadius + 16,
                  left: 0,
                  right: 0,
                  child: _SliderBoundsBubbles(
                    min: _displayValue(bounds.min),
                    max: _displayValue(bounds.max),
                    tailInset: _thumbRadius,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          width: 64,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: ExcludeSemantics(
              child: RollingCount(_displayValue(current), style: readoutStyle),
            ),
          ),
        ),
      ],
    );
  }

  double _initialValue(Object? value, _SliderBounds bounds) {
    if (value is num) {
      return value.toDouble().clamp(bounds.min, bounds.max).toDouble();
    }
    return bounds.min;
  }

  void _commit(double value) {
    setState(() {
      _dragging = false;
      _draft = value;
    });
    if (widget.field.isInteger) {
      widget.onChanged(value.round());
      return;
    }
    final step = widget.field.constraints.multipleOf;
    if (step == null) {
      widget.onChanged(value);
      return;
    }
    final decimals = _stepDecimals(step);
    widget.onChanged(double.parse(value.toStringAsFixed(decimals)));
  }

  String _displayValue(double value) {
    if (value == 0) return '0';
    if (widget.field.isInteger) return formatArgsNumber(value.round());
    final step = widget.field.constraints.multipleOf;
    if (step == null) return formatArgsNumber(value);
    final decimals = _stepDecimals(step);
    return formatArgsNumber(double.parse(value.toStringAsFixed(decimals)));
  }
}

class _SliderBoundsBubbles extends StatelessWidget {
  const _SliderBoundsBubbles({
    required this.min,
    required this.max,
    required this.tailInset,
  });

  final String min;
  final String max;
  final double tailInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final textStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onPrimaryContainer,
    );

    Widget bubble(String text, {required bool start}) => Flexible(
      child: ClipPath(
        key: ValueKey(
          start ? 'args-slider-min-bubble' : 'args-slider-max-bubble',
        ),
        clipper: _SliderBubbleClipper(
          tailOnLeft: start == ltr,
          inset: tailInset,
        ),
        child: ColoredBox(
          color: colors.primaryContainer.withValues(alpha: 0.82),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: 2 * tailInset + 4),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                10,
                4,
                10,
                4 + _SliderBubbleClipper.tailHeight,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text, style: textStyle, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    );

    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.of(context, const Duration(milliseconds: 300)),
          curve: AppMotion.enter,
          builder: (context, progress, child) => Transform.translate(
            offset: Offset(0, 5 * (1 - progress)),
            child: Opacity(opacity: progress, child: child),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [bubble(min, start: true), bubble(max, start: false)],
          ),
        ),
      ),
    );
  }
}

class _SliderBubbleClipper extends CustomClipper<Path> {
  const _SliderBubbleClipper({required this.tailOnLeft, required this.inset});

  static const tailHeight = 5.0;
  final bool tailOnLeft;
  final double inset;

  @override
  Path getClip(Size size) {
    final x = tailOnLeft ? inset : size.width - inset;
    final bottom = size.height - tailHeight;
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, bottom),
          const Radius.circular(8),
        ),
      )
      ..addPolygon([
        Offset(x - 4, bottom - 1),
        Offset(x + 4, bottom - 1),
        Offset(x, size.height),
      ], true);
  }

  @override
  bool shouldReclip(_SliderBubbleClipper oldClipper) =>
      tailOnLeft != oldClipper.tailOnLeft || inset != oldClipper.inset;
}

class _SliderBounds {
  const _SliderBounds({
    required this.min,
    required this.max,
    required this.divisions,
  });

  final double min;
  final double max;
  final int? divisions;

  double atFraction(double fraction) {
    final count = divisions;
    final snapped = count == null
        ? fraction
        : (fraction * count).round() / count;
    return min + (max - min) * snapped;
  }
}

_SliderBounds _sliderBounds(ArgsFieldSchema field) {
  final integer = field.isInteger;
  final constraints = field.constraints;
  final step = constraints.multipleOf?.toDouble();
  final boundStep = step ?? (integer ? 1.0 : 0.01);
  var min = constraints.minimum?.toDouble();
  if (constraints.exclusiveMinimum case final value?) {
    final next = value.toDouble() + boundStep;
    min = min == null ? next : math.max(min, next);
  }
  var max = constraints.maximum?.toDouble();
  if (constraints.exclusiveMaximum case final value?) {
    final previous = value.toDouble() - boundStep;
    max = max == null ? previous : math.min(max, previous);
  }
  min ??= 0;
  max ??= integer ? 100 : 1;
  if (step != null && step > 0) {
    min = (min / step - 1e-9).ceilToDouble() * step;
    max = (max / step + 1e-9).floorToDouble() * step;
  } else if (integer) {
    min = min.ceilToDouble();
    max = max.floorToDouble();
  }
  if (max < min) max = min;
  final range = max - min;
  int? divisions;
  if (range > 0) {
    if (step != null && step > 0) {
      divisions = (range / step).round();
    } else if (integer) {
      divisions = range.round();
    }
  }
  if (divisions != null && divisions < 1) divisions = null;
  return _SliderBounds(min: min, max: max, divisions: divisions);
}

int _stepDecimals(num step) {
  final text = formatArgsNumber(step);
  final dot = text.indexOf('.');
  return dot < 0 ? 0 : text.length - dot - 1;
}
