import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/skeleton/platform/android_platform_state.dart';
import 'package:oasx/state/skeleton/platform/ios_platform_state.dart';
import 'package:oasx/state/skeleton/platform/linux_platform_state.dart';
import 'package:oasx/state/skeleton/platform/macos_platform_state.dart';
import 'package:oasx/state/skeleton/platform/platform_state_provider.dart';
import 'package:oasx/state/skeleton/platform/platform_state_resolver.dart';
import 'package:oasx/state/skeleton/platform/web_platform_state.dart';
import 'package:oasx/state/skeleton/platform/windows_platform_state.dart';

void main() {
  test('按平台返回对应平台状态且仅 Windows 使用自绘标题栏', () {
    expect(
      resolvePlatformState(isWeb: true, targetPlatform: TargetPlatform.windows),
      isA<WebPlatformState>(),
    );
    final windows = resolvePlatformState(
      isWeb: false,
      targetPlatform: TargetPlatform.windows,
    );
    expect(windows, isA<WindowsPlatformState>());
    expect(windows.usesCustomWindowChrome, isTrue);
    for (final (platform, matcher) in [
      (TargetPlatform.macOS, isA<MacosPlatformState>()),
      (TargetPlatform.linux, isA<LinuxPlatformState>()),
      (TargetPlatform.android, isA<AndroidPlatformState>()),
      (TargetPlatform.iOS, isA<IosPlatformState>()),
      (TargetPlatform.fuchsia, isA<LinuxPlatformState>()),
    ]) {
      final state = resolvePlatformState(
        isWeb: false,
        targetPlatform: platform,
      );
      expect(state, matcher);
      expect(state.usesCustomWindowChrome, isFalse);
    }
  });

  test('platformShellStateProvider 跟随当前平台覆盖', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(platformShellStateProvider),
      isA<WindowsPlatformState>(),
    );
  });
}
