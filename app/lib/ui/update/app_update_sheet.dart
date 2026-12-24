import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/component/sheet_title_bar.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/star_project_link.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

Future<void> showAppUpdateSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (_) => const AppUpdateSheet(),
);

class AppUpdateSheet extends ConsumerWidget {
  const AppUpdateSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(appUpdateProvider);
    final state = value.asData?.value;
    if (state == null) {
      return [
        SheetTitleBar('updateSheetTitle'.tr()),
        if (value.hasError)
          Text('aboutStatusUnavailable'.tr()).paddingAll(20)
        else
          const CircularProgressIndicator().paddingAll(32),
      ].column(mainAxisSize: MainAxisSize.min);
    }
    final candidate = state.candidate;
    final title = candidate == null
        ? 'updateSheetTitle'.tr()
        : state.preferences.lastCheckSucceeded
        ? 'updateSheetNewVersion'.tr()
        : 'updateSheetUnavailableTitle'.tr();
    return [
          SheetTitleBar(title),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: [
              _InfoRow(
                label: 'updateCurrentVersion'.tr(),
                value: state.currentVersion.toString(),
              ),
              if (candidate != null) ...[
                10.0.gapVertical,
                _InfoRow(
                  label: 'updateTargetVersion'.tr(),
                  value: candidate.version.toString(),
                ),
                10.0.gapVertical,
                _InfoRow(
                  label: 'updateSize'.tr(),
                  value: _formatBytes(candidate.primaryAsset?.size),
                ),
                10.0.gapVertical,
                _InfoRow(
                  label: 'updateSource'.tr(),
                  value: candidate.release.sourceId.isEmpty
                      ? 'updateSourceUnknown'.tr()
                      : candidate.release.sourceId,
                ),
              ],
              if (state.failure != null) ...[
                16.0.gapVertical,
                _NoticeText(
                  icon: Icons.error_outline,
                  title: _failureText(state.failure!),
                  detail: state.failure!.detail,
                ),
              ],
              if (state.phase == AppUpdatePhase.downloading ||
                  state.phase == AppUpdatePhase.verifying ||
                  state.phase == AppUpdatePhase.installing) ...[
                18.0.gapVertical,
                LinearProgressIndicator(
                  value: state.phase == AppUpdatePhase.downloading
                      ? state.downloadFraction
                      : null,
                ),
                8.0.gapVertical,
                Text(
                  _progressText(state),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (state.phase == AppUpdatePhase.downloading &&
                    state.downloadProgress?.total != null) ...[
                  4.0.gapVertical,
                  Text(
                    'updateDownloadProgress'
                        .tr()
                        .replaceAll(
                          '{received}',
                          _formatBytes(state.downloadProgress!.received),
                        )
                        .replaceAll(
                          '{total}',
                          _formatBytes(state.downloadProgress!.total),
                        ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (state.phase == AppUpdatePhase.downloading) ...[
                  4.0.gapVertical,
                  Text(
                    'updateBackgroundHint'.tr(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
              if (state.phase == AppUpdatePhase.ready) ...[
                16.0.gapVertical,
                _NoticeText(
                  icon: Icons.check_circle_outline,
                  title: 'updateReady'.tr(),
                ),
              ],
              if (state.phase == AppUpdatePhase.permissionRequired) ...[
                16.0.gapVertical,
                _NoticeText(
                  icon: Icons.info_outline,
                  title: 'updatePermissionRequired'.tr(),
                  detail: 'updatePermissionHint'.tr(),
                ),
              ],
              if (state.phase == AppUpdatePhase.installUnknown) ...[
                16.0.gapVertical,
                _NoticeText(
                  icon: Icons.report_problem_outlined,
                  title: 'updateInstallUnknown'.tr(),
                ),
              ],
              if (candidate != null) ...[
                18.0.gapVertical,
                Text(
                  'updateReleaseNotes'.tr(),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                8.0.gapVertical,
                Text(
                  candidate.release.notes.trim().isEmpty
                      ? 'updateNoNotes'.tr()
                      : candidate.release.notes,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(height: 1.55),
                ),
              ] else if (state.phase == AppUpdatePhase.idle &&
                  state.failure == null) ...[
                16.0.gapVertical,
                Text(
                  'updateNoCandidate'.tr(),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (state.ignored) ...[
                16.0.gapVertical,
                Text(
                  'updateIgnored'.tr(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ].column(crossAxisAlignment: CrossAxisAlignment.stretch),
          ).flex(),
          _Footer(
            state: state,
            onPrimary: () => _primaryAction(context, ref, state),
            onSecondary: () => _secondaryActions(context, ref, state),
            onStar: () => openStarProject(ref, context, finish: false),
            onIgnore: () => _ignore(ref, state),
            onUnignore: () =>
                ref.read(appUpdateProvider.notifier).unignoreCurrent(),
            onReleasePage: () =>
                ref.read(appUpdateProvider.notifier).openReleasePage(),
            onClose: () => Navigator.of(context).maybePop(),
          ),
        ]
        .column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
        )
        .constrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
        );
  }

  Future<void> _primaryAction(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
  ) async {
    final notifier = ref.read(appUpdateProvider.notifier);
    switch (state.phase) {
      case AppUpdatePhase.idle:
        if (state.candidate == null) {
          final result = await notifier.check(manual: true);
          if (!context.mounted) return;
          if (result == AppUpdateCheckResult.upToDate) {
            showFeedback(context, 'aboutUpToDate'.tr());
          }
          return;
        }
        if (state.failure != null) {
          await _retry(context, ref, state);
        } else {
          await notifier.startDownload();
        }
      case AppUpdatePhase.checking:
      case AppUpdatePhase.verifying:
      case AppUpdatePhase.installing:
      case AppUpdatePhase.installUnknown:
        return;
      case AppUpdatePhase.downloading:
        Navigator.of(context).maybePop();
      case AppUpdatePhase.ready:
        await notifier.install();
      case AppUpdatePhase.permissionRequired:
        await notifier.requestInstallPermission();
    }
  }

  Future<void> _retry(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
  ) async {
    final notifier = ref.read(appUpdateProvider.notifier);
    if (state.candidate == null) {
      await notifier.check(manual: true);
      return;
    }
    final kind = state.failure?.kind;
    if (kind == AppUpdateFailureKind.download ||
        kind == AppUpdateFailureKind.verification ||
        kind == AppUpdateFailureKind.diskSpace ||
        kind == AppUpdateFailureKind.install) {
      await notifier.startDownload();
    } else {
      await notifier.check(manual: true);
    }
  }

  void _secondaryActions(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
  ) {
    final notifier = ref.read(appUpdateProvider.notifier);
    switch (state.phase) {
      case AppUpdatePhase.downloading:
        notifier.cancelDownload();
      case AppUpdatePhase.permissionRequired:
        notifier.cancelPermissionRequest();
        Navigator.of(context).maybePop();
      case AppUpdatePhase.idle:
      case AppUpdatePhase.checking:
      case AppUpdatePhase.verifying:
      case AppUpdatePhase.installing:
      case AppUpdatePhase.installUnknown:
        Navigator.of(context).maybePop();
      case AppUpdatePhase.ready:
        Navigator.of(context).maybePop();
    }
  }

  Future<void> _ignore(WidgetRef ref, AppUpdateState state) async {
    if (state.candidate == null) return;
    if (state.ignored) {
      await ref.read(appUpdateProvider.notifier).unignoreCurrent();
    } else {
      await ref.read(appUpdateProvider.notifier).ignoreCurrent();
    }
  }

  String _progressText(AppUpdateState state) {
    final fraction = state.downloadFraction;
    if (state.phase == AppUpdatePhase.verifying) {
      return 'updateVerifying'.tr();
    }
    if (state.phase == AppUpdatePhase.installing) {
      return 'updateInstalling'.tr();
    }
    if (fraction != null) {
      return 'updateDownloadingPercent'.tr().replaceAll(
        '{percent}',
        '${(fraction * 100).round()}',
      );
    }
    return 'updateDownloading'.tr();
  }

  String _failureText(AppUpdateFailure failure) {
    return switch (failure.kind) {
      AppUpdateFailureKind.network => 'updateErrorNetwork'.tr(),
      AppUpdateFailureKind.malformed => 'updateErrorMalformed'.tr(),
      AppUpdateFailureKind.signature => 'updateErrorSignature'.tr(),
      AppUpdateFailureKind.unsupported => 'updateErrorUnsupported'.tr(),
      AppUpdateFailureKind.diskSpace => 'updateErrorDiskSpace'.tr(),
      AppUpdateFailureKind.download => 'updateErrorDownload'.tr(),
      AppUpdateFailureKind.verification => 'updateErrorVerification'.tr(),
      AppUpdateFailureKind.install => 'updateErrorInstall'.tr(),
      AppUpdateFailureKind.storage => 'updateErrorStorage'.tr(),
      AppUpdateFailureKind.unknown => 'updateErrorUnknown'.tr(),
    };
  }

  String _formatBytes(int? size) {
    if (size == null || size < 0) return 'updateSizeUnknown'.tr();
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = size.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final digits = unit == 0 ? 0 : (value >= 100 ? 0 : 1);
    return '${value.toStringAsFixed(digits)} ${units[unit]}';
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.state,
    required this.onPrimary,
    required this.onSecondary,
    required this.onStar,
    required this.onIgnore,
    required this.onUnignore,
    required this.onReleasePage,
    required this.onClose,
  });

  final AppUpdateState state;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;
  final VoidCallback onStar;
  final VoidCallback onIgnore;
  final VoidCallback onUnignore;
  final VoidCallback onReleasePage;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final primaryLabel = _primaryLabel();
    final primaryEnabled = _primaryEnabled();
    final showReleasePage =
        state.failure?.kind == AppUpdateFailureKind.signature ||
        state.failure?.kind == AppUpdateFailureKind.verification ||
        state.failure?.kind == AppUpdateFailureKind.malformed ||
        state.failure?.kind == AppUpdateFailureKind.unsupported;
    return [
          [
            TextButton(
              onPressed: onStar,
              child: Text('starPromptSettingsRow'.tr()),
            ),
            if (state.phase == AppUpdatePhase.downloading)
              TextButton(
                onPressed: onSecondary,
                child: Text('updateCancelDownload'.tr()),
              ),
            if (state.phase == AppUpdatePhase.permissionRequired)
              TextButton(
                onPressed: onSecondary,
                child: Text('updateLater'.tr()),
              ),
            if (state.phase != AppUpdatePhase.downloading &&
                state.phase != AppUpdatePhase.permissionRequired)
              TextButton(onPressed: onClose, child: Text('updateLater'.tr())),
            if (state.candidate != null && state.phase == AppUpdatePhase.idle)
              TextButton(
                onPressed: state.ignored ? onUnignore : onIgnore,
                child: Text(
                  state.ignored
                      ? 'updateUnignoreVersion'.tr()
                      : 'updateIgnoreVersion'.tr(),
                ),
              ),
            if (showReleasePage)
              TextButton(
                onPressed: onReleasePage,
                child: Text('updateOpenReleasePage'.tr()),
              ),
          ].toWrap(spacing: 4, runSpacing: 4, alignment: WrapAlignment.center),
          8.0.gapVertical,
          FilledButton(
            onPressed: primaryEnabled ? onPrimary : null,
            child: Text(primaryLabel),
          ),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.stretch)
        .padding(const EdgeInsets.fromLTRB(20, 8, 20, 4));
  }

  String _primaryLabel() {
    if (state.phase == AppUpdatePhase.idle) {
      if (state.failure != null) return 'updateRetry'.tr();
      if (state.candidate == null) return 'aboutCheckUpdate'.tr();
      return 'updateUpdateNow'.tr();
    }
    return switch (state.phase) {
      AppUpdatePhase.checking => 'updateChecking'.tr(),
      AppUpdatePhase.downloading => 'updateBackgroundDownload'.tr(),
      AppUpdatePhase.verifying => 'updateVerifying'.tr(),
      AppUpdatePhase.ready => 'updateInstallNow'.tr(),
      AppUpdatePhase.installing => 'updateInstalling'.tr(),
      AppUpdatePhase.permissionRequired => 'updateOpenPermission'.tr(),
      AppUpdatePhase.installUnknown => 'updateInstallUnknown'.tr(),
      AppUpdatePhase.idle => 'updateUpdateNow'.tr(),
    };
  }

  bool _primaryEnabled() =>
      state.phase == AppUpdatePhase.idle ||
      state.phase == AppUpdatePhase.downloading ||
      state.phase == AppUpdatePhase.ready ||
      state.phase == AppUpdatePhase.permissionRequired;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
      Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ).sizedWidth(88),
      12.0.gapHorizontal,
      Text(
        value,
        style: theme.textTheme.bodyMedium,
        textAlign: TextAlign.end,
      ).expandedFlex(),
    ].row(crossAxisAlignment: CrossAxisAlignment.start);
  }
}

class _NoticeText extends StatelessWidget {
  const _NoticeText({required this.icon, required this.title, this.detail});

  final IconData icon;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return [
      Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
      10.0.gapHorizontal,
      [
            Text(title, style: theme.textTheme.bodyMedium),
            if (detail case final detail? when detail.isNotEmpty) ...[
              4.0.gapVertical,
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ]
          .column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
          )
          .expandedFlex(),
    ].row(crossAxisAlignment: CrossAxisAlignment.start);
  }
}
