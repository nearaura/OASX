import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConsoleAlignment { left, center, right }

class ConsoleViewState {
  const ConsoleViewState({
    this.alignment = ConsoleAlignment.center,
    this.zoomPercent = 100,
  });

  static const minZoom = 80;
  static const maxZoom = 120;
  static const zoomStep = 10;

  final ConsoleAlignment alignment;
  final int zoomPercent;

  bool get canZoomOut => zoomPercent > minZoom;
  bool get canZoomIn => zoomPercent < maxZoom;

  ConsoleViewState copyWith({ConsoleAlignment? alignment, int? zoomPercent}) =>
      ConsoleViewState(
        alignment: alignment ?? this.alignment,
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

  void setAlignment(ConsoleAlignment alignment) {
    if (alignment == state.alignment) return;
    state = state.copyWith(alignment: alignment);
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
