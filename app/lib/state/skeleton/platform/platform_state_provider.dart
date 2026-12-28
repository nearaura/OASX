import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/platform/platform_base_state.dart';
import 'package:oasx/state/skeleton/platform/platform_state_resolver.dart';

final platformShellStateProvider = Provider<PlatformBaseState>(
  (ref) => resolvePlatformState(),
);
