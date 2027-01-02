// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/segmented_pill.dart，见 THIRD_PARTY_NOTICES.md。

// The capsule segmented control used across the app (settings, the model sheet, page tabs) in place of Material's SegmentedButton, whose equal flex segments wrap CJK labels one character per line on narrow phones or with large system text. A segment may show an icon instead of its label; the label remains its semantics and tooltip text. 见 docs/openspec/changes/component-system/design.md

import 'dart:async';
import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/ui/themes/theme.dart';

// One option of a [SegmentedPill]. 见 docs/openspec/changes/component-system/design.md
class PillSegment<T> {
  const PillSegment(this.value, this.label, {this.icon, this.key});
  final T value;
  final String label;
  final IconData? icon;
  final Key? key;
}

// 胶囊分段控件:一条胶囊底槽,选中项是一颗会滑动的胶囊。 ``` (( 跟随系统 )  浅色    深色  ) ``` - 各段**等宽**,滑块与底槽四周留同样的 [inset],两端同心; - 文字永远一行,放不下时整体缩小,不会折成竖排; - 点一段直接选中;按住滑块左右拖,松手吸附到最近的一段; - [expand] 为 false 时按最长的一段算宽度(给行内放置用,见 [SegmentedPill.naturalWidth])。 dsh-go 版本在 fluid 档用 Gooey 的液态滑块;OASX 没有那套 fx,这里只有 普通滑块(设计 §9 已记:不引 gooey)。 见 docs/openspec/changes/component-system/design.md
class SegmentedPill<T> extends StatefulWidget {
  const SegmentedPill({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = true,
    this.height = 36,
    this.onReselect,
  }) : assert(segments.length >= 2);

  final List<PillSegment<T>> segments;
  final T selected;

  // Null disables the control. 见 docs/openspec/changes/component-system/design.md
  final ValueChanged<T>? onChanged;

  // A tap on the segment already selected (a 「自定义」 one opening its editor again); a drag that ends where it began is not one. 见 docs/openspec/changes/component-system/design.md
  final ValueChanged<T>? onReselect;

  // Fill the available width (each segment an equal share); false sizes the control to its longest label. 见 docs/openspec/changes/component-system/design.md
  final bool expand;
  final double height;

  static const inset = 3.0;
  static const iconSize = 18.0;
  static const _labelPadding = 14.0;

  static TextStyle labelStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!.copyWith(height: 1.2);

