import 'dart:async';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:oasx/platform/desktop/window_bounds.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';
import 'package:oasx/state/skeleton/platform/platform_state_resolver.dart';
import 'package:oasx/themes/palette.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

// Windows 桌面使用自绘标题栏并隐藏原生标题栏；其余平台保留系统窗口边框。 见 docs/openspec/changes/desktop-tray/design.md
bool get usesCustomWindowChrome =>
    resolvePlatformState().usesCustomWindowChrome;

// 。 见 docs/testing/windows-startup.md
Future<void> configureDesktopWindow() async {
  if (!usesCustomWindowChrome) return;
  await windowManager.ensureInitialized();
  const options = WindowOptions(
    size: defaultWindowSize,
    center: true,
    backgroundColor: OasxPalette.mistTop,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
  );
  await windowManager.waitUntilReadyToShow(options);
}

// 桌面窗口能力。`app.dart` 只依赖这一层，不直接引用 `window_manager`。 见 docs/openspec/changes/desktop-tray/design.md
abstract interface class DesktopHost {
  Future<void> initialize();

  Future<void> setPreventClose(bool value);

  Future<void> hide();

  Future<void> show();

  // 走系统关闭流程销毁窗口（`WM_CLOSE`）。 见 docs/openspec/changes/desktop-tray/design.md
  Future<void> close();

  Future<void> dispose();

  // 恢复启动时保存的窗口边界。 见 docs/openspec/changes/app-start/design.md$10
  Future<void> setBounds(Rect bounds);

  // 当前各显示器的工作区，用于校验恢复的边界。 见 docs/openspec/changes/app-start/design.md$10
  Future<List<Rect>> displayWorkAreas();

  // 退出时读取可保存的普通窗口边界与最大化状态。 见 docs/openspec/changes/app-shutdown/design.md$8
  Future<({Rect bounds, bool maximized})?> captureNormalBounds();

  // 启动恢复时回到最大化状态。 见 docs/openspec/changes/app-start/design.md$10
  Future<void> maximize();
}

// 非桌面平台（Web、移动端）返回 null。 见 docs/openspec/changes/desktop-tray/design.md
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
  Rect? _normalBounds;
  bool _hidden = false;
  bool _maximizeWhenVisible = false;

  @override
  ValueListenable<bool> get maximized => _maximized;

  @override
  Future<void> initialize() async {
    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    if (usesCustomWindowChrome) {
      _maximized.value = await windowManager.isMaximized();
      if (!_maximized.value) await _refreshNormalBounds();
    }
  }

  @override
  Future<void> setPreventClose(bool value) =>
      windowManager.setPreventClose(value);

  @override
  Future<void> hide() async {
    await _refreshNormalBounds();
    _hidden = true;
    await windowManager.hide();
  }

  @override
  Future<void> show() async {
    await windowManager.show();
    await windowManager.restore();
    await windowManager.focus();
    _hidden = false;
    unawaited(_refreshNormalBounds());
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
      if (_normalBounds == null) await _refreshNormalBounds();
      await windowManager.maximize();
    }
  }

  @override
  Future<void> close() => windowManager.close();

  @override
  Future<void> dispose() async => windowManager.removeListener(this);

  @override
  Future<void> setBounds(Rect bounds) async {
    await windowManager.setBounds(bounds);
    _normalBounds = bounds;
  }

  @override
  Future<void> maximize() async {
    if (await windowManager.isVisible()) {
      await windowManager.maximize();
      return;
    }
    if (_maximizeWhenVisible) return;
    _maximizeWhenVisible = true;
    unawaited(_applyPendingMaximize());
    unawaited(_pollPendingMaximize());
  }

  Future<void> _applyPendingMaximize() async {
    if (!_maximizeWhenVisible) return;
    try {
      if (!await windowManager.isVisible()) return;
      _maximizeWhenVisible = false;
      await windowManager.maximize();
    } on Object {
      _maximizeWhenVisible = false;
    }
  }

  Future<void> _pollPendingMaximize() async {
    for (var i = 0; i < 120 && _maximizeWhenVisible; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      await _applyPendingMaximize();
    }
  }

  @override
  Future<List<Rect>> displayWorkAreas() async {
    final displays = await ScreenRetriever.instance.getAllDisplays();
    return [
      for (final display in displays)
        (display.visiblePosition ?? Offset.zero) &
            (display.visibleSize ?? display.size),
    ];
  }

  @override
  Future<({Rect bounds, bool maximized})?> captureNormalBounds() async {
    if (_hidden) {
      final bounds = _normalBounds;
      return bounds == null
          ? null
          : (bounds: bounds, maximized: _maximized.value);
    }
    final maximized = await windowManager.isMaximized();
    if (maximized ||
        await windowManager.isMinimized() ||
        await windowManager.isFullScreen()) {
      final bounds = _normalBounds;
      return bounds == null ? null : (bounds: bounds, maximized: maximized);
    }
    final bounds = await windowManager.getBounds();
    _normalBounds = bounds;
    return (bounds: bounds, maximized: false);
  }

  Future<void> _refreshNormalBounds() async {
    if (_hidden) return;
    try {
      if (await windowManager.isMaximized() ||
          await windowManager.isMinimized() ||
          await windowManager.isFullScreen()) {
        return;
      }
      _normalBounds = await windowManager.getBounds();
    } on Object {
      return;
    }
  }

  @override
  void onWindowClose() => onClose();

  @override
  void onWindowBlur() => onForeground(false);

  @override
  void onWindowFocus() {
    onForeground(true);
    unawaited(_applyPendingMaximize());
  }

  @override
  void onWindowMaximize() => _maximized.value = true;

  @override
  void onWindowUnmaximize() {
    _maximized.value = false;
    unawaited(_refreshNormalBounds());
  }

  @override
  void onWindowRestore() => unawaited(_refreshNormalBounds());

  @override
  void onWindowResized() => unawaited(_refreshNormalBounds());

  @override
  void onWindowMoved() => unawaited(_refreshNormalBounds());
}
