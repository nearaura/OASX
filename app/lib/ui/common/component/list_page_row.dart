// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/list_page_row.dart，见 THIRD_PARTY_NOTICES.md。

// The one row anatomy of the list pages (automation, background jobs, skills, the phone app list and action log). 见 docs/openspec/changes/component-system/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/option_hover.dart';
import 'package:oasx/ui/common/component/overview_card.dart'
    show OverviewChevron;
import 'package:oasx/ui/common/component/sheet_title_bar.dart'
    show groupTitleStyle;
import 'package:oasx/ui/themes/theme.dart';

// 列表页的行: ``` │ ◌  主标题(一行)                 元信息 › │ │    副标题(一行)                          │ ``` - 左边 32 宽的图形位:默认 20 号线性图标、次要色,**不带底色**;也可以 放状态点、头像这类自定义图形([leading]); - 单行最低 52、两行最低 64;左右可见内容离卡片边都是 16; - 右侧放元信息文字([meta])或任意组件([trailing]),最后是可选的 ›。 dsh-go 版本带 `SettingSpot`(设置索引的锚点);OASX 没有设置索引,参数已去掉, [title] 因此必填。 见 docs/openspec/changes/component-system/design.md
class ListPageRow extends StatelessWidget {
  const ListPageRow({
    super.key,
    this.icon,
    this.leading,
    this.leadingWidth = glyphSlot,
    required this.title,
    this.titleStyle,
    this.titleNote,
    this.titleMaxLines = 1,
    this.subtitle,
    this.subtitleColor,
    this.subtitleMaxLines = 1,
    this.badge,
    this.value,
    this.meta,
    this.metaColor,
    this.trailing,
    this.trailingSemanticLabel,
    this.onTap,
    this.chevron,
    this.danger = false,
    this.iconColor,
  });

  final IconData? icon;

  // Custom glyph (status dot, avatar); wins over [icon]. 见 docs/openspec/changes/component-system/design.md
  final Widget? leading;

  // Width of the glyph slot: 32, or 40 for app-style icons (plugins). 见 docs/openspec/changes/component-system/design.md
  final double leadingWidth;

  final String title;

  // Replaces the title style (monospace command lines). 见 docs/openspec/changes/component-system/design.md
  final TextStyle? titleStyle;

  // A few words after the title, in the tertiary colour and cut first when the line is short (a search result's matching synonym). 见 docs/openspec/changes/component-system/design.md
  final String? titleNote;
  final int titleMaxLines;
  final String? subtitle;
  final Color? subtitleColor;
  final int subtitleMaxLines;

  // Small widget right after the title (a tag). 见 docs/openspec/changes/component-system/design.md
  final Widget? badge;

  // Right-aligned current value (a setting, a fact): body size, secondary colour. 见 docs/openspec/changes/component-system/design.md
  final String? value;

  // Right-aligned secondary text (a time, a count): small, tertiary. 见 docs/openspec/changes/component-system/design.md
  final String? meta;
  final Color? metaColor;
  final Widget? trailing;

  // Names a separate trailing control without merging it with the row action. 见 docs/openspec/changes/component-system/design.md
  final String? trailingSemanticLabel;
  final VoidCallback? onTap;

  // Defaults to "has [onTap] and no [trailing]". 见 docs/openspec/changes/component-system/design.md
  final bool? chevron;
  final bool danger;
  final Color? iconColor;

  static const glyphSlot = 32.0;
  static const gap = 12.0;
  static const horizontal = 16.0;

