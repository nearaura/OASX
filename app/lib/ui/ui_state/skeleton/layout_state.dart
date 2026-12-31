import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

final wideMenuPlacementProvider = Provider<WideMenuPlacement>(
  (ref) =>
      ref.watch(settingsProvider.select((state) => state.wideMenuPlacement)),
);

final wideMenusVisibleProvider = Provider<bool>(
  (ref) =>
      ref.watch(wideScreenStateProvider.select((state) => state.menusVisible)),
);

final wideSubmenuWidthProvider = Provider<double>(
  (ref) =>
      ref.watch(wideScreenStateProvider.select((state) => state.submenuWidth)),
);
