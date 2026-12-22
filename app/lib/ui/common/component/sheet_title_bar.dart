// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/sheet_title_bar.dart，见 THIRD_PARTY_NOTICES.md。

// The title row of the sheet skeleton: title on the left, a round close key on the right, both centred on one line, 20 in from the sheet's sides like the content below it. 见 docs/openspec/changes/component-system/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/component/sheet_navigator.dart';
import 'package:oasx/ui/themes/app_icons.dart';

// 弹层里的分组小标题字体:**小而淡**。dsh-go 版本放在 `app_sheet.dart` 的 `groupTitleStyle`;OASX 不迁整套弹层外壳,这里单独给出同一份定义。 见 docs/openspec/changes/component-system/design.md
TextStyle groupTitleStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.labelMedium!.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );
}

// Shared title row. Draggable sheets use their handle for dismissal; button-only and standalone headers keep the close key. The title has mirrored insets when no trailing controls remain. OASX 的 `showAppSheet` 没有 dsh-go 的弹层路由与拖把手,这里始终画关闭键; 放在 `SheetNavigator` 里时自动换成返回键。 见 docs/openspec/changes/component-system/design.md
class SheetTitleBar extends StatelessWidget {
  const SheetTitleBar(
    this.title, {
    super.key,
    this.onClose,
    this.actions = const [],
    this.maxLines = 1,
  });

  final String title;
  final List<Widget> actions;

  // Defaults to popping the sheet's route. 见 docs/openspec/changes/component-system/design.md
  final VoidCallback? onClose;

  // One line, cut with an ellipsis, by default. More (null: any number) wraps instead — a question that must be read whole — and the keys line up with the first line. 见 docs/openspec/changes/component-system/design.md
  final int? maxLines;

  // 弹层内容的左右内缩。 见 docs/openspec/changes/component-system/design.md
  static const inset = 20.0;

  // 圆键看得见的直径与可点范围。 见 docs/openspec/changes/component-system/design.md
  static const keySize = 32.0;
  static const _hit = 44.0;
  static const _slack = (_hit - keySize) / 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sheet = SheetNavigator.maybeOf(context);
    final canGoBack = sheet?.canPop ?? false;
    final style = theme.textTheme.titleLarge;
    final wraps = maxLines != 1;
    // Wrapping: the first line's centre and the keys' centre on one level. 见 docs/openspec/changes/component-system/design.md
    var titleTop = 0.0;
    var keyTop = 0.0;
    if (wraps) {
      final line = _lineHeight(context, style);
      titleTop = ((_hit - line) / 2).clamp(0.0, double.infinity);
      keyTop = ((line - _hit) / 2).clamp(0.0, double.infinity);
    }
    Widget key(Widget child) => _withTopInset(child, keyTop);
    return [
          if (canGoBack) ...[
            key(
              SheetIconButton(
                icon: AppIcons.back,
                tooltip: 'commonBack'.tr(),
                onPressed: sheet!.pop,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Semantics(
            header: true,
            child: Text(
              title,
              maxLines: maxLines,
              overflow: wraps ? null : TextOverflow.ellipsis,
              style: style,
            ),
          ).paddingOnly(top: titleTop).expandedFlex(),
          if (actions.isNotEmpty) const SizedBox(width: 8),
          // Keys sit box to box: the 44 hit areas touch, so the 32 circles are 12 apart. 见 docs/openspec/changes/component-system/design.md
          for (final action in actions) key(action),
          key(
            SheetIconButton(
              icon: AppIcons.close,
              tooltip: 'commonClose'.tr(),
              onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            ),
          ),
        ]
        .row(
          crossAxisAlignment: wraps
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
        )
        .constrainedBox(constraints: const BoxConstraints(minHeight: _hit))
        .padding(
          EdgeInsets.fromLTRB(
            canGoBack ? inset - _slack : inset,
            0,
            inset - _slack,
            8,
          ),
        );
  }

  // One line of [style] as [Text] lays it out here. 见 docs/openspec/changes/component-system/design.md
  static double _lineHeight(BuildContext context, TextStyle? style) {
    final base = DefaultTextStyle.of(context);
    final painter = TextPainter(
      text: TextSpan(text: 'Ag', style: base.style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      textHeightBehavior: base.textHeightBehavior,
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}

// Pushed down by [top]; nothing when that is zero (the one-line title bar). 见 docs/openspec/changes/component-system/design.md
Widget _withTopInset(Widget child, double top) =>
    top == 0 ? child : child.paddingOnly(top: top);

// 弹层标题行里的圆钮:32 的淡色圆 + 18 的图标,点击区 44。 见 docs/openspec/changes/component-system/design.md
class SheetIconButton extends StatelessWidget {
  const SheetIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: 44,
          child:
              SizedBox.square(
                dimension: SheetTitleBar.keySize,
                child: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
              ).center().decoratedBox(
                decoration: ShapeDecoration(
                  color: scheme.onSurface.withValues(alpha: dark ? 0.10 : 0.06),
                  shape: const CircleBorder(),
                ),
              ),
        ).gestureDetector(behavior: HitTestBehavior.opaque, onTap: onPressed),
      ),
    );
  }
}

// 弹层里的分组小标题:**小而淡**,与页面、弹层分组卡的组标题同一种字 ([groupTitleStyle]),比内容边再进 8,离下面的内容 8。 ``` 思考深度              ← inset + 8 ((  不思考 ) 低  高  最高 )   ← inset ``` 见 docs/openspec/changes/component-system/design.md
class SheetSectionLabel extends StatelessWidget {
  const SheetSectionLabel(
    this.text, {
    super.key,
    this.inset = SheetTitleBar.inset,
  });

  final String text;

  // The content's side inset the label sits 8 inside of. 见 docs/openspec/changes/component-system/design.md
  final double inset;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: groupTitleStyle(context),
      ),
    ).padding(EdgeInsets.fromLTRB(inset + 8, 4, inset + 8, 8));
  }
}
