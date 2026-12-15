import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

/// 见 docs/openspec/changes/add-notification-system/design.md「轻提示独立入口」。
const feedbackDuration = Duration(seconds: 1);

final _queues = Expando<_FeedbackQueue>('feedback queues');

/// 显示一条操作轻提示：窄屏在底部，中宽屏在右上角；连续调用按到达顺序排队。
void showFeedback(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final queue = _queues[overlay] ??= _FeedbackQueue(
    overlay,
    LiquidGlassScope.of(context),
  );
  queue.add(message);
}

class _FeedbackQueue extends ChangeNotifier {
  _FeedbackQueue(this._overlay, this._backgroundKey);

  final OverlayState _overlay;
  final GlobalKey? _backgroundKey;
  final List<String> _pending = [];
  Timer? _timer;
  OverlayEntry? _entry;
  int _generation = 0;

  String? get current => _pending.isEmpty ? null : _pending.first;

  void add(String message) {
    final start = _pending.isEmpty;
    _pending.add(message);
    if (start) {
      _showEntry();
      _armTimer();
    }
    notifyListeners();
  }

  void dismiss() {
    if (_pending.isEmpty) return;
    _pending.removeAt(0);
    _timer?.cancel();
    _timer = null;
    if (_pending.isEmpty) {
      final entry = _entry;
      _entry = null;
      entry?.remove();
      entry?.dispose();
      return;
    }
    _armTimer();
    notifyListeners();
  }

  void _showEntry() {
    final generation = ++_generation;
    final entry = OverlayEntry(
      builder: (_) => _FeedbackLayer(
        queue: this,
        generation: generation,
        backgroundKey: _backgroundKey,
      ),
    );
    _entry = entry;
    _overlay.insert(entry);
  }

  void _armTimer() {
    _timer?.cancel();
    _timer = Timer(feedbackDuration, dismiss);
  }

  void _onViewDisposed(int generation) {
    if (generation != _generation) return;
    _timer?.cancel();
    _timer = null;
    _pending.clear();
    _entry = null;
  }
}

class _FeedbackLayer extends StatefulWidget {
  const _FeedbackLayer({
    required this.queue,
    required this.generation,
    this.backgroundKey,
  });

  final _FeedbackQueue queue;
  final int generation;
  final GlobalKey? backgroundKey;

  @override
  State<_FeedbackLayer> createState() => _FeedbackLayerState();
}

class _FeedbackLayerState extends State<_FeedbackLayer> {
  @override
  void dispose() {
    widget.queue._onViewDisposed(widget.generation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.queue,
      builder: (context, _) {
        final message = widget.queue.current;
        if (message == null) return const SizedBox.shrink();
        final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
        final insets = MediaQuery.viewPaddingOf(context);
        final text = Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium,
        );
        if (layout == WindowLayout.narrow) {
          return Positioned(
            left: 12,
            right: 12,
            bottom: insets.bottom + 12,
            child: LiquidSurface.overlay(
              backgroundKey: widget.backgroundKey,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                      child: text,
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: widget.queue.dismiss,
                    icon: const Icon(Icons.close, size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Positioned(
          top: insets.top + 12,
          right: 12,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LiquidSurface.overlay(
              backgroundKey: widget.backgroundKey,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: text,
              ),
            ),
          ),
        );
      },
    );
  }
}
