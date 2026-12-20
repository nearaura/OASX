import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/notices/notice_preferences.dart';
import 'package:oasx/state/locale_mode_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/tray/tray_state.dart';
import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/common/star_project_link.dart';
import 'package:oasx/ui/settings/autostart_state.dart';
import 'package:oasx/ui/settings/settings_widgets.dart';

@RoutePage(name: 'SettingsRoute')
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  static const path = 'settingsview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'settings',
      id: 'general',
      label: '常规',
      title: '设置',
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
          _showMessage('应用日志已保存');
        case LogExport.savedFromMemory:
          _showMessage('已保存当前会话的内存日志');
        case LogExport.downloadRequested:
          _showMessage('已请求下载应用日志');
        case LogExport.cancelled:
          break;
      }
    } on Exception {
      if (mounted) _showMessage('导出应用日志失败，请重试');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final log = ref.watch(appLogProvider);
    final localeMode = ref.watch(localeModeProvider);
    final noticeState = ref.watch(notificationsProvider).asData?.value;
    final trayState = ref.watch(traySettingsProvider).asData?.value;
    final autostart = ref.watch(autostartProvider);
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
          title: '常规',
          children: [
            SettingsTile(
              icon: Icons.language,
              title: '语言',
              subtitle: switch (localeMode) {
                LocaleMode.system => '跟随系统',
                LocaleMode.chinese => '简体中文',
                LocaleMode.english => 'English',
              },
              onTap: () async {
                final selected = await showAppMenu<LocaleMode>(
                  context: context,
                  items: const [
                    ('跟随系统', LocaleMode.system),
                    ('简体中文', LocaleMode.chinese),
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
                icon: Icons.file_download_outlined,
                title: '导出应用日志',
                subtitle: failed ? '应用日志写入文件失败' : null,
                onTap: _exporting ? null : () => _export(log),
              ),
            ),
          ],
        ),
        SettingsSection(
          title: '通知',
          children: [
            SettingsSwitchTile(
              title: '允许通知',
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
          title: '提醒',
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
                    title: '一轮完成',
                    read: (prefs) => prefs.complete,
                    update: (prefs, value) => prefs.copyWith(complete: value),
                  ),
                  (
                    title: '出错或被停下',
                    read: (prefs) => prefs.failure,
                    update: (prefs, value) => prefs.copyWith(failure: value),
                  ),
                  (
                    title: '等你确认',
                    read: (prefs) => prefs.approval,
                    update: (prefs, value) => prefs.copyWith(approval: value),
                  ),
                  (
                    title: '向你提问',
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
          title: '系统通知',
          children: [
            SettingsTile(
              title: '系统通知权限',
              subtitle: '选择后由系统询问；拒绝后可在系统设置中重新开启。',
              onTap: noticeState == null
                  ? null
                  : () async {
                      final granted = await ref
                          .read(notificationsProvider.notifier)
                          .requestSystemPermission();
                      if (context.mounted) {
                        _showMessage(granted ? '系统通知已启用' : '系统未授权通知，请在系统设置中允许');
                      }
                    },
            ),
          ],
        ),
        if (isDesktop)
          SettingsSection(
            title: '桌面',
            children: [
              _autostartTile(autostart),
              SettingsSwitchTile(
                title: '未读提醒时托盘图标闪烁',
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
                title: '点击窗口关闭按钮时隐藏到托盘',
                subtitle: trayState?.available == true
                    ? '关闭窗口后 OASX 继续运行，可从托盘恢复。'
                    : '默认退出应用；托盘可用时才可隐藏窗口。',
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
                const SettingsTile(
                  icon: Icons.info_outline,
                  title: '当前桌面环境未提供托盘，隐藏到托盘不会生效。',
                ),
            ],
          ),
        SettingsSection(
          title: '关于',
          children: [
            SettingsTile(
              icon: Icons.star_border_rounded,
              title: 'starPromptSettingsRow'.tr(),
              onTap: () => unawaited(openStarProject(ref, context)),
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
      return const SettingsSwitchTile(
        title: '开机时自动启动 OASX',
        subtitle: '读取开机自启状态失败，重新进入设置页后再试。',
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
      title: '开机时自动启动 OASX',
      subtitle: packaged
          ? 'Microsoft Store 安装版本暂不支持在应用内设置开机启动。'
          : '登录 Windows 后自动打开 OASX。',
      value: value.enabled,
      onChanged: packaged ? null : (enabled) => _setAutostart(enabled),
    );
  }

  Future<void> _setAutostart(bool enabled) async {
    try {
      await ref.read(autostartProvider.notifier).setEnabled(enabled);
    } on Exception {
      if (mounted) _showMessage('设置开机启动失败，请重试');
    }
  }

  Future<void> _saveTraySetting(Future<void> Function() save) async {
    try {
      await save();
    } on Exception {
      if (mounted) _showMessage('保存托盘设置失败，请重试');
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
      if (context.mounted) _showMessage('保存通知设置失败，请重试');
    }
  }
}
