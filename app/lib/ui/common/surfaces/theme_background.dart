import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/ui/common/wallpaper/wallpaper_backdrop.dart';
import 'package:oasx/ui/themes/backdrop.dart';

// 主壳页面的整屏背景：壁纸或主题渐变放在 [Scaffold] 后面，AppBar、侧栏和各页面共用。 见 docs/openspec/changes/theme/design.md
class ThemeBackdrop extends StatelessWidget {
  const ThemeBackdrop({super.key});

  @override
  Widget build(BuildContext context) => const GlassBackgroundSource(
    child: WallpaperBackdrop(child: SizedBox.expand()),
  );
}

class ThemeBackground extends StatelessWidget {
  const ThemeBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AppBackdrop(child: child);
}
