import 'dart:async';

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/window_chrome.dart';

const double kAppTitleBarDesktopHeight = 50;

// 宽屏顶部横排与 AppTitleBar 共用同一套 Windows 窗口拖拽和窗口控制。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class WindowDragArea extends StatelessWidget {
  const WindowDragArea({super.key, required this.child, this.dragKey});

  final Widget child;
  final Key? dragKey;

  @override
  Widget build(BuildContext context) {
    final chrome = DesktopWindowChromeScope.maybeOf(context);
    return child
        .sizedBox(height: double.infinity)
        .gestureDetector(
          key: dragKey ?? const ValueKey('window-drag-area'),
          behavior: HitTestBehavior.translucent,
          onPanStart: (_) {
            if (chrome != null) unawaited(chrome.startDragging());
          },
          onDoubleTap: () {
            if (chrome != null) unawaited(chrome.toggleMaximize());
          },
        );
  }
}

class WindowControls extends StatelessWidget {
  const WindowControls({super.key});

  @override
  Widget build(BuildContext context) =>
      _WindowControls(chrome: DesktopWindowChromeScope.maybeOf(context));
}

// 页面顶栏。Windows 桌面渲染为可拖拽的自绘标题栏并带窗口按钮，其余平台沿用原来的 AppBar。 见 docs/openspec/changes/skeleton/design.md
class AppTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTitleBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.leading,
    this.leadingWidth,
    this.contentSpacing = 8,
    this.content,
    this.actions,
    this.toolbarHeight = kToolbarHeight,
    this.titleSpacing,
    this.transparent = false,
    this.customWindowChrome,
    this.showAppIcon = true,
  });

  final String title;
  final Widget? titleWidget;
  final Widget? leading;
  final double? leadingWidth;
  final double contentSpacing;
  final Widget? content;
  final Widget? actions;
  final double toolbarHeight;
  final double? titleSpacing;
  final bool transparent;
  final bool? customWindowChrome;
  final bool showAppIcon;

  static Size sizeFor(double toolbarHeight, {bool? customWindowChrome}) =>
      Size.fromHeight(
        (customWindowChrome ?? usesCustomWindowChrome)
            ? kAppTitleBarDesktopHeight
            : toolbarHeight,
      );

  @override
  Size get preferredSize =>
      sizeFor(toolbarHeight, customWindowChrome: customWindowChrome);

  @override
  Widget build(BuildContext context) {
    final customChrome = customWindowChrome ?? usesCustomWindowChrome;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final titleChild = titleWidget == null
        ? Text(
            title,
            maxLines: customChrome ? 1 : null,
            overflow: customChrome ? TextOverflow.ellipsis : null,
            style: titleStyle,
          )
        : DefaultTextStyle.merge(
            style: titleStyle,
            maxLines: customChrome ? 1 : null,
            overflow: customChrome ? TextOverflow.ellipsis : null,
            child: titleWidget!,
          );
    if (!customChrome) {
      return AppBar(
        backgroundColor: transparent ? Colors.transparent : null,
        surfaceTintColor: transparent ? Colors.transparent : null,
        elevation: transparent ? 0 : null,
        scrolledUnderElevation: transparent ? 0 : null,
        toolbarHeight: toolbarHeight,
        titleSpacing: titleSpacing,
        title: content ?? titleChild,
        automaticallyImplyLeading: false,
        leading: leading,
        leadingWidth: leadingWidth,
        actions: actions == null ? null : [actions!],
      );
    }
    final appIcon = Image.asset(
      'assets/images/Icon-app.png',
      width: 30,
      height: 30,
    );
    return Material(
      color: Colors.transparent,
      child: [
        if (leading != null) leading!,
        if (content != null)
          [
            const WindowDragArea(
              dragKey: ValueKey('window-drag-area'),
              child: SizedBox.expand(),
            ),
            [
                  if (showAppIcon) ...[const SizedBox(width: 12), appIcon],
                  SizedBox(width: contentSpacing),
                  content!.flex(),
                ]
                .row(mainAxisSize: MainAxisSize.min)
                .align(alignment: Alignment.centerLeft),
          ].stack(fit: StackFit.expand).expandedFlex()
        else
          WindowDragArea(
            child: [
              const SizedBox(width: 12),
              if (showAppIcon) ...[appIcon, const SizedBox(width: 8)],
              titleChild.expandedFlex(),
            ].row(),
          ).expandedFlex(),
        if (actions != null) actions!,
        const WindowControls(),
      ].row().sizedBox(height: kAppTitleBarDesktopHeight),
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
