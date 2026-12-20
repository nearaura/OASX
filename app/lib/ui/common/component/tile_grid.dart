// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/tile_grid.dart，见 THIRD_PARTY_NOTICES.md。

// The two-column feature tiles of the hub pages. 见 docs/openspec/changes/component-system/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

// 磁贴网格:默认两列,列宽相等,同一行的磁贴等高(按较高的那块), 行距与列距相同([spacing])。最后一行不满时空位留白,列宽不变。 见 docs/openspec/changes/component-system/design.md
class TileGrid extends StatelessWidget {
  const TileGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.spacing = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  }) : assert(columns > 0);

  final List<Widget> children;
  final int columns;
  final double spacing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        if (c > 0) cells.add(SizedBox(width: spacing));
        final i = start + c;
        cells.add(
          (i < children.length ? children[i] : const SizedBox()).expandedFlex(),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(
        cells
            .row(crossAxisAlignment: CrossAxisAlignment.stretch)
            .intrinsicHeight(),
      );
    }
    return rows
        .column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
        )
        .padding(padding);
  }
}

// 功能卡片: ``` ╭──────────────────────╮ │ (◎)           [网页版] │  36 图形 · 右上角标或小圆钮,与图形同一中线 │                      │ │ 自动化任务             │  标题 15 / 600 │ 定时提醒和周期任务       │  一行说明(大字号时最多两行) ╰──────────────────────╯ ``` 图形:[art](功能磁贴 `FeatureTile`,36)或圆底图标 [icon]。圆底默认跟随 强调色;[circle] 直接给出一组(底色, 墨色),用于 identity 色相。 四周内边距相等(14);按下缩到 0.97。[enabled] 为 false 时整块淡到 45%, 不响应点击。 见 docs/openspec/changes/component-system/design.md
class FeatureCard extends StatelessWidget {
  const FeatureCard({
    super.key,
    this.icon,
    this.art,
    required this.title,
    this.subtitle,
    this.circle,
    this.badge,
    this.corner,
    this.onTap,
    this.enabled = true,
  }) : assert(icon != null || art != null);

  final IconData? icon;

  // A [glyph]-sized graphic in place of the circle and [icon]. 见 docs/openspec/changes/component-system/design.md
  final Widget? art;
  final String title;
  final String? subtitle;

  // 圆底的(底色, 墨色);null 跟随强调色。 dsh-go 版本用 `int? tint` 索引 `OasxColors.identity` 的 8 个色相; OASX 的主题层没有那一组,改为由调用方直接给颜色。 见 docs/openspec/changes/component-system/design.md
  final ({Color fill, Color ink})? circle;

  // Small label in the top-right corner (「网页版」). 见 docs/openspec/changes/component-system/design.md
  final String? badge;

  // A 36 × 36 widget in the top-right corner instead of [badge] (a second way in, e.g. an icon button). 见 docs/openspec/changes/component-system/design.md
  final Widget? corner;
  final VoidCallback? onTap;
  final bool enabled;

  static const padding = 14.0;
  static const glyph = 36.0;
  static const cornerIcon = 18.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    final scheme = theme.colorScheme;
    final (:fill, :ink) =
        circle ?? (fill: scheme.primaryContainer, ink: scheme.primary);

    final top = [
      SizedBox.square(
        dimension: FeatureCard.glyph,
        child:
            art ??
            Icon(icon, size: 19, color: ink).decoratedBox(
              decoration: ShapeDecoration(
                color: fill,
                shape: const CircleBorder(),
              ),
            ),
      ),
      const Spacer(),
      if (corner case final corner?)
        SizedBox.square(dimension: FeatureCard.glyph, child: corner).translate(
          offset: const Offset((FeatureCard.glyph - cornerIcon) / 2, 0),
        )
      else if (badge case final badge?)
        _CornerBadge(badge),
    ].row();

    final body =
        [
              top,
              [
                    Text(
                      title,
                      // Two lines on narrow phones / large text, never cut. 见 docs/openspec/changes/component-system/design.md
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                    if (subtitle case final subtitle?) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ]
                  .column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                  )
                  .paddingOnly(top: 12),
            ]
            .column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
            )
            .paddingAll(FeatureCard.padding);

    return Semantics(
      button: true,
      enabled: enabled,
      child: Pressable(
        // Feedback only: the InkWell below owns the tap. 见 docs/openspec/changes/component-system/design.md
        enabled: enabled,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.45,
          duration: AppMotion.of(context, AppMotion.quick),
          child: GlassSurface(
            tier: GlassTier.card,
            borderRadius: AppShape.radiusLg,
            child: Material(
              type: MaterialType.transparency,
              clipBehavior: Clip.antiAlias,
              shape: const RoundedSuperellipseBorder(
                borderRadius: AppShape.radiusLg,
              ),
              child: InkWell(
                onTap: enabled ? onTap : null,
                child: body.constrainedBox(
                  constraints: const BoxConstraints(minHeight: 112),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerBadge extends StatelessWidget {
  const _CornerBadge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Text(
          text,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        )
        .paddingSymmetric(horizontal: 8, vertical: 3)
        .decoratedBox(
          decoration: ShapeDecoration(
            color: dark
                ? Colors.white.withValues(alpha: 0.08)
                : theme.colorScheme.onSurface.withValues(alpha: 0.06),
            shape: const StadiumBorder(),
          ),
        );
  }
}
