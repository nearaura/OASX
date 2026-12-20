// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/row_marks.dart，见 THIRD_PARTY_NOTICES.md。

// The trailing marks of a list or settings row besides the chevron (`OverviewChevron`): the ✓ of a picked row and the ⌄ of a row that unfolds in place. Each is placed by its ink, not its glyph box, so it ends on the row's 16dp right edge — where a chevron's ink, a switch track, a value or a status dot ends. 见 docs/openspec/changes/component-system/design.md

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/theme.dart';

// 选中行的 ✓,放进 `ListPageRow.trailing`。 20 号 `check_rounded` 的笔画右边空 2.85,往外挪这么多,笔画就和箭头、 数值收在同一条右边线上。没选中的行传 `RowCheck(visible: false)`,占住 同样的宽度,前面的元信息列不跳。 见 docs/openspec/changes/component-system/design.md
class RowCheck extends StatelessWidget {
  const RowCheck({super.key, this.visible = true});

  final bool visible;

  static const size = 20.0;

  // Blank right of the glyph's ink (`check_rounded`: path max x 20.58 of 24). 见 docs/openspec/changes/component-system/design.md
  static const nudge = (24 - 20.58) / 24 * size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: visible
        ? Transform.translate(
            offset: const Offset(nudge, 0),
            child: Icon(
              AppIcons.selected,
              size: size,
              color: Theme.of(context).colorScheme.primary,
            ),
          )
        : null,
  );
}

// 原地展开的行尾 ⌄:[open] 时转半圈。 布局宽度只算笔画(20 号 `expand_more_rounded` 两侧各空 5.35),所以行的 右内边距量到的就是笔画的右缘,和状态点、数值、箭头的右缘对齐。 见 docs/openspec/changes/component-system/design.md
class RowExpandArrow extends StatelessWidget {
  const RowExpandArrow({super.key, required this.open});

  final bool open;

  static const size = 20.0;

  // Width of the glyph's ink (`expand_more_rounded`: x 6.42–17.58 of 24). The glyph is mirror-symmetric, so turning it keeps the ink in place. 见 docs/openspec/changes/component-system/design.md
  static const inkWidth = (17.58 - 6.42) / 24 * size;

  @override
  Widget build(BuildContext context) => OverflowBox(
    minWidth: size,
    maxWidth: size,
    child: AnimatedRotation(
      turns: open ? 0.5 : 0,
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.std,
      child: Icon(
        AppIcons.expand,
        size: size,
        color: OasxColors.of(context).textTertiary,
      ),
    ),
  ).sizedBox(width: inkWidth, height: size);
}
