import 'platform/platform_base_state.dart';
import 'screen/screen_base_state.dart';
import 'share_state.dart';

class LayoutShellState {
  const LayoutShellState({
    required this.share,
    required this.screen,
    required this.platform,
  });

  final ShareState share;
  final ScreenBaseState screen;
  final PlatformBaseState platform;

  LayoutShellState copyWith({
    ShareState? share,
    ScreenBaseState? screen,
    PlatformBaseState? platform,
  }) => LayoutShellState(
    share: share ?? this.share,
    screen: screen ?? this.screen,
    platform: platform ?? this.platform,
  );
}
