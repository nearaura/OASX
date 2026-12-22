import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';

const double _desktopTitleBarHeight = 50;

// 页面顶栏。Windows 桌面渲染为可拖拽的自绘标题栏并带窗口按钮，其余平台沿用原来的 AppBar。 见 docs/openspec/changes/skeleton/design.md
class AppTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTitleBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.toolbarHeight = kToolbarHeight,
    this.titleSpacing,
    this.transparent = false,
  });

  final String title;
  final Widget? leading;
  final Widget? actions;
  final double toolbarHeight;
  final double? titleSpacing;
  final bool transparent;

  @override
  Size get preferredSize => Size.fromHeight(
    usesCustomWindowChrome ? _desktopTitleBarHeight : toolbarHeight,
  );

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    if (!usesCustomWindowChrome) {
      return AppBar(
        backgroundColor: transparent ? Colors.transparent : null,
        surfaceTintColor: transparent ? Colors.transparent : null,
        elevation: transparent ? 0 : null,
        scrolledUnderElevation: transparent ? 0 : null,
        toolbarHeight: toolbarHeight,
        titleSpacing: titleSpacing,
        title: Text(title, style: titleStyle),
        automaticallyImplyLeading: false,
        leading: leading,
        actions: actions == null ? null : [actions!],
      );
    }
    final chrome = DesktopWindowChromeScope.maybeOf(context);
    return Material(
      color: Colors.transparent,
      child: [
        if (leading != null) leading!,
        _WindowDragArea(
          chrome: chrome,
          child: [
            const SizedBox(width: 12),
            Image.asset('assets/images/Icon-app.png', width: 30, height: 30),
            const SizedBox(width: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ).expandedFlex(),
          ].row(),
        ).expandedFlex(),
        if (actions != null) actions!,
        _WindowControls(chrome: chrome),
      ].row().sizedBox(height: _desktopTitleBarHeight),
    );
  }
}

class _WindowDragArea extends StatelessWidget {
  const _WindowDragArea({required this.chrome, required this.child});

  final DesktopWindowChrome? chrome;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return child
        .sizedBox(height: double.infinity)
        .gestureDetector(
          key: const ValueKey('window-drag-area'),
          behavior: HitTestBehavior.translucent,
          onPanStart: (_) {
            final chrome = this.chrome;
            if (chrome != null) unawaited(chrome.startDragging());
          },
          onDoubleTap: () {
            final chrome = this.chrome;
            if (chrome != null) unawaited(chrome.toggleMaximize());
          },
        );
  }
}

class _WindowControls extends StatelessWidget {
  const _WindowControls({required this.chrome});

  final DesktopWindowChrome? chrome;

  @override
  Widget build(BuildContext context) {
    final chrome = this.chrome;
    if (chrome == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final hoverColor = theme.colorScheme.onSurface.withValues(alpha: 0.08);
    final iconColor = theme.colorScheme.onSurface.withValues(alpha: 0.9);
    return [
      _CaptionButton(
        key: const ValueKey('window-minimize'),
        tooltip: 'commonMinimize'.tr(),
        icon: Icons.remove,
        color: iconColor,
        hoverColor: hoverColor,
        onPressed: () => unawaited(chrome.minimize()),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: chrome.maximized,
        builder: (context, maximized, _) => _CaptionButton(
          key: const ValueKey('window-maximize'),
          tooltip: maximized ? 'commonRestore'.tr() : 'commonMaximize'.tr(),
          icon: maximized ? Icons.filter_none : Icons.crop_square,
          // filter_none 字形占满画布，缩到 13 才和 crop_square 的视觉大小一致。 见 docs/openspec/changes/skeleton/design.md
          iconSize: maximized ? 13 : 16,
          color: iconColor,
          hoverColor: hoverColor,
          onPressed: () => unawaited(chrome.toggleMaximize()),
        ),
      ),
      _CaptionButton(
        key: const ValueKey('window-close'),
        tooltip: 'commonClose'.tr(),
        icon: Icons.close,
        color: iconColor,
        hoverColor: const Color(0xffC42B1C),
        hoverIconColor: Colors.white,
        onPressed: () => unawaited(chrome.close()),
      ),
    ].row(mainAxisSize: MainAxisSize.min);
  }
}

class _CaptionButton extends StatefulWidget {
  const _CaptionButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.hoverColor,
    required this.onPressed,
    this.iconSize = 16,
    this.hoverIconColor,
  });

  final String tooltip;
  final IconData icon;
  final double iconSize;
  final Color color;
  final Color hoverColor;
  final Color? hoverIconColor;
  final VoidCallback onPressed;

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child:
            Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: _hovered
                      ? (widget.hoverIconColor ?? widget.color)
                      : widget.color,
                )
                .sizedBox(width: 46, height: double.infinity)
                .coloredBox(_hovered ? widget.hoverColor : Colors.transparent)
                .gestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onPressed,
                ),
      ),
    );
  }
}
