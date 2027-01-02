import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/widgets.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/themes/motion.dart';

const int _revealGroupLimit = 10;
const Duration _revealStep = AppMotion.stagger;
const Duration _revealItem = AppMotion.quick;
const Duration _revealDuration = Duration(milliseconds: 430);
const double _revealSlide = 6.0;
const double _placementSlide = 20.0;
const double _switchSlide = 12.0;

// 宽屏侧栏展开 / 收起与顶部 / 左侧布局切换的容器：宽度裁切 + 子项错峰淡入；布局切换时旧内容向右离场、新内容从左进入。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SidebarReveal extends StatefulWidget {
  const SidebarReveal({
    super.key,
    required this.visible,
    required this.width,
    required this.child,
    this.replayTrigger,
  });

  final bool visible;
  final double width;
  final Widget child;
  final Object? replayTrigger;

  @override
  State<SidebarReveal> createState() => _SidebarRevealState();
}

class _SidebarRevealState extends State<SidebarReveal>
    with TickerProviderStateMixin {
  late final AnimationController _incoming =
      AnimationController(
        vsync: this,
        duration: _revealDuration,
        value: widget.visible ? 1 : 0,
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && mounted) setState(() {});
      });

  late final AnimationController _outgoing =
      AnimationController(vsync: this, duration: _revealDuration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.dismissed &&
              mounted &&
              _outgoingChild != null) {
            setState(() => _outgoingChild = null);
          }
        });

  late final Animation<double> _size = CurvedAnimation(
    parent: _incoming,
    curve: AppMotion.std,
  );

  Widget? _outgoingChild;
  late double _widthFrom = widget.visible ? widget.width : 0;
  late double _widthTo = widget.width;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final duration = AppMotion.of(context, _revealDuration);
    _incoming.duration = duration;
    _outgoing.duration = duration;
  }

  @override
  void didUpdateWidget(covariant SidebarReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final duration = AppMotion.of(context, _revealDuration);
    _incoming.duration = duration;
    _outgoing.duration = duration;
    final toggled = widget.visible != oldWidget.visible;
    final placementChanged = widget.replayTrigger != oldWidget.replayTrigger;
    if (toggled) {
      _cancelOutgoing();
      _widthFrom = 0;
      _widthTo = widget.width;
      if (widget.visible) {
        _incoming.forward(from: placementChanged ? 0 : null);
      } else {
        _incoming.reverse();
      }
      return;
    }
    if (placementChanged && widget.visible) {
      _outgoingChild = oldWidget.child;
      _outgoing.value = 1;
      _outgoing.reverse();
      _widthFrom = oldWidget.width;
      _widthTo = widget.width;
      _incoming.forward(from: 0);
      return;
    }
    if (widget.width != oldWidget.width) {
      _widthTo = widget.width;
      if (!widget.visible) _widthFrom = 0;
    }
  }

  void _cancelOutgoing() {
    if (_outgoingChild == null) return;
    _outgoingChild = null;
    _outgoing.stop();
    _outgoing.value = 0;
  }

  @override
  void dispose() {
    _incoming.dispose();
    _outgoing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && _incoming.isDismissed && _outgoingChild == null) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: Listenable.merge([_incoming, _outgoing]),
      builder: (context, _) {
        final width = ui.lerpDouble(_widthFrom, _widthTo, _size.value) ?? 0;
        final current = SidebarRevealScope(
          animation: _incoming,
          slideDistance: _outgoingChild == null
              ? _revealSlide
              : _placementSlide,
          child: widget.child,
        );
        final outgoing = _outgoingChild;
        return OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          child: [
            if (outgoing != null)
              ExcludeSemantics(
                child: ExcludeFocus(
                  child: IgnorePointer(
                    child: SidebarRevealScope(
                      animation: _outgoing,
                      exiting: true,
                      slideDistance: _placementSlide,
                      child: outgoing,
                    ),
                  ),
                ),
              ),
            current,
          ].stack(alignment: Alignment.topLeft),
        ).clipRRect(clipBehavior: Clip.hardEdge).sizedBox(width: width);
      },
    );
  }
}

// 一级菜单切换时让新的二级菜单内容从左错峰进入；侧栏整体展开/收起时让出控制权给外层进度。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SubmenuReveal extends StatefulWidget {
  const SubmenuReveal({
    super.key,
    required this.replayTrigger,
    required this.child,
  });

  final Object? replayTrigger;
  final Widget child;

  @override
  State<SubmenuReveal> createState() => _SubmenuRevealState();
}

class _SubmenuRevealState extends State<SubmenuReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: _revealDuration, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) setState(() {});
        });

  Animation<double>? _outer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final outer = SidebarRevealScope.maybeOf(context)?.animation;
    if (identical(outer, _outer)) return;
    _outer?.removeListener(_onOuter);
    _outer = outer;
    _outer?.addListener(_onOuter);
  }

  void _onOuter() {
    if (!_controller.isAnimating) return;
    if (_outer?.status == AnimationStatus.completed) return;
    _controller.stop();
    _controller.value = 1;
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant SubmenuReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.replayTrigger == oldWidget.replayTrigger) return;
    if (_outer != null && _outer!.status != AnimationStatus.completed) return;
    _controller.duration = AppMotion.of(context, _revealDuration);
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _outer?.removeListener(_onOuter);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.value == 1 && !_controller.isAnimating) return widget.child;
    return SidebarRevealScope(
      animation: _controller,
      slideDistance: _switchSlide,
      child: widget.child,
    );
  }
}

// 给菜单项提供展开 / 收起进度的 InheritedWidget；没有挂 [SidebarReveal] 的地方菜单直接显示。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class SidebarRevealScope extends InheritedWidget {
  const SidebarRevealScope({
    super.key,
    required this.animation,
    required super.child,
    this.exiting = false,
    this.slideDistance = _revealSlide,
  });

  final Animation<double> animation;
  final bool exiting;
  final double slideDistance;

  static SidebarRevealScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SidebarRevealScope>();

  @override
  bool updateShouldNotify(SidebarRevealScope oldWidget) =>
      animation != oldWidget.animation ||
      exiting != oldWidget.exiting ||
      slideDistance != oldWidget.slideDistance;
}

// 菜单里的一组（一个顶层菜单组及其子项）按 [index] 错峰淡入；超过 10 组后与第 10 组同步。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class MenuRevealGroup extends StatelessWidget {
  const MenuRevealGroup({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = SidebarRevealScope.maybeOf(context);
    if (scope == null || AppMotion.reduced(context)) return child;
    final animation = scope.animation;
    final slot = index < _revealGroupLimit ? index : _revealGroupLimit - 1;
    final startUs = slot * _revealStep.inMicroseconds;
    final totalUs = _revealDuration.inMicroseconds;
    final itemUs = _revealItem.inMicroseconds;
    final direction =
        (scope.exiting ? 1.0 : -1.0) *
        (Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0);
    final distance = scope.slideDistance;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final progress = ((animation.value * totalUs - startUs) / itemUs).clamp(
          0.0,
          1.0,
        );
        final value = AppMotion.enter.transform(progress);
        return child!
            .opacity(value, alwaysIncludeSemantics: true)
            .translate(offset: Offset(direction * distance * (1 - value), 0));
      },
      child: child,
    );
  }
}
