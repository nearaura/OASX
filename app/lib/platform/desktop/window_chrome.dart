import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

// 自绘标题栏的窗口控制接口。实现 `desktop_host.dart`，UI 只依赖此接口。 见 docs/openspec/changes/desktop-tray/design.md
abstract interface class DesktopWindowChrome {
  ValueListenable<bool> get maximized;

  Future<void> startDragging();

  Future<void> minimize();

  Future<void> toggleMaximize();

  Future<void> close();
}

// 向界面提供当前桌面的窗口控制；非桌面平台或尚未创建外壳时为 null。 见 docs/openspec/changes/desktop-tray/design.md
class DesktopWindowChromeScope extends InheritedWidget {
  const DesktopWindowChromeScope({
    super.key,
    required this.chrome,
    required super.child,
  });

  final DesktopWindowChrome? chrome;

  static DesktopWindowChrome? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DesktopWindowChromeScope>()
      ?.chrome;

  @override
  bool updateShouldNotify(covariant DesktopWindowChromeScope oldWidget) =>
      chrome != oldWidget.chrome;
}
