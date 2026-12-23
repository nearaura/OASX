import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/component/discard_guard.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/component/progress_halo.dart';
import 'package:oasx/ui/common/component/sheet_navigator.dart';
import 'package:oasx/ui/common/component/sheet_title_bar.dart';
import 'package:oasx/ui/common/component/smooth_size.dart';
import 'package:oasx/ui/common/component/undo_notice_window.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryFeedbackRoute')
class ComponentFeedbackView extends StatefulWidget {
  const ComponentFeedbackView({super.key});

  static const path = 'componentfeedbackview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_feedback',
      label: 'menuComponentFeedback'.tr(),
      title: 'menuComponentFeedback'.tr(),
    ),
  };

  @override
  State<ComponentFeedbackView> createState() => _ComponentFeedbackViewState();
}

class _ComponentFeedbackViewState extends State<ComponentFeedbackView> {
  final _edits = TextEditingController();
  final _log = <String>[];
  double? _progress = 0.65;
  var _grown = false;

  @override
  void dispose() {
    _edits.dispose();
    super.dispose();
  }

  void _note(String line) => setState(() {
    _log.insert(0, line);
    if (_log.length > 4) _log.removeLast();
  });

  Future<void> _undoDemo() async {
    final messenger = ScaffoldMessenger.of(context);
    final intent = reserveUndoNotice(messenger);
    final closed = Completer<void>();
    var undone = false;
    var committed = false;
    final lease = intent.claim(
      identity: Object(),
      canUndo: () => !undone && !committed,
      cancel: () => undone = true,
      commit: () {
        committed = true;
        return true;
      },
      windowClosed: closed.future,
    );
    if (lease == null) {
      _note('galleryUndoBusy'.tr());
      return;
    }
    // 撤销窗口演示依赖 SnackBar 的 closed/close，保留原生调用。 feedback-boundary: allow-undo 见 docs/openspec/changes/component-system/design.md$7
    final notice = messenger.showSnackBar(
      SnackBar(
        content: Text('galleryUndoArchived'.tr()),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'galleryUndoAction'.tr(),
          onPressed: () {
            undone = true;
            if (!closed.isCompleted) closed.complete();
            _note('galleryUndone'.tr());
          },
        ),
      ),
    );
    lease.attach(messenger, notice);
    unawaited(
      notice.closed.then((_) {
        if (!closed.isCompleted) closed.complete();
      }),
    );
    _note('galleryArchivedWaiting'.tr());
  }

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: 'menuComponentFeedback'.tr(),
    intro: 'galleryFeedbackIntro'.tr(),
    sections: [
      ComponentShowcaseSection(
        title: 'showFeedback',
        note: 'galleryFeedbackNoteShow'.tr(),
        children: [
          [
            FilledButton.tonal(
              onPressed: () => showFeedback(context, 'feedbackSaved'.tr()),
              child: Text('galleryFeedbackNormal'.tr()),
            ),
            FilledButton.tonal(
              onPressed: () => showFeedback(
                context,
                'galleryFeedbackDeleted'.tr(),
                action: FeedbackAction(
                  label: 'galleryUndoAction'.tr(),
                  onTap: () => _note('galleryUndoDeletedNote'.tr()),
                ),
              ),
              child: Text('galleryFeedbackWithUndo'.tr()),
            ),
          ].row(spacing: 8),
          Text(
            'galleryFeedbackDurationLine'
                .tr()
                .replaceAll(
                  '{first}',
                  '${feedbackDurationFor('feedbackSaved'.tr()).inMilliseconds}',
                )
                .replaceAll(
                  '{second}',
                  '${feedbackDurationFor('galleryFeedbackLongMessage'.tr()).inMilliseconds}',
                ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'UndoNoticeWindow',
        note: 'galleryFeedbackNoteUndo'.tr(),
        children: [
          FilledButton.tonal(
            onPressed: _undoDemo,
            child: Text('galleryDemoUndoWindow'.tr()),
          ),
          for (final line in _log)
            Text(line, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      ComponentShowcaseSection(
        title: 'DiscardGuard',
        note: 'galleryFeedbackNoteDiscard'.tr(),
        children: [
          DiscardGuard(
            listenable: _edits,
            isDirty: () => _edits.text.isNotEmpty,
            child: TextField(
              controller: _edits,
              decoration: InputDecoration(
                labelText: 'galleryDiscardFieldLabel'.tr(),
                isDense: true,
              ),
            ),
          ),
          FilledButton.tonal(
            onPressed: () async {
              final leave = await DiscardGuard.confirmLeave(context);
              if (context.mounted) {
                _note(
                  leave
                      ? 'galleryLeaveAllowed'.tr()
                      : 'galleryLeaveStayed'.tr(),
                );
              }
            },
            child: Text('galleryTryLeave'.tr()),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'EmptyView',
        note: 'galleryFeedbackNoteEmpty'.tr(),
        children: [
          EmptyView(
            icon: Icons.schedule,
            title: 'galleryEmptyAutomationTitle'.tr(),
            message: 'galleryEmptyAutomationMessage'.tr(),
            actionLabel: 'galleryEmptyCreate'.tr(),
            onAction: () => _note('galleryEmptyCreate'.tr()),
          ),
          EmptyView(
            icon: Icons.wifi_off,
            title: 'galleryEmptyOfflineTitle'.tr(),
            message: 'galleryEmptyOfflineMessage'.tr(),
            compact: true,
          ),
          EmptyView(
            art: const Icon(Icons.extension_outlined, size: 40),
            title: 'galleryEmptyArtTitle'.tr(),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ProgressHalo',
        note: 'galleryFeedbackNoteHalo'.tr(),
        children: [
          [
            ProgressHalo(
              value: _progress,
              child: Text('${(_progress! * 100).round()}%'),
            ),
            const SizedBox(width: 16),
            const ProgressHalo(size: 96, strokeWidth: 3),
          ].row(),
          [
            TextButton(
              onPressed: () => setState(() {
                _progress = _progress == null ? 0.65 : null;
              }),
              child: Text(
                _progress == null
                    ? 'galleryHaloToDeterminate'.tr()
                    : 'galleryHaloToIndeterminate'.tr(),
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _progress = ((_progress ?? 0) + 0.2).clamp(0.0, 1.0);
              }),
              child: Text('galleryHaloAdd'.tr()),
            ),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SmoothSize',
        note: 'galleryFeedbackNoteSmooth'.tr(),
        children: [
          SmoothSize(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.std,
            child: Text(
              _grown
                  ? 'gallerySmoothExpanded'.tr()
                  : 'gallerySmoothCollapsed'.tr(),
            ).center().sizedBox(height: _grown ? 96 : 40),
          ).container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.05),
              borderRadius: AppShape.radiusSm,
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _grown = !_grown),
            child: Text('gallerySmoothToggle'.tr()),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'showAppSheet / SheetNavigator / SheetTitleBar',
        note: 'galleryFeedbackNoteSheet'.tr(),
        children: [
          FilledButton.tonal(
            onPressed: () => showAppSheet<void>(
              context: context,
              builder: (context) =>
                  SheetNavigator(root: (_) => const _SheetDemoRoot()),
            ),
            child: Text('gallerySheetOpen'.tr()),
          ),
        ],
      ),
    ],
  );
}

class _SheetDemoRoot extends StatelessWidget {
  const _SheetDemoRoot();

  @override
  Widget build(BuildContext context) {
    final sheet = SheetNavigator.of(context);
    return [
      SheetTitleBar('gallerySheetTitle'.tr()),
      [
        SheetSectionLabel('gallerySheetGroup'.tr()),
        Text('gallerySheetTitleNote'.tr())
            .paddingDirectional(horizontal: SheetTitleBar.inset, vertical: 8),
        FilledButton.tonal(
          onPressed: () => sheet.push((_) => const _SheetDemoPage()),
          child: Text('gallerySheetNext'.tr()),
        ).paddingDirectional(horizontal: SheetTitleBar.inset),
      ].column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
      ),
    ].column(mainAxisSize: MainAxisSize.min, spacing: 4);
  }
}

class _SheetDemoPage extends StatelessWidget {
  const _SheetDemoPage();

  @override
  Widget build(BuildContext context) => [
    SheetTitleBar(
      'gallerySheetSecondTitle'.tr(),
      actions: [
        SheetIconButton(
          icon: Icons.check,
          tooltip: 'commonDone'.tr(),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
    Text('gallerySheetSecondBody'.tr())
        .paddingDirectional(horizontal: SheetTitleBar.inset, vertical: 8),
  ].column(mainAxisSize: MainAxisSize.min, spacing: 4);
}
