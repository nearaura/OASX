// 设置页的行与卡片：行高 52 / 64、左右 16、图标 32、卡内 2dp 间隔，都和 dsh-Go 的设置页 一致。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oasx/themes/surfaces.dart';
import 'package:oasx/ui/common/component/option_hover.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/glass.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/semantic_colors.dart';
import 'package:oasx/ui/themes/theme_style.dart';

// 设置页的分组间距：分组之间 24。 见 docs/openspec/changes/add-wallpaper-background/design.md
const kSettingsGroupMargin = EdgeInsets.only(bottom: 24);

// 设置行共用的尺寸。 见 docs/openspec/changes/add-wallpaper-background/design.md
abstract final class SettingsMetrics {
  // 卡片边缘 → 图标 / 文字，以及 → 开关轨道、箭头。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const inset = 16.0;

  // 行尾有开关或箭头时的右内边距。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const trailingPad = 12.0;

  static const icon = 32.0;
  static const iconGap = 12.0;
  static const rowHeight = 52.0;
  static const rowHeightTwoLine = 64.0;
}

// 设置行的标题字：正文 14 档。 见 docs/openspec/changes/add-wallpaper-background/design.md
TextStyle? settingsTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium;

// 三级文字色；没有 OasxColors 时退回主题的次级色，便于单独挂载设置页测试。 见 docs/openspec/changes/add-wallpaper-background/design.md
Color _tertiaryColor(BuildContext context) =>
    Theme.of(context).extension<OasxColors>()?.textTertiary ??
    Theme.of(context).colorScheme.onSurfaceVariant;

// 分组小标题：labelLarge + 三级文字色。 见 docs/openspec/changes/add-wallpaper-background/design.md
TextStyle? groupTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: _tertiaryColor(context));

// 一组设置：小标题 + 一张 card + 可选脚注。 见 docs/openspec/changes/add-wallpaper-background/design.md
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    this.title,
    required this.children,
    this.footer,
    this.margin = kSettingsGroupMargin,
  });

  final String? title;
  final List<Widget> children;
  final Widget? footer;
  final EdgeInsetsGeometry margin;

  static const footerGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardShape = OasxThemeStyle.of(context).cardShape();
    return [
          if (title case final title?)
            Semantics(
              header: true,
              child: Text(title, style: groupTitleStyle(context)),
            ).paddingOnly(left: 8, right: 8, bottom: 8),
          GlassSurface(
            tier: GlassTier.card,
            shape: cardShape,
            child: Material(
              type: MaterialType.transparency,
              clipBehavior: Clip.antiAlias,
              shape: cardShape,
              child: [
                for (final (index, child) in children.indexed)
                  OptionHoverSurface(
                    padding: EdgeInsets.only(
                      top: index == 0 ? 4 : 1,
                      bottom: index == children.length - 1 ? 4 : 1,
                    ),
                    child: child,
                  ),
              ].column(mainAxisSize: MainAxisSize.min),
            ),
          ),
          if (footer case final footer?)
            DefaultTextStyle.merge(
              style: theme.textTheme.bodySmall?.copyWith(
                color: _tertiaryColor(context),
                height: 1.55,
              ),
              child: footer,
            ).paddingOnly(left: 8, top: footerGap, right: 8),
        ]
        .column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
        )
        .padding(margin);
  }
}

