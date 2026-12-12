import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';

/// 启动门闩：等结构化存储打开、旧偏好迁移和过期清理完成再画界面；失败时给出
/// 明确错误和重试入口，不能永久停在加载态。见
/// `docs/openspec/changes/storage-architecture/specs/storage-architecture/spec.md`
/// 「结构化读写必须异步且可失败」。
class StorageGate extends ConsumerWidget {
  const StorageGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(storageReadyProvider)
        .when(
          data: (_) => child,
          loading: () => const _Booting(),
          error: (error, _) => _StorageFailed(error: error),
        );
  }
}

class _Booting extends StatelessWidget {
  const _Booting();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.transparent,
      child: Center(child: CircularProgressIndicator.adaptive()),
    );
  }
}

class _StorageFailed extends ConsumerWidget {
  const _StorageFailed({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.storage_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text('本地存储打不开', style: text.titleMedium),
            const SizedBox(height: 8),
            Text('$error', style: text.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => ref.invalidate(storageReadyProvider),
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
