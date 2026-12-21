import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';

// 最短展示时长：feedbackDurationFor 的下限。 见 docs/openspec/changes/component-system/design.md
const feedbackDuration = Duration(seconds: 1);

// 上限：再长的提示也不至于让人一直等。 见 docs/openspec/changes/component-system/design.md
const feedbackDurationMax = Duration(seconds: 2);

// 只读一句话要的时间：700ms 起步，每个字 30ms，中日韩字符按 2 倍计，结果落在 feedbackDuration–feedbackDurationMax 之间。 见 docs/openspec/changes/component-system/design.md
Duration feedbackDurationFor(String message) {
  var units = 0;
  for (final rune in message.runes) {
    units += rune >= 0x2E80 ? 2 : 1;
  }
  final ms = 700 + 30 * units;
  if (ms <= feedbackDuration.inMilliseconds) return feedbackDuration;
  if (ms >= feedbackDurationMax.inMilliseconds) return feedbackDurationMax;
  return Duration(milliseconds: ms);
}

// 轻提示上的一个操作（「撤销」）：按钮只有文字，点完提示即关。 见 docs/openspec/changes/component-system/design.md
class FeedbackAction {
  const FeedbackAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;
}

final _queues = Expando<_FeedbackQueue>('feedback queues');

// 显示一条操作轻提示：窄屏在底部，中宽屏在右上角；连续调用按到达顺序排队；[action] 的提示不排队，插到队首立刻显示并拿到自己的时长。 见 docs/openspec/changes/component-system/design.md
void showFeedback(
  BuildContext context,
  String message, {
  FeedbackAction? action,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final queue = _queues[overlay] ??= _FeedbackQueue(
    overlay,
    LiquidGlassScope.of(context),
  );
  final item = _FeedbackItem(
    message: message,
    action: action,
    duration: action == null
        ? feedbackDurationFor(message)
        : _withActionDuration(message),
  );
  if (action == null) {
    queue.add(item);
  } else {
    queue.addNow(item);
  }
}

// 带操作的提示多留一点读按钮的时间,但不超过上限。 见 docs/openspec/changes/component-system/design.md
Duration _withActionDuration(String message) {
  final base = feedbackDurationFor(message);
  final longer = base + const Duration(milliseconds: 500);
  return longer > feedbackDurationMax ? feedbackDurationMax : longer;
}

class _FeedbackItem {
  const _FeedbackItem({
    required this.message,
    required this.duration,
    this.action,
  });

  final String message;
  final Duration duration;
  final FeedbackAction? action;
}

class _FeedbackQueue extends ChangeNotifier {
  _FeedbackQueue(this._overlay, this._backgroundKey);

  final OverlayState _overlay;
  final GlobalKey? _backgroundKey;
  final List<_FeedbackItem> _pending = [];
  Timer? _timer;
  OverlayEntry? _entry;
  int _generation = 0;

  _FeedbackItem? get current => _pending.isEmpty ? null : _pending.first;

  void add(_FeedbackItem item) {
    final start = _pending.isEmpty;
    _pending.add(item);
    if (start) {
      _showEntry();
      _armTimer();
    }
    notifyListeners();
  }

  // 插到队首并立刻显示(带操作的提示不等前面几条)。 见 docs/openspec/changes/component-system/design.md
  void addNow(_FeedbackItem item) {
    _pending.insert(0, item);
    if (_entry == null) _showEntry();
    _armTimer();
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
    _timer = Timer(current?.duration ?? feedbackDuration, dismiss);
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
        final item = widget.queue.current;
        if (item == null) return const SizedBox.shrink();
        final layout = WindowLayout.forSize(MediaQuery.sizeOf(context));
        final insets = MediaQuery.viewPaddingOf(context);
        final text = Text(
          item.message,
          style: Theme.of(context).textTheme.bodyMedium,
        );
        final action = item.action;
        if (layout == WindowLayout.narrow) {
          return LiquidSurface.overlay(
            backgroundKey: widget.backgroundKey,
            child: [
              text
                  .padding(const EdgeInsets.fromLTRB(16, 10, 4, 10))
                  .expandedFlex(),
              if (action == null)
                IconButton(
                  tooltip: 'commonClose'.tr(),
                  onPressed: widget.queue.dismiss,
                  icon: const Icon(Icons.close, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 36,
                    height: 36,
                  ),
                )
              else
                TextButton(
                  onPressed: () {
                    action.onTap();
                    widget.queue.dismiss();
                  },
                  child: Text(action.label),
                ),
            ].row(),
          ).positioned(left: 12, right: 12, bottom: insets.bottom + 12);
        }
        return LiquidSurface.overlay(
              backgroundKey: widget.backgroundKey,
              child:
                  [
                        text,
                        if (action != null) ...[
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () {
                              action.onTap();
                              widget.queue.dismiss();
                            },
                            child: Text(action.label),
                          ),
                        ],
                      ]
                      .row(mainAxisSize: MainAxisSize.min)
                      .paddingSymmetric(horizontal: 16, vertical: 12),
            )
            .constrainedBox(constraints: const BoxConstraints(maxWidth: 420))
            .positioned(top: insets.top + 12, right: 12);
      },
    );
  }
}
