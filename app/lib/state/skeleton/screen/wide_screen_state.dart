import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/skeleton/screen/screen_base_state.dart';

class WideScreenState extends ScreenBaseState {
  const WideScreenState({
    this.placement = WideMenuPlacement.left,
    this.menusVisible = true,
    this.submenuWidth = defaultSubmenuWidth,
  });

  static const double defaultSubmenuWidth = 180;
  static const double maximumSubmenuWidth = 200;

  final WideMenuPlacement placement;
  final bool menusVisible;
  final double submenuWidth;

  WideScreenState copyWith({
    WideMenuPlacement? placement,
    bool? menusVisible,
    double? submenuWidth,
  }) => WideScreenState(
    placement: placement ?? this.placement,
    menusVisible: menusVisible ?? this.menusVisible,
    submenuWidth: submenuWidth ?? this.submenuWidth,
  );
}

final wideScreenStateProvider =
    NotifierProvider<WideScreenStateNotifier, WideScreenState>(
      WideScreenStateNotifier.new,
    );

class WideScreenStateNotifier extends Notifier<WideScreenState> {
  @override
  WideScreenState build() {
    ref.listen(
      settingsProvider.select((settings) => settings.wideMenuPlacement),
      (previous, next) {
        state = state.copyWith(placement: next);
      },
    );
    return WideScreenState(
      placement: ref.read(settingsProvider).wideMenuPlacement,
    );
  }

  void toggleMenus() =>
      state = state.copyWith(menusVisible: !state.menusVisible);

  void setSubmenuWidth(double width) => state = state.copyWith(
    submenuWidth: width
        .clamp(
          WideScreenState.defaultSubmenuWidth,
          WideScreenState.maximumSubmenuWidth,
        )
        .toDouble(),
  );
}
