import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/state/update/update_sheet_presenter.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/star_project_link.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/update/about_metadata.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage(name: 'AboutRoute')
class AboutView extends ConsumerWidget {
  const AboutView({super.key});

  static const path = 'settings/aboutview';
  static final routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'about',
      label: 'menuSettingsAbout'.tr(),
      title: 'menuSettingsAbout'.tr(),
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider).asData?.value;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: 'aboutSectionApp'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.info,
              title: 'aboutVersion'.tr(),
              value: Text(
                state?.currentVersion.toString() ??
                    'aboutVersionUnavailable'.tr(),
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        if (state != null && state.checkable)
          SettingsSection(
            title: 'aboutSectionUpdate'.tr(),
            children: [
              SettingsTile(
                icon: AppIcons.checkUpdate,
                title: 'aboutCheckUpdate'.tr(),
                value:
                    Text(
                      _statusText(state),
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ).constrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                    ),
                onTap: state.phase == AppUpdatePhase.checking
                    ? null
                    : () => _check(context, ref, state),
              ),
              SettingsSwitchTile(
                icon: AppIcons.autoUpdate,
                title: 'aboutAutoCheck'.tr(),
                value: state.preferences.autoCheck,
                onChanged: (enabled) =>
                    ref.read(appUpdateProvider.notifier).setAutoCheck(enabled),
              ),
            ],
          ),
        SettingsSection(
          title: 'aboutSectionSupport'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.starProject,
              title: 'starPromptSettingsRow'.tr(),
              subtitle: 'starPromptStar'.tr(),
              onTap: () => openStarProject(ref, context, finish: false),
            ),
          ],
        ),
        SettingsSection(
          title: 'aboutAuthorSection'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.profile,
              title: 'aboutAuthor'.tr(),
              value: Text('aboutAuthorName'.tr(), textAlign: TextAlign.end),
            ),
            SettingsTile(
              title: 'aboutAuthorBilibili'.tr(),
              trailing: _externalLinkIcon(context),
              onTap: () => _openLink(context, kOasxAuthorBilibiliUrl),
            ),
            SettingsTile(
              title: 'aboutAuthorGithub'.tr(),
              trailing: _externalLinkIcon(context),
              onTap: () => _openLink(context, kOasxAuthorGitHubUrl),
            ),
          ],
        ),
      ],
    );
  }

  Widget _externalLinkIcon(BuildContext context) => Icon(
    AppIcons.openExternal,
    size: 18,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  String _statusText(AppUpdateState state) {
    if (state.phase == AppUpdatePhase.checking) {
      return 'aboutStatusChecking'.tr();
    }
    final candidate = state.candidate;
    if (candidate != null) {
      final version = candidate.version.name;
      switch (state.phase) {
        case AppUpdatePhase.downloading:
          final fraction = state.downloadFraction;
          if (fraction != null) {
            return 'aboutStatusDownloadingPercent'.tr().replaceAll(
              '{percent}',
              '${(fraction * 100).round()}',
            );
          }
          return 'aboutStatusDownloading'.tr();
        case AppUpdatePhase.verifying:
          return 'aboutStatusVerifying'.tr();
        case AppUpdatePhase.ready:
          return 'aboutStatusReady'.tr();
        case AppUpdatePhase.installing:
          return 'aboutStatusInstalling'.tr();
        case AppUpdatePhase.permissionRequired:
          return 'aboutStatusPermission'.tr();
        case AppUpdatePhase.installUnknown:
          return 'aboutStatusInstallUnknown'.tr();
        case AppUpdatePhase.idle:
        case AppUpdatePhase.checking:
          if (state.ignored) {
            return 'aboutStatusIgnored'.tr().replaceAll('{version}', version);
          }
          return 'aboutStatusNewVersion'.tr().replaceAll('{version}', version);
      }
    }
    if (!state.checkable) return 'aboutStatusUnsupported'.tr();
    if (state.failure != null) return 'aboutStatusUnavailable'.tr();
    if (state.preferences.lastCheckAt == null) {
      return 'aboutStatusNotChecked'.tr();
    }
    return state.preferences.lastCheckSucceeded
        ? 'aboutStatusUpToDate'.tr()
        : 'aboutStatusUnavailable'.tr();
  }

  Future<void> _check(
    BuildContext context,
    WidgetRef ref,
    AppUpdateState state,
  ) async {
    final phase = state.phase;
    if (phase == AppUpdatePhase.checking) return;
    if (state.candidate != null &&
        (phase == AppUpdatePhase.downloading ||
            phase == AppUpdatePhase.verifying ||
            phase == AppUpdatePhase.installing ||
            phase == AppUpdatePhase.permissionRequired ||
            phase == AppUpdatePhase.installUnknown)) {
      await ref.read(appUpdateSheetPresenterProvider)(context);
      return;
    }
    final result = await ref
        .read(appUpdateProvider.notifier)
        .check(manual: true);
    if (!context.mounted) return;
    final latest = ref.read(appUpdateProvider).asData?.value;
    if (result == AppUpdateCheckResult.updateAvailable ||
        result == AppUpdateCheckResult.ignored ||
        (result == AppUpdateCheckResult.failed && latest?.candidate != null)) {
      await ref.read(appUpdateSheetPresenterProvider)(context);
      return;
    }
    if (result == AppUpdateCheckResult.upToDate) {
      showFeedback(context, 'aboutUpToDate'.tr());
    } else if (result == AppUpdateCheckResult.failed) {
      showFeedback(context, 'aboutCheckFailed'.tr());
    }
  }

  Future<void> _openLink(BuildContext context, String value) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(value),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      opened = false;
    }
    if (opened || !context.mounted) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) showFeedback(context, 'aboutAuthorLinkCopied'.tr());
  }
}