// 一行：图标 · 标题（可带副标题）· 值 · 开关 / 箭头。 见 docs/openspec/changes/add-wallpaper-background/design.md
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.icon,
    this.trailing,
    this.onTap,
    this.chevron,
    this.selected = false,
  });

  final String title;
  final String? subtitle;

  // 左侧 32dp 图标位里的线性图标。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final IconData? icon;

  // 右侧的当前值，次级文字色。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final Widget? value;

  // 替换箭头；开关这类整行可点的控件放在这里。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final Widget? trailing;
  final VoidCallback? onTap;

  // 缺省：有 [onTap]、没有 [trailing] 且未选中时画箭头。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final bool? chevron;

  // 选中行（主题包列表等），用主色对勾表示。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final resolvedTrailing =
        trailing ??
        (selected
            ? Icon(AppIcons.selected, size: 18, color: scheme.primary)
            : null);
    final showChevron = chevron ?? (onTap != null && resolvedTrailing == null);
    final endsInGlyph = showChevron || resolvedTrailing != null;
    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      hoverColor: OptionHoverSurface.disablesRowHoverOf(context)
          ? Colors.transparent
          : null,
      highlightColor: scheme.onSurface.withValues(alpha: 0.05),
      child:
          [
                if (icon case final icon?) ...[
                  Icon(icon, size: 20, color: scheme.onSurfaceVariant).sizedBox(
                    width: SettingsMetrics.icon,
                    height: SettingsMetrics.icon,
                  ),
                  SettingsMetrics.iconGap.gapHorizontal,
                ],
                [
                      Text(
                        title,
                        style: settingsTitleStyle(context)
                            ?.copyWith(color: scheme.onSurface),
                      ),
                      if (subtitle case final sub?) ...[
                        1.0.gapVertical,
                        Text(
                          sub,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _tertiaryColor(context),
                          ),
                        ),
                      ],
                    ]
                    .column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                    )
                    .expandedFlex(1),
                if (value case final value?) ...[
                  12.0.gapHorizontal,
                  DefaultTextStyle.merge(
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    child: value,
                  ),
                ],
                if (resolvedTrailing != null) ...[
                  8.0.gapHorizontal,
                  SwitchTheme(
                    data: SwitchTheme.of(context).copyWith(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: resolvedTrailing,
                  ),
                ],
                if (showChevron) ...[4.0.gapHorizontal, const _Chevron()],
              ]
              .row()
              .paddingOnly(
                left: SettingsMetrics.inset,
                top: 6,
                right: endsInGlyph
                    ? SettingsMetrics.trailingPad
                    : SettingsMetrics.inset,
                bottom: 6,
              )
              .constrained(
                minHeight: subtitle == null
                    ? SettingsMetrics.rowHeight
                    : SettingsMetrics.rowHeightTwoLine,
              ),
    );
  }
}

// 一行开关；整行可点，开关轨道收掉多余点击区，行高与其他设置行一致。 见 docs/openspec/changes/add-wallpaper-background/design.md
class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    void change(bool next) {
      if (AppMotion.fluid(context)) {
        unawaited(HapticFeedback.selectionClick());
      }
      onChanged?.call(next);
    }

    return MergeSemantics(
      child: SettingsTile(
        title: title,
        subtitle: subtitle,
        icon: icon,
        onTap: onChanged == null ? null : () => change(!value),
        trailing: Switch.adaptive(
          value: value,
          onChanged: onChanged == null ? null : change,
        ),
        chevron: false,
      ),
    );
  }
}

// 标题和值一行，滑杆在下面；值 0–1，1% 一档。 见 docs/openspec/changes/add-wallpaper-background/design.md
class SettingsSliderTile extends StatelessWidget {
  const SettingsSliderTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
    this.steps = defaultSteps,
    this.label = percent,
  });

  final String title;
  final String? subtitle;

  // 0–1。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final int steps;
  final String Function(double value) label;

  static const defaultSteps = 100;

  // `0.3` 读作 `30%`。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static String percent(double v) => '${(v * 100).round()}%';

  double _snap(double v) => (v * steps).round() / steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final v = value.clamp(0.0, 1.0);
    final semanticsLabel = subtitle == null ? title : '$title，$subtitle';
    return MergeSemantics(
      child:
          [
                ExcludeSemantics(
                  child:
                      [
                        [
                          Text(
                            title,
                            style: settingsTitleStyle(context),
                          ).expandedFlex(1),
                          12.0.gapHorizontal,
                          Text(
                            label(v),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ].row(),
                        if (subtitle case final sub?) ...[
                          1.0.gapVertical,
                          Text(
                            sub,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _tertiaryColor(context),
                            ),
                          ),
                        ],
                      ].column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                      ),
                ),
                10.0.gapVertical,
                Semantics(
                  label: semanticsLabel,
                  child: Slider(
                    value: v,
                    padding: EdgeInsets.zero,
                    activeColor: scheme.onSurfaceVariant,
                    inactiveColor: scheme.onSurface.withValues(alpha: 0.1),
                    semanticFormatterCallback: label,
                    onChanged: (raw) {
                      final next = _snap(raw);
                      if (next == _snap(v)) return;
                      unawaited(HapticFeedback.selectionClick());
                      onChanged(next);
                    },
                    onChangeEnd: (raw) => onChangeEnd(_snap(raw)),
                  ),
                ),
              ]
              .column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
              )
              .paddingOnly(
                left: SettingsMetrics.inset,
                top: 14,
                right: SettingsMetrics.inset,
                bottom: 14,
              ),
    );
  }
}

// 行尾箭头，向右挪 3dp，让箭头末端和开关轨道对齐。 见 docs/openspec/changes/add-wallpaper-background/design.md
class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(3, 0),
    child: ExcludeSemantics(
      child: Icon(
        AppIcons.disclosure,
        size: 20,
        color: _tertiaryColor(context),
      ),
    ),
  );
}
