// SPDX-FileCopyrightText: 2026 CikeSeven 及 dsh-go 贡献者
// SPDX-License-Identifier: AGPL-3.0
// 迁入自 dsh-go 的 ui/common/discard_guard.dart，见 THIRD_PARTY_NOTICES.md。

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/themes/theme.dart';

// Wraps an edit page: while [isDirty], back (button, gesture or a notification popping back to the chat) asks 「放弃修改？」 first. [listenable] is what the page's edits notify through (its text fields); edits made with `setState` rebuild the guard with the page. dsh-go 版本还通过 `SheetDismissScope` 拦住"把弹层拖走"；OASX 的 `showAppSheet` 没有那套路由，这一层依赖已去掉，只保留返回/手势/通知弹回。 见 docs/openspec/changes/component-system/design.md
class DiscardGuard extends StatefulWidget {
  const DiscardGuard({
    super.key,
    required this.listenable,
    required this.isDirty,
    required this.child,
  });

  final Listenable listenable;
  final bool Function() isDirty;
  final Widget child;

  static final _guards = <_DiscardGuardState>{};
  static Future<bool>? _asking;

  // True when nothing open has unsaved edits, or the person chose 「放弃」. 见 docs/openspec/changes/component-system/design.md
  static Future<bool> confirmLeave(BuildContext context) {
    if (!_guards.any((guard) => guard.widget.isDirty())) {
      return Future.value(true);
    }
    return _confirm(context);
  }

  // One dialog at a time: a second ask while it is up gets the same answer. 见 docs/openspec/changes/component-system/design.md
  static Future<bool> _confirm(BuildContext context) =>
      _asking ??= _ask(context).whenComplete(() => _asking = null);

  static Future<bool> _ask(BuildContext context) async {
    final discard = await showAppDialog<bool>(
      context: context,
      builder: (dialog) =>
          [
            Text(
              'discardTitle'.tr(),
              style: Theme.of(dialog).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text('discardKeepEditing'.tr()),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: OasxColors.of(dialog).danger,
                    foregroundColor: OasxColors.of(dialog).onDanger,
                  ),
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text('discardConfirm'.tr()),
                ),
              ],
            ),
          ].column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
          ),
    );
    return discard ?? false;
  }

  @override
  State<DiscardGuard> createState() => _DiscardGuardState();
}

class _DiscardGuardState extends State<DiscardGuard> {
  @override
  void initState() {
    super.initState();
    DiscardGuard._guards.add(this);
  }

  @override
  void dispose() {
    DiscardGuard._guards.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.listenable,
    child: widget.child,
    builder: (context, child) => PopScope<Object?>(
      canPop: !widget.isDirty(),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await DiscardGuard._confirm(context) && context.mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: child!,
    ),
  );
}
