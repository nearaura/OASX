import 'package:flutter/foundation.dart';
import 'package:oasx/state/skeleton/platform/android_platform_state.dart';
import 'package:oasx/state/skeleton/platform/ios_platform_state.dart';
import 'package:oasx/state/skeleton/platform/linux_platform_state.dart';
import 'package:oasx/state/skeleton/platform/macos_platform_state.dart';
import 'package:oasx/state/skeleton/platform/platform_base_state.dart';
import 'package:oasx/state/skeleton/platform/web_platform_state.dart';
import 'package:oasx/state/skeleton/platform/windows_platform_state.dart';

// 各平台状态选择的唯一入口：provider 与无 ProviderScope 的桌面启动代码都从这里取。 见 docs/openspec/changes/style-sidebar-appbar/design.md
PlatformBaseState resolvePlatformState({
  bool? isWeb,
  TargetPlatform? targetPlatform,
}) {
  if (isWeb ?? kIsWeb) return const WebPlatformState();
  return switch (targetPlatform ?? defaultTargetPlatform) {
    TargetPlatform.windows => const WindowsPlatformState(),
    TargetPlatform.macOS => const MacosPlatformState(),
    TargetPlatform.linux => const LinuxPlatformState(),
    TargetPlatform.android => const AndroidPlatformState(),
    TargetPlatform.iOS => const IosPlatformState(),
    TargetPlatform.fuchsia => const LinuxPlatformState(),
  };
}