  // Right padding of a row ending in a switch or chevron: the switch's track and the chevron's ink both end [horizontal] in, like a value or a capsule. 见 docs/openspec/changes/component-system/design.md
  static const trailingPad = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = OasxColors.of(context);
    final showChevron = chevron ?? (onTap != null && trailing == null);
    final two = subtitle != null && subtitle!.isNotEmpty;
    final glyph =
        leading ??
        (icon == null
            ? null
            : Icon(
                icon,
                size: 20,
                color:
                    iconColor ??
                    (danger ? colors.danger : scheme.onSurfaceVariant),
              ));
    final resolvedTitleStyle =
        titleStyle ??
        theme.textTheme.titleSmall?.copyWith(
          color: danger ? colors.danger : scheme.onSurface,
        );
    final note = titleNote;
    final titleText = note == null || note.isEmpty
        ? Text(
            title,
            maxLines: titleMaxLines,
            overflow: TextOverflow.ellipsis,
            style: resolvedTitleStyle,
          )
        : Text.rich(
            TextSpan(
              text: title,
              children: [
                TextSpan(
                  text: ' · $note',
                  style: TextStyle(color: colors.textTertiary),
                ),
              ],
            ),
            maxLines: titleMaxLines,
            overflow: TextOverflow.ellipsis,
            style: resolvedTitleStyle,
          );
    Widget row(double maxValueWidth) => InkWell(
      onTap: onTap,
      hoverColor: OptionHoverSurface.disablesRowHoverOf(context)
          ? Colors.transparent
          : null,
      child:
          [
                if (glyph != null) ...[
                  glyph.center().sizedBox(width: leadingWidth),
                  const SizedBox(width: gap),
                ],
                [
                      if (badge case final badge?)
                        [
                          titleText.expandedFlex(),
                          const SizedBox(width: 8),
                          badge,
                        ].row()
                      else
                        titleText,
                      if (two) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: subtitleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: subtitleColor ?? colors.textTertiary,
                          ),
                        ),
                      ],
                    ]
                    .column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                    )
                    .expandedFlex(),
                if (value case final value? when value.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  // At most 45% of the row: a long value wraps instead of squeezing the title; a short one hugs the right edge. 见 docs/openspec/changes/component-system/design.md
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppType.tabular(
                      theme.textTheme.bodyMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ).constrainedBox(
                    constraints: BoxConstraints(maxWidth: maxValueWidth),
                  ),
                ],
                if (meta case final meta? when meta.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Text(
                    meta,
                    style: AppType.tabular(
                      theme.textTheme.bodySmall!.copyWith(
                        color: metaColor ?? colors.textTertiary,
                      ),
                    ),
                  ),
                ],
                if (trailing case final trailing?) ...[
                  const SizedBox(width: 12),
                  SwitchTheme(
                    data: SwitchTheme.of(context).copyWith(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: trailingSemanticLabel == null
                        ? trailing
                        : Semantics(
                            label: trailingSemanticLabel,
                            child: trailing,
                          ),
                  ),
                ],
                if (showChevron) ...[
                  const SizedBox(width: 4),
                  const OverviewChevron(),
                ],
              ]
              .row()
              .padding(
                EdgeInsets.fromLTRB(
                  horizontal,
                  10,
                  showChevron || trailing is Switch ? trailingPad : horizontal,
                  10,
                ),
              )
              .constrainedBox(
                constraints: BoxConstraints(minHeight: two ? 64 : 52),
              ),
    );
    // Only rows with a value need their width (a LayoutBuilder can't report intrinsics, which dialogs ask for). 见 docs/openspec/changes/component-system/design.md
    if (value == null || value!.isEmpty) return row(double.infinity);
    return LayoutBuilder(builder: (context, c) => row(c.maxWidth * 0.45));
  }
}

// A card of [ListPageRow]s: card-tier glass, themed radius (default 12), rows touching (no dividers), 4 above and below. 见 docs/openspec/changes/component-system/design.md
class ListPageCard extends StatelessWidget {
  const ListPageCard({
    super.key,
    required this.children,
    this.title,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 0),
  });

  final List<Widget> children;

  // Small faint group title above the card. 见 docs/openspec/changes/component-system/design.md
  final String? title;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final cardShape = OasxThemeStyle.of(context).cardShape();
    return [
          if (title case final title?)
            Semantics(
              header: true,
              child: Text(title, style: groupTitleStyle(context)),
            ).padding(const EdgeInsets.fromLTRB(8, 0, 8, 8)),
          GlassSurface(
            tier: GlassTier.card,
            shape: cardShape,
            child: Material(
              type: MaterialType.transparency,
              clipBehavior: Clip.antiAlias,
              shape: cardShape,
              child:
                  [
                    for (final (index, child) in children.indexed)
                      OptionHoverSurface(
                        padding: EdgeInsets.only(
                          top: index == 0 ? 4 : 0,
                          bottom: index == children.length - 1 ? 4 : 0,
                        ),
                        child: child,
                      ),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                  ),
            ),
          ),
        ]
        .column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
        )
        .padding(margin);
  }
}
