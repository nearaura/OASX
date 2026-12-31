import 'dart:math' as math;

import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/skeleton/share_state.dart';
import 'package:oasx/ui/common/navigator/menu_data.dart';
import 'package:oasx/ui/common/style/style_gap.dart';
import 'package:oasx/ui/skeleton/layout/glass_capsule.dart';
import 'package:oasx/ui/skeleton/shell_navigation.dart';


// 宽屏顶部横排一级导航。放在固定高度 AppBar 的 logo 右侧，按内容定宽，不使用 AppBar 外的 102dp 胶囊层。 见 docs/openspec/changes/style-sidebar-appbar/design.md
class WideTopNavigation extends ConsumerWidget {
  const WideTopNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(menuProvider);
    final selected = ref.watch(
      shareStateProvider.select((state) => state.selectedGroupId),
    );
    final ordered = [
      ...all.where((item) => item.id == 'home'),
      ...all.where((item) => item.id == 'settings'),
      ...all.where((item) => item.id != 'home' && item.id != 'settings'),
    ];
    final selectedIndex = ordered.indexWhere((item) => item.id == selected);
    final navigation = ref.read(shellNavigationProvider);
    final tabs = [
      for (final item in ordered) _tab(item),
    ];
    final contentWidth =
        ordered.length * OasxGlassCapsule.topTabWidth +
        OasxGlassCapsule.topHorizontalPadding * 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? math.min(contentWidth, constraints.maxWidth)
            : contentWidth;
        return _GlassCapsuleViewport(
          tabs: tabs,
          selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
          contentWidth: contentWidth,
          width: width,
          scrollable: contentWidth > width,
          onTabSelected: (index) =>
              navigation.openMenuDefault(ordered[index].id),
        ).sizedBox(width: width, height: OasxGlassCapsule.topCapsuleHeight);
      },
    );
  }
}

GlassTab _tab(MenuItem item) => GlassTab(
  icon: item.id == 'home' || item.id == 'settings'
      ? Icon(item.icon)
      : [
          Icon(item.icon),
          const SizedBox(width: 4),
          Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis).flex(),
        ].row(mainAxisSize: MainAxisSize.min),
  label: null,
  semanticLabel: item.label,
  semanticsIdentifier: 'wide-top-${item.id}',
);

class _GlassCapsuleViewport extends StatefulWidget {
  const _GlassCapsuleViewport({
    required this.tabs,
    required this.selectedIndex,
    required this.contentWidth,
    required this.width,
    required this.scrollable,
    required this.onTabSelected,
  });

  final List<GlassTab> tabs;
  final int selectedIndex;
  final double contentWidth;
  final double width;
  final bool scrollable;
  final ValueChanged<int> onTabSelected;

  @override
  State<_GlassCapsuleViewport> createState() => _GlassCapsuleViewportState();
}

class _GlassCapsuleViewportState extends State<_GlassCapsuleViewport> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 顶部导航只要选中项的玻璃指示器，不要整条胶囊玻璃背景：GlassTabBar 的轨道材质用透明设置，指示器沿用库默认。 见 docs/openspec/changes/style-sidebar-appbar/design.md
    return SingleChildScrollView(
      key: const ValueKey('wide-top-scroll'),
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      child: [
        GlassTabBar.bottom(
          key: const ValueKey('wide-top-navigation'),
          tabs: widget.tabs,
          selectedIndex: widget.selectedIndex,
          onTabSelected: widget.onTabSelected,
          tabWidth: null,
          horizontalPadding: OasxGlassCapsule.topHorizontalPadding,
          verticalPadding: OasxGlassCapsule.topVerticalPadding,
          barHeight: OasxGlassCapsule.topBarHeight,
          interactionBehavior: OasxGlassCapsule.interactionBehavior,
          iconSize: OasxGlassCapsule.iconSize,
          labelFontSize: OasxGlassCapsule.labelFontSize,
          iconLabelSpacing: OasxGlassCapsule.iconLabelSpacing,
          settings: OasxGlassCapsule.barTransparentSettings,
          barBorderRadius: 0,
          showIndicator: true,
        )
            .sizedWidth(widget.contentWidth)
            .sizedBox(height: OasxGlassCapsule.topCapsuleHeight),
        if (widget.scrollable)
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('wide-top-scroll-drag'),
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (details) {
                if (!_scrollController.hasClients) return;
                final position = _scrollController.position;
                final next = (_scrollController.offset - details.delta.dx)
                    .clamp(0.0, position.maxScrollExtent)
                    .toDouble();
                if (next != _scrollController.offset) {
                  _scrollController.jumpTo(next);
                }
              },
            ),
          ),
      ].stack(),
    ).clipRect();
  }
}
