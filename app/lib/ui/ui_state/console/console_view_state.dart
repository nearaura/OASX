import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConsoleDensity { compact, standard, comfortable }

class ConsoleViewState {
  const ConsoleViewState({
    this.density = ConsoleDensity.standard,
    this.zoomPercent = 100,
  });

  static const minZoom = 80;
  static const maxZoom = 120;
  static const zoomStep = 10;

  final ConsoleDensity density;
  final int zoomPercent;

  bool get canZoomOut => zoomPercent > minZoom;
  bool get canZoomIn => zoomPercent < maxZoom;

  ConsoleViewState copyWith({ConsoleDensity? density, int? zoomPercent}) =>
      ConsoleViewState(
        density: density ?? this.density,
        zoomPercent: zoomPercent ?? this.zoomPercent,
      );
}

final consoleViewStateProvider =
    NotifierProvider.autoDispose<ConsoleViewStateController, ConsoleViewState>(
      ConsoleViewStateController.new,
    );

class ConsoleViewStateController extends Notifier<ConsoleViewState> {
  @override
  ConsoleViewState build() => const ConsoleViewState();

  void setDensity(ConsoleDensity density) {
    if (density == state.density) return;
    state = state.copyWith(density: density);
  }

  void zoomOut() {
    if (!state.canZoomOut) return;
    state = state.copyWith(
      zoomPercent: state.zoomPercent - ConsoleViewState.zoomStep,
    );
  }

  void zoomIn() {
    if (!state.canZoomIn) return;
    state = state.copyWith(
      zoomPercent: state.zoomPercent + ConsoleViewState.zoomStep,
    );
  }

  void resetZoom() {
    if (state.zoomPercent == 100) return;
    state = state.copyWith(zoomPercent: 100);
  }
}
