import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:riverpod/experimental/persist.dart';

// 语言偏好三选一。状态放 state/ 而非 l10n/：它是跨页共享的用户设置，与主题模式同类；l10n/ 只放翻译机制本身。 见 docs/architecture.md
enum LocaleMode {
  // 跟随系统 locale（中文系统选 zh-CN，英文选 en-US，其他回退中文）。 见 docs/architecture.md
  system,

  // 简体中文。 见 docs/architecture.md
  chinese,

  // 英文。 见 docs/architecture.md
  english,
}

// 业务键归 l10n 功能域，不混入通用 store 层。 见 docs/architecture.md
abstract final class LocaleModeKeys {
  static const mode = 'l10n.locale_mode';
  static const version = '1';
}

final localeModeProvider = NotifierProvider<LocaleModeController, LocaleMode>(
  LocaleModeController.new,
);

// 语言偏好。持久化走 Riverpod `persist` + `kv` 表，读是异步的：首帧用默认值 `system`，恢复完成后由 `persist` 设置 state。 见 docs/openspec/changes/storage-architecture/design.md
final class LocaleModeController extends Notifier<LocaleMode> {
  final _restored = Completer<void>();

  // 偏好恢复完成的信号。门闩在放行首帧前等它，避免先出系统语言再闪切。无论 kv 中有无记录，这个 future 都会完成。 见 docs/architecture.md
  Future<void> get restored => _restored.future;

  @override
  LocaleMode build() {
    final result = persist(
      ref.watch(jsonSqlStorageProvider),
      key: LocaleModeKeys.mode,
      encode: (mode) => mode.name,
      decode: (encoded) =>
          LocaleMode.values.asNameMap()[encoded] ?? LocaleMode.system,
      options: const StorageOptions(destroyKey: LocaleModeKeys.version),
    );
    // 没有可恢复记录时 decode 不执行，future 为 null；两种情况下都放行门闩。 见 docs/architecture.md
    final future = result.future;
    if (future == null) {
      if (!_restored.isCompleted) _restored.complete();
    } else {
      unawaited(
        future.whenComplete(() {
          if (!_restored.isCompleted) _restored.complete();
        }),
      );
    }
    return LocaleMode.system;
  }

  // 修改偏好；实际语言切换由 LocaleController 监听本 provider 完成。 见 docs/architecture.md
  void select(LocaleMode mode) => state = mode;
}
