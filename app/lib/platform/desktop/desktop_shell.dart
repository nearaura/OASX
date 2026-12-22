import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/exit_sequence.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/platform/desktop/window_memory.dart';
import 'package:oasx/platform/tray/tray_adapter.dart';
import 'package:oasx/store/store.dart';

// 桌面外壳：窗口、托盘和退出的唯一装配点，平台细节留在 `lib/platform/`。 见 docs/openspec/changes/desktop-tray/design.md$4
final class DesktopShell {
  DesktopShell._({
    required this.host,
    required this.tray,
    required this.onIntent,
    required this.onTrayClick,
    required this.onError,
    required this.saveWindowBounds,
  });

  // 非桌面平台（Web、移动端）返回 null。 见 docs/openspec/changes/desktop-tray/design.md
  static DesktopShell? create({
    required VoidCallback onClose,
    required ValueChanged<bool> onForeground,
    required ValueChanged<TrayMenuAction> onIntent,
    required VoidCallback onTrayClick,
    required ValueChanged<Object> onError,
    Future<void> Function()? saveWindowBounds,
  }) {
    final host = createDesktopHost(
      onClose: onClose,
      onForeground: onForeground,
    );
    if (host == null) return null;
    return DesktopShell._(
      host: host,
      tray: TrayAdapter(),
      onIntent: onIntent,
      onTrayClick: onTrayClick,
      onError: onError,
      saveWindowBounds: saveWindowBounds,
    );
  }

  final DesktopHost host;
  final TrayAdapter tray;
  final Future<void> Function()? saveWindowBounds;

  // 自绘标题栏的控制入口；宿主未实现窗口控制时为 null。 见 docs/openspec/changes/desktop-tray/design.md
  DesktopWindowChrome? get windowChrome =>
      host is DesktopWindowChrome ? host as DesktopWindowChrome : null;
  final ValueChanged<TrayMenuAction> onIntent;
  final VoidCallback onTrayClick;
  final ValueChanged<Object> onError;

  StreamSubscription<TrayMenuAction>? _actions;
  StreamSubscription<void>? _interactions;
  StreamSubscription<Object>? _errors;

  late final ExitSequence _exit = ExitSequence(
    releaseTray: _releaseTray,
    window: host,
    saveWindowBounds: saveWindowBounds,
    onSaveError: onError,
  );

  // 初始化窗口和托盘。失败时已回收的部分由本方法清理，装配层只需处理提示和关闭偏好。 见 docs/openspec/changes/desktop-tray/design.md
  Future<void> start() async {
    try {
      await host.initialize();
      await tray.initialize();
      _actions = tray.actions.listen(onIntent);
      _interactions = tray.interactions.listen((_) => onTrayClick());
      _errors = tray.errors.listen(onError);
    } on Object {
      await _releaseTray();
      rethrow;
    }
  }

  Future<void> setUnread(bool unread) => tray.setUnread(unread);

  Future<void> show() => host.show();

  Future<void> hide() => host.hide();

  Future<void> setPreventClose(bool value) => host.setPreventClose(value);

  Future<void> exit() => _exit.run();

  Future<void> restoreWindowBounds(StructuredStore store) =>
      restoreSavedWindowBounds(host: host, store: store);

  Future<void> saveWindowState(StructuredStore store) =>
      saveCurrentWindowBounds(host: host, store: store);

  Future<void> dispose() async {
    await _releaseTray();
    await host.dispose();
  }

  Future<void> _releaseTray() async {
    await _actions?.cancel();
    await _interactions?.cancel();
    await _errors?.cancel();
    _actions = null;
    _interactions = null;
    _errors = null;
    await tray.dispose();
  }
}
