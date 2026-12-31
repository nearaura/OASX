import 'package:flutter_riverpod/flutter_riverpod.dart';

enum NarrowEmptyTab { first, second }

class NarrowScreenState {
  const NarrowScreenState({this.emptyTab});

  final NarrowEmptyTab? emptyTab;
}

final narrowScreenStateProvider =
    NotifierProvider<NarrowScreenStateNotifier, NarrowScreenState>(
      NarrowScreenStateNotifier.new,
    );

class NarrowScreenStateNotifier extends Notifier<NarrowScreenState> {
  @override
  NarrowScreenState build() => const NarrowScreenState();

  void selectEmptyTab(NarrowEmptyTab tab) =>
      state = NarrowScreenState(emptyTab: tab);

  void clearEmptyTab() => state = const NarrowScreenState();
}
