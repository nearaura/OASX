import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/logs/app_log.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/gate/gate.dart';
import 'package:oasx/ui/skeleton/gate/storage_gate.dart';
import 'package:oasx/ui/skeleton/router/app_router.gr.dart';

@RoutePage()
class StorageErrorPage extends ConsumerStatefulWidget {
  const StorageErrorPage({super.key, this.target, this.initialScreen});

  static const path = '/storage-error';

  final Uri? target;
  final EntryScreen? initialScreen;

  @override
  ConsumerState<StorageErrorPage> createState() => _StorageErrorPageState();
}

class _StorageErrorPageState extends ConsumerState<StorageErrorPage> {
  bool _busy = false;
  String? _failure;

  Future<void> _retry({bool cleanExpired = false}) async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      if (cleanExpired) {
        await ref.read(structuredStoreProvider).deleteExpired();
      }
      if (!mounted) return;
      retryStorageStage(ref);
      await context.router.root.replaceAll([
        GateRoute(target: widget.target, initialScreen: widget.initialScreen),
      ]);
      // 恢复失败保留操作入口。 见 docs/openspec/changes/root-gate/design.md$3
      // ignore: avoid_catching_errors
    } on Object catch (error, stack) {
      if (!mounted) return;
      ref
          .read(appLogProvider)
          .record(AppEvent.startupFailed, error: error, stack: stack);
      setState(() {
        _busy = false;
        _failure = '清理失败，请重试或检查本地存储。';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // Windows 隐藏了原生标题栏，独立页面要自带自绘标题栏，否则窗口无法拖动或关闭。 见 docs/openspec/changes/root-gate/design.md
    appBar: usesCustomWindowChrome
        ? const AppTitleBar(title: 'OASX / 本地存储')
        : null,
    body: [
      const Icon(Icons.storage_outlined, size: 40),
      const SizedBox(height: 16),
      Text('本地存储打不开', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(_failure ?? '请重试，或清理过期数据后重试。详细信息见启动日志。'),
      const SizedBox(height: 20),
      FilledButton(onPressed: _busy ? null : _retry, child: const Text('重试')),
      TextButton(
        onPressed: _busy ? null : () => _retry(cleanExpired: true),
        child: const Text('清理过期数据并重试'),
      ),
    ].column(mainAxisSize: MainAxisSize.min).paddingAll(24).center(),
  );
}