  // The width of a non-expanded pill with [labels], at the current text size; an [icon] replaces the label's width. 见 docs/openspec/changes/component-system/design.md
  static double naturalWidth(
    BuildContext context,
    List<String> labels, {
    List<IconData?>? icons,
  }) {
    assert(icons == null || icons.length == labels.length);
    // The selected weight is widest. 见 docs/openspec/changes/component-system/design.md
    final style = labelStyle(context).copyWith(fontWeight: FontWeight.w700);
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (var i = 0; i < labels.length; i++) {
      if (icons?[i] != null) {
        if (iconSize > widest) widest = iconSize;
        continue;
      }
      final painter = TextPainter(
        text: TextSpan(text: labels[i], style: style),
        textScaler: scaler,
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return labels.length * (widest + 2 * _labelPadding) + 2 * inset;
  }

  @override
  State<SegmentedPill<T>> createState() => _SegmentedPillState<T>();
}

class _SegmentedPillState<T> extends State<SegmentedPill<T>> {
  // The thumb's left edge while a finger drags it; null at rest. 见 docs/openspec/changes/component-system/design.md
  double? _drag;

  int get _index {
    final i = widget.segments.indexWhere((s) => s.value == widget.selected);
    return i < 0 ? 0 : i;
  }

  void _pick(int index, {bool tick = true}) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final value = widget.segments[index].value;
    if (value != widget.selected) {
      if (tick) unawaited(HapticFeedback.selectionClick());
      onChanged(value);
    }
  }

  void _tap(int index) {
    final value = widget.segments[index].value;
    if (value == widget.selected && widget.onReselect != null) {
      return widget.onReselect!(value);
    }
    _pick(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = widget.onChanged != null;
    final n = widget.segments.length;
    final track = dark
        ? Colors.white.withValues(alpha: 0.07)
        : colors.onSurface.withValues(alpha: 0.06);
    // Dark: a lifted grey like iOS's control, clearly apart from the track. 见 docs/openspec/changes/component-system/design.md
    final thumb = dark ? Colors.white.withValues(alpha: 0.2) : Colors.white;
    final style = SegmentedPill.labelStyle(context);
    // Grows with large system text instead of squeezing the labels. 见 docs/openspec/changes/component-system/design.md
    final height = math.max(
      widget.height,
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! +
          2 * SegmentedPill.inset +
          14,
    );

    Widget pill(double width) {
      final segment = (width - 2 * SegmentedPill.inset) / n;
      final rest = SegmentedPill.inset + _index * segment;
      final left = (_drag ?? rest).clamp(
        SegmentedPill.inset,
        SegmentedPill.inset + (n - 1) * segment,
      );
      // While dragging, the label under the thumb reads as selected. 见 docs/openspec/changes/component-system/design.md
      final current = _drag == null
          ? _index
          : ((left - SegmentedPill.inset) / segment).round().clamp(0, n - 1);
      return [
            AnimatedPositioned(
              duration: _drag != null
                  ? Duration.zero
                  : AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.std,
              left: left,
              top: SegmentedPill.inset,
              bottom: SegmentedPill.inset,
              width: segment,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: thumb,
                  shape: const StadiumBorder(),
                  shadows: dark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ],
                ),
              ),
            ),
            [
              for (var i = 0; i < n; i++)
                Semantics(
                  key: widget.segments[i].key,
                  button: true,
                  enabled: enabled,
                  onTap: enabled ? () => _tap(i) : null,
                  selected: i == _index,
                  inMutuallyExclusiveGroup: true,
                  label: widget.segments[i].label,
                  excludeSemantics: true,
                  child:
                      switch (widget.segments[i].icon) {
                            final icon? => Tooltip(
                              message: widget.segments[i].label,
                              child: Icon(
                                icon,
                                size: SegmentedPill.iconSize,
                                color: i == current
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            null => AnimatedDefaultTextStyle(
                              duration: AppMotion.of(context, AppMotion.quick),
                              style: style.copyWith(
                                fontWeight: i == current
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: i == current
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                              child: Text(
                                widget.segments[i].label,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          }
                          .fittedBox(fit: BoxFit.scaleDown)
                          .paddingSymmetric(horizontal: 6)
                          .center()
                          .gestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: enabled ? () => _tap(i) : null,
                          ),
                ).expandedFlex(),
            ].row(),
          ]
          .stack()
          .container(
            width: width,
            height: height,
            decoration: ShapeDecoration(
              color: track,
              shape: const StadiumBorder(),
            ),
          )
          .opacity(enabled ? 1 : 0.5)
          .gestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: enabled
                ? (_) => setState(() => _drag = rest)
                : null,
            onHorizontalDragUpdate: enabled
                ? (d) {
                    final next = ((_drag ?? rest) + d.delta.dx).clamp(
                      SegmentedPill.inset,
                      SegmentedPill.inset + (n - 1) * segment,
                    );
                    // One tick per segment crossed. 见 docs/openspec/changes/component-system/design.md
                    final under = ((next - SegmentedPill.inset) / segment)
                        .round();
                    if (under != current) {
                      unawaited(HapticFeedback.selectionClick());
                    }
                    setState(() => _drag = (_drag ?? rest) + d.delta.dx);
                  }
                : null,
            onHorizontalDragEnd: enabled
                ? (_) {
                    final target = current;
                    setState(() => _drag = null);
                    _pick(target);
                  }
                : null,
            onHorizontalDragCancel: () => setState(() => _drag = null),
          );
    }

    if (!widget.expand) {
      return pill(
        SegmentedPill.naturalWidth(
          context,
          [for (final s in widget.segments) s.label],
          icons: [for (final s in widget.segments) s.icon],
        ),
      );
    }
    return LayoutBuilder(builder: (context, c) => pill(c.maxWidth));
  }
}
