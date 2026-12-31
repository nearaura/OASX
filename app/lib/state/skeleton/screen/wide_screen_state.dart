import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/state/skeleton/screen/screen_base_state.dart';

class WideScreenState extends ScreenBaseState {
  const WideScreenState({
    this.menusVisible = true,
    this.submenuWidth = defaultSubmenuWidth,
  });

  static const double defaultSubmenuWidth = 180;
  static const double maximumSubmenuWidth = 200;

  final bool menusVisible;
  final double submenuWidth;

  WideScreenState copyWith({bool? menusVisible, double? submenuWidth}) =>
      WideScreenState(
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
  WideScreenState build() => const WideScreenState();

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
