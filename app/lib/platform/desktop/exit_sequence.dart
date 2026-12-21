import 'dart:async';

import 'package:oasx/platform/desktop/desktop_host.dart';

// 退出编排：保存窗口边界、摘托盘图标、解除关闭拦截并行执行，全部结束后让系统关闭窗口。不要用 `destroy()`：Windows 上它只是 `PostQuitMessage`，窗口会停在屏幕上等约 3 秒。 见 docs/testing/notifications-windows.md
final class ExitSequence {
  ExitSequence({
    required this.releaseTray,
    required this.window,
    this.saveWindowBounds,
    this.onSaveError,
    this.saveTimeout = const Duration(milliseconds: 400),
  });

  final Future<void> Function() releaseTray;
  final DesktopHost window;
  final Future<void> Function()? saveWindowBounds;
  final void Function(Object error)? onSaveError;
  final Duration saveTimeout;

  Future<void>? _running;

  Future<void> run() => _running ??= _run();

  Future<void> _run() async {
    try {
      await Future.wait([
        _saveBounds(),
        releaseTray(),
        window.setPreventClose(false),
      ]);
      await window.close();
    } on Object {
      _running = null;
      rethrow;
    }
  }

  Future<void> _saveBounds() async {
    final save = saveWindowBounds;
    if (save == null) return;
    try {
      await save().timeout(saveTimeout);
    } on Object catch (error) {
      onSaveError?.call(error);
    }
  }
}
