import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/display_image.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/interaction/pressable.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryMotionRoute')
class ComponentMotionView extends StatefulWidget {
  const ComponentMotionView({super.key});

  static const path = 'componentmotionview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_motion',
      label: '动效与图形',
      title: '动效与图形',
    ),
  };

  @override
  State<ComponentMotionView> createState() => _ComponentMotionViewState();
}

class _ComponentMotionViewState extends State<ComponentMotionView> {
  var _count = 3;
  var _swap = 0;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '动效与图形',
    intro: '按压、长按下沉、一笔画的对勾、换字与数字滚动,以及按显示尺寸解码的图片。',
    sections: [
      ComponentShowcaseSection(
        title: 'Pressable',
        note: '复用的交互层:标准档按下缩到 0.97,灵动档换按压光晕;长按与点按都能绑。',
        children: [
          [
            Pressable(
              onTap: () {},
              child: const Text('点我').center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Pressable(
              onLongPress: () {},
              child: const Text('长按我').center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.06),
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Pressable(
              enabled: false,
              child: const Text('不可用').center().container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.03),
                  borderRadius: AppShape.radiusMd,
                ),
              ),
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'HoldLift',
        note: '标准档只有长按;灵动档按住会下沉,松手弹回并越过原尺寸。',
        children: [
          HoldLift(
            onLongPress: () =>
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('长按触发'))),
            child: const Text('长按我').center().container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer
                    .withValues(alpha: 0.6),
                borderRadius: AppShape.radiusMd,
              ),
            ),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'DrawnCheck',
        note: '一笔画出来的对勾,大小跟随 IconTheme;用于安装完成这类一次性确认。',
        children: [
          const [
            DrawnCheck(size: 24),
            SizedBox(width: 12),
            DrawnCheck(size: 24, color: Color(0xFF34C759)),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'FluidTextSwap / FluidFadeIn',
        note: '灵动档下文字交叉淡变、整块淡入;标准档就是原来的子组件。',
        children: [
          [
            FilledButton.tonal(
              onPressed: () => setState(() => _swap++),
              child: const Text('换一句话'),
            ),
            const SizedBox(width: 8),
            FluidTextSwap(
              value: '第 $_swap 句',
              child: Text('第 $_swap 句'),
            ).expandedFlex(),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
          const FluidFadeIn(child: Text('FluidFadeIn:出现时淡入一次')),
        ],
      ),
      ComponentShowcaseSection(
        title: 'RollingCount',
        note: '数字变化时变化的位滚动,多的往上、少的往下;静止与标准档就是普通 Text。',
        children: [
          [
            FilledButton.tonal(
              onPressed: () => setState(() => _count += 1),
              child: const Icon(Icons.add),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () =>
                  setState(() => _count = (_count - 1).clamp(0, 999)),
              child: const Icon(Icons.remove),
            ),
            const SizedBox(width: 16),
            RollingCount(
              '$_count',
              style: AppType.tabular(
                Theme.of(context).textTheme.headlineSmall!,
              ),
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'QuietArc',
        note: '细细一段弧,匀速慢转;没有忽大忽小,眼睛不用追。减少动画时静止。',
        children: [
          [
            QuietArc(color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Text(
              '与长按呼吸是同一档 ${AppMotion.breath.inMilliseconds}ms 节奏',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      ComponentShowcaseSection(
        title: 'imageForDisplay',
        note: '按显示尺寸 × 像素比解码:cover 到框内的比例,两个方向都不拉伸、不多解像素。',
        children: [
          Builder(
            builder: (context) {
              final dpr = MediaQuery.devicePixelRatioOf(context);
              const image = AssetImage('assets/images/Icon-app.png');
              return [
                Image(
                  image: imageForDisplay(
                    image,
                    width: 120,
                    height: 80,
                    pixelRatio: dpr,
                  ),
                  width: 120,
                  height: 80,
                  fit: BoxFit.cover,
                ).clipRRect(borderRadius: AppShape.radiusSm),
                const SizedBox(width: 12),
                Image(
                  image: imageForDisplay(
                    image,
                    width: 80,
                    height: 120,
                    pixelRatio: dpr,
                  ),
                  width: 80,
                  height: 120,
                  fit: BoxFit.cover,
                ).clipRRect(borderRadius: AppShape.radiusSm),
              ].row();
            },
          ),
        ],
      ),
    ],
  );
}
