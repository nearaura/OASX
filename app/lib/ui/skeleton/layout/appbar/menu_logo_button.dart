import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/l10n/l10n.dart';

// 切换顶栏阿离的动作见 docs/openspec/changes/animated-logo/design.md$2
const _menuLogoMotion = MenuLogoMotion.closeupMoonFan;

enum MenuLogoMotion {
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

  const MenuLogoMotion(this.open, this.close, {this.assetName});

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

class MenuLogoButton extends StatelessWidget {
  const MenuLogoButton({
    super.key,
    required this.menusVisible,
    required this.onPressed,
    this.width = 48,
    this.centered = false,
  });

  static const leftInset = 10.0;
  static const imageSize = 30.0;
  static final imageProvider = AssetImage(_menuLogoMotion.assetPath);

  final bool menusVisible;
  final VoidCallback onPressed;
  final double width;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final alignment = centered ? Alignment.center : Alignment.centerLeft;
    final padding = centered
        ? EdgeInsets.zero
        : const EdgeInsets.only(left: leftInset);
    return IconButton(
      tooltip: menusVisible ? 'menuCollapse'.tr() : 'menuExpand'.tr(),
      alignment: alignment,
      padding: padding,
      iconSize: imageSize,
      constraints: BoxConstraints.tightFor(width: width, height: 48),
      style: IconButton.styleFrom(
        alignment: alignment,
        padding: padding,
        fixedSize: Size(width, 48),
        minimumSize: Size(width, 48),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: _MenuLogo(menusVisible: menusVisible),
      onPressed: onPressed,
    );
  }
}

// 见 docs/openspec/changes/animated-logo/design.md$2
class _MenuLogo extends StatefulWidget {
  const _MenuLogo({required this.menusVisible});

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
    key: const ValueKey('menu-logo'),
    dimension: MenuLogoButton.imageSize,
    child: AnimatedBuilder(
      animation: _progress,
      child: Image(
        key: const ValueKey('menu-logo-frame'),
        image: MenuLogoButton.imageProvider,
        width: MenuLogoButton.imageSize * _framesPerDirection * 2,
        height: MenuLogoButton.imageSize,
        excludeFromSemantics: true,
      ),
      builder: (context, child) {
        final elapsed = (_progress.value * _timeline.last).round();
        final index = _timeline.lastIndexWhere((time) => time <= elapsed);
        final start = widget.menusVisible ? 0 : _framesPerDirection;
        final frame = start + index;
        return [
          child!.positioned(left: -frame * MenuLogoButton.imageSize, top: 0),
        ].stack();
      },
    ),
  );
}
