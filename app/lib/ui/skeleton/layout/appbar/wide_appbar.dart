import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/ui/common/layout/app_title_bar.dart';
import 'package:oasx/ui/skeleton/layout/appbar/appbar.dart';
import 'package:oasx/ui/skeleton/layout/menu/wide_top_navigation.dart';
import 'package:oasx/ui/ui_state/skeleton/appbar_state.dart';
import 'package:oasx/ui/ui_state/skeleton/wide_screen_state.dart';

// 修改这里切换顶栏阿离的动作。
const _menuLogoMotion = _MenuLogoMotion.closeupMoonFan;

enum _MenuLogoMotion {
  closeupMoonFan(_fanOpen, _fanClose, assetName: 'closeup_moon_fan'),
  closeupSweepingFan(_fanOpen, _fanClose, assetName: 'closeup_sweeping_fan'),
  closeupSideWink(_closeupOpen, _closeupClose, assetName: 'closeup_side_wink'),
  closeupHybrid(
    [0, 20, 40, 60, 70, 90, 100, 130, 170, 210, 250, 340],
    [0, 30, 60, 90, 120, 150, 180, 210, 230, 250, 270, 300],
    assetName: 'closeup_hybrid',
  ),
  closeupMirror(_closeupOpen, _closeupClose, assetName: 'closeup_mirror'),
  closeupWink(_closeupOpen, _closeupClose, assetName: 'closeup_wink'),
  playful(
    [0, 30, 45, 70, 100, 130, 160, 190, 220, 260, 300, 340],
    [0, 35, 60, 90, 120, 145, 170, 190, 215, 240, 270, 300],
  ),
  dancer(
    [0, 35, 65, 90, 120, 150, 195, 230, 260, 300, 340, 380],
    [0, 25, 50, 75, 100, 125, 150, 175, 200, 225, 260, 300],
  ),
  quiet(
    [0, 28, 56, 84, 112, 140, 168, 196, 224, 252, 280, 340],
    [0, 25, 50, 75, 100, 125, 150, 175, 200, 225, 250, 300],
  );

  const _MenuLogoMotion(this.open, this.close, {this.assetName});

  static const _fanOpen = [
    0,
    25,
    50,
    75,
    100,
    130,
    165,
    195,
    225,
    255,
    300,
    360,
  ];
  static const _fanClose = [
    0,
    20,
    42,
    65,
    95,
    125,
    155,
    185,
    215,
    245,
    280,
    320,
  ];

  static const _closeupOpen = [
    0,
    30,
    60,
    90,
    120,
    150,
    180,
    210,
    240,
    270,
    310,
    340,
  ];
  static const _closeupClose = [
    0,
    30,
    50,
    80,
    110,
    140,
    170,
    200,
    230,
    250,
    270,
    300,
  ];

  final List<int> open;
  final List<int> close;
  final String? assetName;

  String get assetPath => 'assets/images/menu_ali/${assetName ?? name}.webp';
}

class WideAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const WideAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.content,
    this.toolbarHeight,
    this.titleSpacing,
    this.transparent = true,
  });

  final String? title;
  final Widget? leading;
  final Widget? actions;
  final Widget? content;
  final double? toolbarHeight;
  final double? titleSpacing;
  final bool transparent;

  @override
  Size get preferredSize =>
      AppTitleBar.sizeFor(toolbarHeight ?? kAppTitleBarDesktopHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(
      appBarStateProvider.select((state) => state.showTopMenu),
    );
    return AppTitleBar(
      transparent: transparent,
      toolbarHeight: toolbarHeight ?? kAppTitleBarDesktopHeight,
      titleSpacing: titleSpacing ?? 2,
      title: '',
      titleWidget: top || content != null
          ? null
          : SkeletonPageTitle(
              format: (state) {
                final instanceId = state.instanceId;
                final rawTitle = title ?? state.title;
                return instanceId == null
                    ? 'OASX · $rawTitle'
                    : 'OASX / ${instanceId.toUpperCase()} / $rawTitle';
              },
            ),
      leading: leading ?? const _WideMenuToggle(),
      showAppIcon: leading != null,
      content: content ?? (top ? const WideTopNavigation() : null),
      actions: actions,
    );
  }
}

class _WideMenuToggle extends ConsumerWidget {
  const _WideMenuToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menusVisible = ref.watch(
      appBarStateProvider.select((state) => state.menusVisible),
    );
    return IconButton(
      tooltip: menusVisible ? 'menuCollapse'.tr() : 'menuExpand'.tr(),
      key: const ValueKey('wide-menu-toggle'),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 10),
      iconSize: _MenuLogo.size,
      style: IconButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 10),
        minimumSize: const Size(48, 48),
      ),
      icon: _MenuLogo(menusVisible: menusVisible),
      onPressed: () => ref.read(wideScreenStateProvider.notifier).toggleMenus(),
    );
  }
}

// 见 docs/openspec/changes/animated-logo/design.md$2
class _MenuLogo extends StatefulWidget {
  const _MenuLogo({required this.menusVisible});

  static const size = 30.0;

  final bool menusVisible;

  @override
  State<_MenuLogo> createState() => _MenuLogoState();
}

class _MenuLogoState extends State<_MenuLogo>
    with SingleTickerProviderStateMixin {
  static const _framesPerDirection = 12;

  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: 1,
  );

  List<int> get _timeline =>
      widget.menusVisible ? _menuLogoMotion.open : _menuLogoMotion.close;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _progress.value = 1;
  }

  @override
  void didUpdateWidget(covariant _MenuLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.menusVisible == widget.menusVisible) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 1;
      return;
    }
    final duration = _timeline.last;
    final start = _progress.isAnimating ? _timeline[1] : 0;
    _progress.value = start / duration;
    _progress.animateTo(1, duration: Duration(milliseconds: duration - start));
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    key: const ValueKey('wide-menu-logo'),
    dimension: _MenuLogo.size,
    child: AnimatedBuilder(
      animation: _progress,
      child: Image.asset(
        _menuLogoMotion.assetPath,
        width: _MenuLogo.size * _framesPerDirection * 2,
        height: _MenuLogo.size,
        excludeFromSemantics: true,
      ),
      builder: (context, child) {
        final elapsed = (_progress.value * _timeline.last).round();
        final index = _timeline.lastIndexWhere((time) => time <= elapsed);
        final start = widget.menusVisible ? 0 : _framesPerDirection;
        final frame = start + index;
        return Stack(
          children: [
            Positioned(
              key: const ValueKey('wide-menu-logo-frame'),
              left: -frame * _MenuLogo.size,
              top: 0,
              child: child!,
            ),
          ],
        );
      },
    ),
  );
}
