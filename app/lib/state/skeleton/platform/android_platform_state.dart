import 'package:oasx/state/skeleton/platform/platform_base_state.dart';

class AndroidPlatformState extends PlatformBaseState {
  const AndroidPlatformState();

  @override
  bool get usesCustomWindowChrome => false;
}
