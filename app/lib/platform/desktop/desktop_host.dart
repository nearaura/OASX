import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:window_manager/window_manager.dart';

/// 桌面窗口能力。`app.dart` 只依赖这一层，不直接引用 `window_manager`。
abstract interface class DesktopHost {
  Future<void> initialize();

  Future<void> setPreventClose(bool value);

  Future<void> hide();

  Future<void> show();

  /// 走系统关闭流程销毁窗口（`WM_CLOSE`）。
  Future<void> close();

  Future<void> dispose();
}

/// 非桌面平台（Web、移动端）返回 null。
DesktopHost? createDesktopHost({
  required VoidCallback onClose,
  required ValueChanged<bool> onForeground,
}) {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.windows || TargetPlatform.macOS || TargetPlatform.linux =>
      WindowManagerDesktopHost(onClose: onClose, onForeground: onForeground),
    _ => null,
  };
}

final class WindowManagerDesktopHost
    with WindowListener
    implements DesktopHost {
  WindowManagerDesktopHost({required this.onClose, required this.onForeground});

  final VoidCallback onClose;
  final ValueChanged<bool> onForeground;

  @override
  Future<void> initialize() async {
    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
  }

  @override
  Future<void> setPreventClose(bool value) =>
      windowManager.setPreventClose(value);

  @override
  Future<void> hide() => windowManager.hide();

  @override
  Future<void> show() async {
    await windowManager.show();
    await windowManager.restore();
    await windowManager.focus();
  }

  @override
  Future<void> close() => windowManager.close();

  @override
  Future<void> dispose() async => windowManager.removeListener(this);

  @override
  void onWindowClose() => onClose();

  @override
  void onWindowBlur() => onForeground(false);

  @override
  void onWindowFocus() => onForeground(true);
}
