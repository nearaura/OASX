// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/risk_notice.dart，见 THIRD_PARTY_NOTICES.md。

// Risk notices: what happens before an action that widens what AI may do on its own, or hands it private data. high    每次确认  every time; the main key in the danger colour, nothing to silence it medium  首次确认  until confirmed with 「不再提示」 ticked — ticked by default, so it shows once unless the person unticks it The third tier, 就地说明, is a line next to the control (a tile's subtitle, a page footnote) and needs nothing from here. Deletions keep their centred confirm dialogs: an object with a name and one verb. Both tiers look the same: a sheet (× and back mean no), the question as its title, the consequence in a sentence, one main key that names the action, and 「✦ 不确定？问 AI」 under it where the caller says the guide covers it. OASX 侧没有 dsh-go 的 `riskNoticeStore` 与 `AskAiTopic`:是否已经「不再提示」 由调用方经 [confirmRisk] 的 `isSilenced` / `silence` 决定,「问 AI」 由 `onAsk` 给出。文案随迁入写死(不做 l10n)。 见 docs/openspec/changes/component-system/design.md

import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/component/sheet_title_bar.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/theme.dart';

enum RiskLevel {
  // 每次确认. 见 docs/openspec/changes/component-system/design.md
  high,

  // 首次确认, with 「不再提示」. 见 docs/openspec/changes/component-system/design.md
  medium,
}

// One notice: what it asks, what the main key says. 见 docs/openspec/changes/component-system/design.md
@immutable
class RiskNotice {
  const RiskNotice({
    required this.id,
    required this.level,
    required this.title,
    required this.body,
    required this.action,
  });

  // Stable: 「不再提示」 is stored under it. 见 docs/openspec/changes/component-system/design.md
  final String id;
  final RiskLevel level;

  // The question, read whole (it wraps rather than being cut). 见 docs/openspec/changes/component-system/design.md
  final String title;

  // The consequence, in a sentence. 见 docs/openspec/changes/component-system/design.md
  final String body;

  // The main key: the action itself (「允许读写」), never 「确定」. 见 docs/openspec/changes/component-system/design.md
  final String action;
}

// What the sheet was left with (null: × or back). 见 docs/openspec/changes/component-system/design.md
enum RiskChoice {
  // The main key. 见 docs/openspec/changes/component-system/design.md
  proceed,

  // The main key with 「不再提示」 ticked. 见 docs/openspec/changes/component-system/design.md
  proceedSilenced,

  // 「不确定？问 AI」. 见 docs/openspec/changes/component-system/design.md
  ask,
}

// Shows [notice] (a medium one only until it was silenced) and resolves true to go ahead. 「问 AI」 resolves false after calling [onAsk]. [isSilenced] / [silence] are the caller's persistence for 「不再提示」; without them a medium notice asks every time. 见 docs/openspec/changes/component-system/design.md
Future<bool> confirmRisk(
  BuildContext context,
  RiskNotice notice, {
  FutureOr<bool> Function(String id)? isSilenced,
  FutureOr<void> Function(String id)? silence,
  VoidCallback? onAsk,
}) async {
  if (notice.level == RiskLevel.medium &&
      (await isSilenced?.call(notice.id) ?? false)) {
    return true;
  }
  if (!context.mounted) return false;
  final choice = await showAppSheet<RiskChoice>(
    context: context,
    builder: (_) => RiskNoticeSheet(notice: notice, canAsk: onAsk != null),
  );
  switch (choice) {
    case RiskChoice.proceed:
      return true;
    case RiskChoice.proceedSilenced:
      await silence?.call(notice.id);
      return true;
    case RiskChoice.ask:
      onAsk?.call();
      return false;
    case null:
      return false;
  }
}

// The notice's sheet; pops a [RiskChoice]. 见 docs/openspec/changes/component-system/design.md
class RiskNoticeSheet extends StatefulWidget {
  const RiskNoticeSheet({super.key, required this.notice, this.canAsk = false});

  final RiskNotice notice;

  // Shows 「不确定？问 AI」 (the caller has a question to ask). 见 docs/openspec/changes/component-system/design.md
  final bool canAsk;

  // The main key's height at 1× text (it grows with larger text). 见 docs/openspec/changes/component-system/design.md
  static const buttonHeight = 48.0;

  @override
  State<RiskNoticeSheet> createState() => _RiskNoticeSheetState();
}

class _RiskNoticeSheetState extends State<RiskNoticeSheet> {
  var _silence = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = OasxColors.of(context);
    final notice = widget.notice;
    final high = notice.level == RiskLevel.high;
    return [
          SheetTitleBar(notice.title, maxLines: null),
          SingleChildScrollView(
            child: [
              Text(
                notice.body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ).paddingSymmetric(horizontal: SheetTitleBar.inset),
              if (!high)
                SilenceToggle(
                  value: _silence,
                  onChanged: (v) => setState(() => _silence = v),
                ).paddingOnly(top: 12),
            ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
          ).flex(),
          FilledButton(
            key: const ValueKey('risk-confirm'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(RiskNoticeSheet.buttonHeight),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              backgroundColor: high ? colors.danger : null,
              foregroundColor: high ? colors.onDanger : null,
            ),
            onPressed: () => Navigator.pop(
              context,
              !high && _silence
                  ? RiskChoice.proceedSilenced
                  : RiskChoice.proceed,
            ),
            child: Text(notice.action, textAlign: TextAlign.center),
          ).padding(
            const EdgeInsets.fromLTRB(
              SheetTitleBar.inset,
              20,
              SheetTitleBar.inset,
              0,
            ),
          ),
          if (widget.canAsk)
            TextButton(
              onPressed: () => Navigator.pop(context, RiskChoice.ask),
              child: Text('riskAskAi'.tr()),
            ).center().paddingOnly(top: 6),
          SizedBox(height: widget.canAsk ? 6 : 16),
        ]
        .column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
        )
        .safeArea(top: false);
  }
}

// 「☑ 不再提示」: the box's visible square on the sheet's 20 gutter, the whole line one tap target. 见 docs/openspec/changes/component-system/design.md
class SilenceToggle extends StatelessWidget {
  const SilenceToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  // The compact, shrink-wrapped checkbox is 32 square around its 18 box. 见 docs/openspec/changes/component-system/design.md
  static const boxInset = (32 - 18) / 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
          child: InkWell(
            key: const ValueKey('risk-silence'),
            borderRadius: AppShape.radiusSm,
            onTap: () => onChanged(!value),
            child: [
              Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 4),
              Text(
                'riskSilence'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ).flex(),
            ].row(mainAxisSize: MainAxisSize.min).paddingDirectional(end: 10),
          ),
        )
        .align(alignment: AlignmentDirectional.centerStart)
        .paddingDirectional(
          start: SheetTitleBar.inset - boxInset,
          end: SheetTitleBar.inset,
        );
  }
}
