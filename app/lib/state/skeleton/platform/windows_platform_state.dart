import 'package:oasx/state/skeleton/platform/platform_base_state.dart';

class WindowsPlatformState extends PlatformBaseState {
  const WindowsPlatformState();

  @override
  bool get usesCustomWindowChrome => true;
}
