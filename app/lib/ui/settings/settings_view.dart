import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/state/locale_mode_state.dart';

import 'package:oasx/ui/common/app_overlay.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';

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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.language),
          title: const Text('语言'),
          subtitle: Text(switch (localeMode) {
            LocaleMode.system => '跟随系统',
            LocaleMode.chinese => '简体中文',
            LocaleMode.english => 'English',
          }),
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
          builder: (context, failed, child) => ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: const Text('导出应用日志'),
            subtitle: failed ? const Text('应用日志写入文件失败') : null,
            onTap: _exporting ? null : () => _export(log),
          ),
        ),
      ],
    );
  }
}
