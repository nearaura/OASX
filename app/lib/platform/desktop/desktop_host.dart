import 'dart:async';
import 'dart:ui' show Color, Size;

import 'package:flutter/foundation.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:window_manager/window_manager.dart';

/// Windows 桌面使用自绘标题栏并隐藏原生标题栏；其余平台保留系统窗口边框。
bool get usesCustomWindowChrome =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

/// 在应用首帧前设置 Windows 的初始窗口尺寸、居中、透明背景和隐藏原生标题栏。
Future<void> configureDesktopWindow() async {
  if (!usesCustomWindowChrome) return;
  await windowManager.ensureInitialized();
  const options = WindowOptions(
    size: Size(1200, 800),
    center: true,
    backgroundColor: Color(0x00000000),
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
  );
  unawaited(
    windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    }),
  );
}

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
    implements DesktopHost, DesktopWindowChrome {
  WindowManagerDesktopHost({required this.onClose, required this.onForeground});

  final VoidCallback onClose;
  final ValueChanged<bool> onForeground;
  final ValueNotifier<bool> _maximized = ValueNotifier<bool>(false);

  @override
  ValueListenable<bool> get maximized => _maximized;

  @override
  Future<void> initialize() async {
    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    if (usesCustomWindowChrome) {
      _maximized.value = await windowManager.isMaximized();
    }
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
  Future<void> startDragging() => windowManager.startDragging();

  @override
  Future<void> minimize() => windowManager.minimize();

  @override
  Future<void> toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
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

  @override
  void onWindowMaximize() => _maximized.value = true;

  @override
  void onWindowUnmaximize() => _maximized.value = false;
}
