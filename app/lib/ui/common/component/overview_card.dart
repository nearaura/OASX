// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/overview_card.dart，见 THIRD_PARTY_NOTICES.md。

// The overview card at the top of hub pages (settings, phone control): the one thing on the page that matters most, at a glance. 见 docs/openspec/changes/component-system/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

// 枢纽页的概览卡外壳。 ``` ┌──────────────────────────────────────────────┐ │ ( 52 )  标题                              ›  │  ← onTap(整块) │         副标题                               │ │ ──────────────────────────────────────────── │  ← 细分隔(仅有 footer 时) │   ●     引擎 · 运行中 · DSH 0.2.1          ›  │  ← footer,onFooterTap └──────────────────────────────────────────────┘ ``` 几何(量过,改动时同步对应测试): - 头像位 [avatarSize] 距卡片左、上、下都是 [inset]; - 尾部(箭头字形 / 开关轨道)右缘距卡片右缘 [inset]; - footer 的前导(色点)以头像位的中线为中心,footer 文字与标题左对齐; - 按下整卡缩到 0.97(共用的 `Pressable`,关闭动画时不缩)。 用法: ```dart OverviewCard( leading: OverviewGlyph(AppIcons.phoneControl), title: const Text('手机操控'), subtitle: const Text('可以操作手机'), trailing: Switch.adaptive(value: on, onChanged: ...),   // 不传且有 onTap 时画箭头 onTap: ..., footer: OverviewFooter(tone: StatusTone.ok, text: '无障碍已开启'), onFooterTap: ..., ) ``` 见 docs/openspec/changes/component-system/design.md
class OverviewCard extends StatelessWidget {
  const OverviewCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.footer,
    this.onFooterTap,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 24),
    this.semanticLabel,
  });

  // The avatar slot, laid out in an [avatarSize] square: [OverviewGlyph], an account avatar, a brand mark. 见 docs/openspec/changes/component-system/design.md
  final Widget leading;

  // First line (titleMedium). 见 docs/openspec/changes/component-system/design.md
  final Widget title;

  // Second line (bodyMedium, secondary colour): a balance, one short state. 见 docs/openspec/changes/component-system/design.md
  final Widget? subtitle;

  // Replaces the chevron, e.g. a master switch. 见 docs/openspec/changes/component-system/design.md
  final Widget? trailing;
  final VoidCallback? onTap;

  // Bottom status strip under a hairline, e.g. [OverviewFooter]. 见 docs/openspec/changes/component-system/design.md
  final Widget? footer;
  final VoidCallback? onFooterTap;
  final EdgeInsetsGeometry margin;

  // Read for the top part instead of its texts (e.g. "DeepSeek 账号：雾蓝"). 见 docs/openspec/changes/component-system/design.md
  final String? semanticLabel;

  static const avatarSize = 52.0;
  static const inset = 16.0;

  // Avatar → text. 见 docs/openspec/changes/component-system/design.md
  static const gap = 14.0;

  // Footer strip height (single line at 1.0 text scale). 见 docs/openspec/changes/component-system/design.md
  static const footerHeight = 44.0;

  // Where title and footer text start, from the card's left edge. 见 docs/openspec/changes/component-system/design.md
  static const textStart = inset + avatarSize + gap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highlight = scheme.onSurface.withValues(alpha: 0.05);

    Widget tappable(Widget child, VoidCallback? onTap) => onTap == null
        ? child
        : InkWell(
            onTap: onTap,
            splashFactory: rowSplash(context),
            highlightColor: highlight,
            child: child,
          );

    final head = [
      SizedBox.square(dimension: avatarSize, child: leading.center()),
      const SizedBox(width: gap),
      [
            DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurface,
              ),
              child: title,
            ),
            if (subtitle case final subtitle?) ...[
              const SizedBox(height: 2),
              DefaultTextStyle.merge(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.tabular(
                  theme.textTheme.bodyMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                child: subtitle,
              ),
            ],
          ]
          .column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
          )
          .expandedFlex(),
      if (trailing case final trailing?) ...[
        const SizedBox(width: 8),
        SwitchTheme(
          data: SwitchTheme.of(
            context,
          ).copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
          child: trailing,
        ),
      ] else if (onTap != null) ...[
        const SizedBox(width: 4),
        const OverviewChevron(),
      ],
    ].row().padding(const EdgeInsets.fromLTRB(inset, inset, 12, inset));
    Widget top = tappable(head, onTap);
    if (semanticLabel case final label?) {
      top = Semantics(
        button: onTap != null,
        label: label,
        excludeSemantics: trailing == null,
        child: top,
      );
    }

    final footer = this.footer;
    final content =
        [
          top,
          if (footer != null) ...[
            ColoredBox(
              // A hairline as quiet as the card's own edge, a touch firmer. 见 docs/openspec/changes/component-system/design.md
              color: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : scheme.onSurface.withValues(alpha: 0.08),
            ).sizedBox(height: 0.5).paddingSymmetric(horizontal: inset),
            tappable(
              DefaultTextStyle.merge(
                    style: AppType.tabular(
                      theme.textTheme.bodySmall!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    child: [
                      footer.expandedFlex(),
                      if (onFooterTap != null) ...[
                        const SizedBox(width: 4),
                        const OverviewChevron(),
                      ],
                    ].row(),
                  )
                  .paddingOnly(top: 8, bottom: 8, right: 12)
                  .constrainedBox(
                    constraints: const BoxConstraints(minHeight: footerHeight),
                  ),
              onFooterTap,
            ),
          ],
        ].column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
        );

    return Pressable(
      // Feedback only: the two parts below own their taps. 见 docs/openspec/changes/component-system/design.md
      enabled: onTap != null || onFooterTap != null,
      child: GlassSurface(
        tier: GlassTier.card,
        borderRadius: AppShape.radiusLg,
        child: Material(
          type: MaterialType.transparency,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedSuperellipseBorder(
            borderRadius: AppShape.radiusLg,
          ),
          child: content,
        ),
      ),
    ).padding(margin);
  }
}

