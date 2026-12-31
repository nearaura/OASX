import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/state/locale_mode_state.dart';
import 'package:oasx/state/navigation_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/tray/tray_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/settings/about_view.dart';
import 'package:oasx/ui/settings/autostart_state.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';
import 'package:oasx/ui/themes/app_icons.dart';

@RoutePage(name: 'SettingsRoute')
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  static const path = 'settings/generalview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      menuId: 'settings',
      id: 'general',
      label: 'menuSettingsGeneral',
      title: 'menuSettings',
    ),
  };

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  bool _exporting = false;

  Future<void> _export(AppLog log) async {
    setState(() => _exporting = true);
    try {
      final result = await log.export();
      if (!mounted) return;
      switch (result) {
        case LogExport.saved:
          _showMessage('settingsLogSaved'.tr());
        case LogExport.savedFromMemory:
          _showMessage('settingsLogMemorySaved'.tr());
        case LogExport.downloadRequested:
          _showMessage('settingsLogDownloadRequested'.tr());
        case LogExport.cancelled:
          break;
      }
    } on Exception {
      if (mounted) _showMessage('settingsLogExportFailed'.tr());
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String text) => showFeedback(context, text);

  @override
  Widget build(BuildContext context) {
    final log = ref.watch(appLogProvider);
    final localeMode = ref.watch(localeModeProvider);
    final noticeState = ref.watch(notificationsProvider).asData?.value;
    final trayState = ref.watch(traySettingsProvider).asData?.value;
    final autostart = ref.watch(autostartProvider);
    // 语言名按自身语言显示，不随界面语言翻译。 见 docs/openspec/changes/dynamic-l10n/design.md
    final chineseLanguageName = AppLocale.text('zh', 'settingsLanguageChinese');
    final isDesktop =
        !kIsWeb &&
        switch (defaultTargetPlatform) {
          TargetPlatform.windows ||
          TargetPlatform.macOS ||
          TargetPlatform.linux => true,
          _ => false,
        };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SettingsSection(
          title: 'menuSettingsGeneral'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.translate,
              title: 'settingsLanguage'.tr(),
              subtitle: switch (localeMode) {
                LocaleMode.system => 'commonFollowSystem'.tr(),
                LocaleMode.chinese => chineseLanguageName,
                LocaleMode.english => 'English',
              },
              onTap: () async {
                final selected = await showAppMenu<LocaleMode>(
                  context: context,
                  items: [
                    ('commonFollowSystem'.tr(), LocaleMode.system),
                    (chineseLanguageName, LocaleMode.chinese),
                    ('English', LocaleMode.english),
                  ],
                );
                if (selected != null) {
                  ref.read(localeModeProvider.notifier).select(selected);
                }
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: log.fileFailed,
              builder: (context, failed, child) => SettingsTile(
                icon: AppIcons.exportLog,
                title: 'settingsExportAppLog'.tr(),
                subtitle: failed ? 'settingsLogWriteFailed'.tr() : null,
                onTap: _exporting ? null : () => _export(log),
              ),
            ),
          ],
        ),
        SettingsSection(
          title: 'menuNotifications'.tr(),
          children: [
            SettingsSwitchTile(
              title: 'settingsAllowNotifications'.tr(),
              value: noticeState?.preferences.enabled ?? true,
              onChanged: noticeState == null
                  ? null
                  : (value) => _setNoticePreferences(
                      context,
                      ref,
                      (prefs) => prefs.copyWith(enabled: value),
                    ),
            ),
          ],
        ),
        SettingsSection(
          title: 'settingsAlerts'.tr(),
          children: [
            for (final item
                in <
                  ({
                    String title,
                    bool Function(NoticePreferences) read,
                    NoticePreferences Function(NoticePreferences, bool) update,
                  })
                >[
                  (
                    title: 'settingsAlertComplete'.tr(),
                    read: (prefs) => prefs.complete,
                    update: (prefs, value) => prefs.copyWith(complete: value),
                  ),
                  (
                    title: 'settingsAlertFailure'.tr(),
                    read: (prefs) => prefs.failure,
                    update: (prefs, value) => prefs.copyWith(failure: value),
                  ),
                  (
                    title: 'settingsAlertApproval'.tr(),
                    read: (prefs) => prefs.approval,
                    update: (prefs, value) => prefs.copyWith(approval: value),
                  ),
                  (
                    title: 'settingsAlertQuestion'.tr(),
                    read: (prefs) => prefs.question,
                    update: (prefs, value) => prefs.copyWith(question: value),
                  ),
                ])
              SettingsSwitchTile(
                title: item.title,
                value: item.read(
                  noticeState?.preferences ?? const NoticePreferences(),
                ),
                onChanged: noticeState == null
                    ? null
                    : (value) => _setNoticePreferences(
                        context,
                        ref,
                        (prefs) => item.update(prefs, value),
                      ),
              ),
          ],
        ),
        SettingsSection(
          title: 'settingsSystemNotifications'.tr(),
          children: [
            SettingsTile(
              title: 'settingsSystemPermission'.tr(),
              subtitle: 'settingsSystemPermissionSubtitle'.tr(),
              onTap: noticeState == null
                  ? null
                  : () async {
                      final granted = await ref
                          .read(notificationsProvider.notifier)
                          .requestSystemPermission();
                      if (context.mounted) {
                        _showMessage(
                          granted
                              ? 'settingsPermissionGranted'.tr()
                              : 'settingsPermissionDenied'.tr(),
                        );
                      }
                    },
            ),
          ],
        ),
        if (isDesktop)
          SettingsSection(
            title: 'settingsDesktop'.tr(),
            children: [
              _autostartTile(autostart),
              SettingsSwitchTile(
                title: 'settingsTrayBlink'.tr(),
                value: trayState?.unreadIndicator ?? true,
                onChanged: trayState == null
                    ? null
                    : (value) => _saveTraySetting(
                        () => ref
                            .read(traySettingsProvider.notifier)
                            .setUnreadIndicator(value),
                      ),
              ),
              SettingsSwitchTile(
                title: 'settingsCloseToTray'.tr(),
                subtitle: trayState?.available == true
                    ? 'settingsCloseToTrayOn'.tr()
                    : 'settingsCloseToTrayOff'.tr(),
                value: trayState?.closeToTray ?? false,
                onChanged: trayState == null
                    ? null
                    : (value) => _saveTraySetting(
                        () => ref
                            .read(traySettingsProvider.notifier)
                            .setCloseToTray(value),
                      ),
              ),
              if (trayState?.available == false)
                SettingsTile(icon: AppIcons.info, title: 'settingsNoTray'.tr()),
            ],
          ),
        SettingsSection(
          title: 'settingsAbout'.tr(),
          children: [
            SettingsTile(
              icon: AppIcons.info,
              title: 'menuSettingsAbout'.tr(),
              onTap: () => ref
                  .read(navigationProvider.notifier)
                  .open('/app/${AboutView.path}', change: PageChange.push),
            ),
          ],
        ),
      ],
    );
  }

  // 开关读数来自系统；不支持的平台不展示，打包版给出不可操作的原因。 见 docs/openspec/changes/skeleton/design.md
  Widget _autostartTile(AsyncValue<AutostartStatus> status) {
    if (status.isLoading) return const SizedBox.shrink();
    if (status.hasError) {
      return SettingsSwitchTile(
        title: 'settingsAutostart'.tr(),
        subtitle: 'settingsAutostartError'.tr(),
        value: false,
        onChanged: null,
      );
    }
    final value = status.requireValue;
    if (value.support == AutostartSupport.unsupportedPlatform) {
      return const SizedBox.shrink();
    }
    final packaged = value.support == AutostartSupport.packaged;
    return SettingsSwitchTile(
      title: 'settingsAutostart'.tr(),
      subtitle: packaged
          ? 'settingsAutostartUnsupported'.tr()
          : 'settingsAutostartHint'.tr(),
      value: value.enabled,
      onChanged: packaged ? null : (enabled) => _setAutostart(enabled),
    );
  }

  Future<void> _setAutostart(bool enabled) async {
    try {
      await ref.read(autostartProvider.notifier).setEnabled(enabled);
    } on Exception {
      if (mounted) _showMessage('settingsAutostartFailed'.tr());
    }
  }

  Future<void> _saveTraySetting(Future<void> Function() save) async {
    try {
      await save();
    } on Exception {
      if (mounted) _showMessage('settingsTraySaveFailed'.tr());
    }
  }

  Future<void> _setNoticePreferences(
    BuildContext context,
    WidgetRef ref,
    NoticePreferences Function(NoticePreferences) change,
  ) async {
    try {
      await ref.read(notificationsProvider.notifier).updatePreferences(change);
    } on Exception {
      if (context.mounted) _showMessage('settingsNoticeSaveFailed'.tr());
    }
  }
}
