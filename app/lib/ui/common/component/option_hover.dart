import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/themes/motion.dart';

// 卡片内单个选项的悬停覆盖：只铺满当前选项槽位，不覆盖同卡其他选项。 见 docs/openspec/changes/component-system/design.md$4
class OptionHoverSurface extends StatefulWidget {
  const OptionHoverSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  // 选项内行仍保留按下高亮，悬停填充改由该选项统一绘制。 见 docs/openspec/changes/component-system/design.md$4
  static bool disablesRowHoverOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OptionHoverScope>() != null;

  @override
  State<OptionHoverSurface> createState() => _OptionHoverSurfaceState();
}

class _OptionHoverSurfaceState extends State<OptionHoverSurface> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final hoverColor = Theme.of(context).hoverColor;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: _OptionHoverScope(
        child: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _hovered ? 1 : 0,
                duration: AppMotion.of(context, AppMotion.press),
                child: ColoredBox(color: hoverColor),
              ),
            ),
          ),
          widget.child.padding(widget.padding),
        ].stackPassthrough(),
      ),
    );
  }
}

class _OptionHoverScope extends InheritedWidget {
  const _OptionHoverScope({required super.child});

  @override
  bool updateShouldNotify(_OptionHoverScope oldWidget) => false;
}