// The footer line of an [OverviewCard]: a status dot centred under the avatar slot, then one line of text lined up with the title. ```dart OverviewFooter(tone: StatusTone.ok, text: '引擎 · 运行中 · DSH 0.2.1') ``` 见 docs/openspec/changes/component-system/design.md
class OverviewFooter extends StatelessWidget {
  const OverviewFooter({
    super.key,
    required this.tone,
    required this.text,
    this.leading,
  });

  final StatusTone tone;
  final String text;

  // Replaces the dot (e.g. a small icon); centred in the avatar column. 见 docs/openspec/changes/component-system/design.md
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return [
      (leading ?? AnimatedStatusDot(tone: tone, size: 8))
          .center()
          .paddingOnly(left: OverviewCard.inset)
          .sizedBox(width: OverviewCard.inset + OverviewCard.avatarSize),
      const SizedBox(width: OverviewCard.gap),
      AnimatedSwitcher(
        duration: duration,
        switchInCurve: AppMotion.std,
        switchOutCurve: AppMotion.std,
        layoutBuilder: (current, previous) =>
            [...previous, ?current].stack(alignment: Alignment.centerLeft),
        child: Text(
          text,
          key: ValueKey(text),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ).expandedFlex(),
    ].row();
  }
}

// The round tinted glyph for an [OverviewCard]'s avatar slot (a tinted pair like the settings row icons, at hub size). 见 docs/openspec/changes/component-system/design.md
class OverviewGlyph extends StatelessWidget {
  const OverviewGlyph(
    this.icon, {
    super.key,
    this.circle,
    this.size = OverviewCard.avatarSize,
  });

  final IconData icon;

  // (底色, 墨色);null 跟随强调色。 见 docs/openspec/changes/component-system/design.md
  final ({Color fill, Color ink})? circle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (:fill, :ink) =
        circle ?? (fill: scheme.primaryContainer, ink: scheme.primary);
    return SizedBox.square(
      dimension: size,
      child: Icon(icon, size: size * 0.46, color: ink),
    ).decoratedBox(
      decoration: ShapeDecoration(color: fill, shape: const CircleBorder()),
    );
  }
}

// Row chevron with its optical correction: the glyph's ink sits 7dp inside its 20dp box on the right, so it is nudged 3dp outward to end where a switch track ends (16dp from the card edge with 12dp row padding). 见 docs/openspec/changes/component-system/design.md
class OverviewChevron extends StatelessWidget {
  const OverviewChevron({super.key});

  // How far the drawn chevron is moved right. 见 docs/openspec/changes/component-system/design.md
  static const nudge = 3.0;

  // Rightmost ink of the 20dp Material chevron inside its box. 见 docs/openspec/changes/component-system/design.md
  static const inkRight = 15.58 / 24 * 20;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(
        AppIcons.disclosure,
        size: 20,
        color: OasxColors.of(context).textTertiary,
      ),
    ).translate(offset: const Offset(nudge, 0));
  }
}
