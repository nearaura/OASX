import 'package:oasx/platform/desktop/desktop_host.dart';

/// 退出编排：先摘托盘图标，再让系统关闭窗口。
/// 不要用 `destroy()`：Windows 上它只是 `PostQuitMessage`，窗口会停在屏幕上等约 3 秒。
/// 见 docs/testing/notifications-windows.md「退出」。
final class ExitSequence {
  ExitSequence({required this.releaseTray, required this.window});

  final Future<void> Function() releaseTray;
  final DesktopHost window;

  Future<void>? _running;

  Future<void> run() => _running ??= _run();

  Future<void> _run() async {
    try {
      await releaseTray();
      await window.setPreventClose(false);
      await window.close();
    } on Object {
      _running = null;
      rethrow;
    }
  }
}
