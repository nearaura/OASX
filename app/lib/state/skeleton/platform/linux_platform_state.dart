import 'platform_base_state.dart';

class LinuxPlatformState extends PlatformBaseState {
  const LinuxPlatformState();

  @override
  bool get usesCustomWindowChrome => false;
}
