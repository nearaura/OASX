import 'package:flutter/widgets.dart';

import 'package:oasx/themes/page_transition_style.dart';

// 保存页面替换的方向，并等进入动画结束后通知移除被替换的旧页。 见 docs/openspec/changes/skeleton/design.md$5
class PageTransitionDirections extends ValueNotifier<PageTransitionDirection> {
  PageTransitionDirections() : super(PageTransitionDirection.down);

  int _nextId = 0;
  int? _activeId;
  final _completions = <int, VoidCallback>{};

  int? get activeId => _activeId;

  bool get isActive => _activeId != null;

  int begin({
    required PageTransitionDirection direction,
    VoidCallback? onComplete,
  }) {
    final id = ++_nextId;
    _activeId = id;
    value = direction;
    if (onComplete != null) _completions[id] = onComplete;
    return id;
  }

  void complete(int id) {
    final callback = _completions.remove(id);
    if (_activeId == id) {
      _activeId = null;
      value = PageTransitionDirection.down;
    }
    callback?.call();
  }
}

class PageTransitionScope extends InheritedWidget {
  const PageTransitionScope({
    super.key,
    required this.directions,
    required super.child,
  });

  final PageTransitionDirections directions;

  static PageTransitionScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PageTransitionScope>();

  @override
  bool updateShouldNotify(PageTransitionScope oldWidget) =>
      !identical(directions, oldWidget.directions);
}
