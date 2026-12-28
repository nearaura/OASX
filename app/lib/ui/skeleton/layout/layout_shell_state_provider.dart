import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/layout_shell_state.dart';
import 'package:oasx/state/skeleton/platform/platform_state_provider.dart';
import 'package:oasx/state/skeleton/screen/medium_screen_state.dart';
import 'package:oasx/state/skeleton/screen/narrow_screen_state.dart';
import 'package:oasx/state/skeleton/screen/screen_base_state.dart';
import 'package:oasx/state/skeleton/screen/wide_screen_state.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';

final windowLayoutProvider =
    NotifierProvider<WindowLayoutNotifier, WindowLayout>(
      WindowLayoutNotifier.new,
    );

class WindowLayoutNotifier extends Notifier<WindowLayout> {
  @override
  WindowLayout build() => WindowLayout.wide;

  void setLayout(WindowLayout layout) {
    if (state != layout) state = layout;
  }
}

final layoutShellStateProvider = Provider<LayoutShellState>((ref) {
  final share = ref.watch(shareStateProvider);
  final platform = ref.watch(platformShellStateProvider);
  final ScreenBaseState screen = switch (ref.watch(windowLayoutProvider)) {
    WindowLayout.wide => ref.watch(wideScreenStateProvider),
    WindowLayout.medium => ref.watch(mediumScreenStateProvider),
    WindowLayout.narrow => ref.watch(narrowScreenStateProvider),
  };
  return LayoutShellState(share: share, screen: screen, platform: platform);
});
