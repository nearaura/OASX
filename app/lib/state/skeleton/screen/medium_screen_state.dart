import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/screen/screen_base_state.dart';

class MediumScreenState extends ScreenBaseState {
  const MediumScreenState();
}

final mediumScreenStateProvider = Provider<MediumScreenState>(
  (ref) => const MediumScreenState(),
);
