import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/bleed.dart';
import 'package:oasx/ui/common/component/edge_fade.dart';
import 'package:oasx/ui/common/component/expand_reveal.dart';
import 'package:oasx/ui/common/component/fade_in.dart';
import 'package:oasx/ui/common/component/keyboard_motion.dart';
import 'package:oasx/ui/common/component/overscroll_forwarder.dart';
import 'package:oasx/ui/common/component/scroll_edge_fade.dart';
import 'package:oasx/ui/common/component/side_insets.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryLayoutRoute')
class ComponentLayoutView extends StatefulWidget {
  const ComponentLayoutView({super.key});

  static const path = 'componentlayoutview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_layout',
      label: '布局与滚动',
      title: '布局与滚动',
    ),
  };

  @override
  State<ComponentLayoutView> createState() => _ComponentLayoutViewState();
}

class _ComponentLayoutViewState extends State<ComponentLayoutView> {
  var _open = false;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '布局与滚动',
    intro: '折叠与入场、横向安全区、点按高亮溢出、滚动边缘淡出、键盘缓动和嵌套滚动让路。',
    sections: [
      ComponentShowcaseSection(
        title: 'ExpandReveal',
        note: '展开先让出高度再淡入;收起先淡出再收;完全收起后子树才拿掉。',
        children: [
          FilledButton.tonal(
            onPressed: () => setState(() => _open = !_open),
            child: Text(_open ? '收起' : '展开'),
          ),
          ExpandReveal(
            open: _open,
            child:
                const Text(
                      '这里是展开后才出现的内容。收起过程中它一直在,高度平滑收回,'
                      '不会先留下一块空白再缩。',
                    )
                    .paddingAll(8)
                    .container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: 0.05),
                        borderRadius: AppShape.radiusSm,
                      ),
                    ),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'FadeSlideIn / FadeInList',
        note: '首次出现时淡入并上浮 8;同列按 index 错开 30ms,前 8 个才动。',
        children: [
          for (var i = 0; i < 4; i++)
            FadeSlideIn(
              index: i,
              child: Text('第 ${i + 1} 项').paddingSymmetric(vertical: 4),
            ),
          const FadeInList(
            spacing: 4,
            children: [
              Text('FadeInList 一'),
              Text('FadeInList 二'),
              Text('FadeInList 三'),
            ],
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'Bleed',
        note: '高亮比内容宽出 horizontal,内容仍与正文对齐;溢出部分照样能点。',
        children: [
          [
            for (final label in ['第一行', '第二行'])
              Bleed(
                horizontal: 8,
                child: InkWell(
                  onTap: () {},
                  child: Text(label)
                      .paddingSymmetric(horizontal: 8, vertical: 10),
                ),
              ),
          ].column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SideSafeArea / MirroredSideInsets',
        note: '横屏时摄像头挖孔只报在一侧;两侧取同一份内缩,居中布局仍在玻璃正中。',
        children: [
          Builder(
            builder: (context) {
              final media = MediaQuery.of(context);
              final inset = sideInsetFor(media.padding);
              return [
                Text(
                  '当前 sideInsetOf = ${inset.toStringAsFixed(1)},'
                  ' mirror(left/right) = ${MirroredSideInsets.mirror(media.padding)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SideSafeArea(
                  child:
                      Text(
                        'SideSafeArea 内部(没有挖孔时零内缩)',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ).container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: 0.05),
                          borderRadius: AppShape.radiusSm,
                        ),
                      ),
                ),
                MirroredSideInsets(
                  child: Text(
                    'MirroredSideInsets 把上下内缩原样留下',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ].column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
              );
            },
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ScrollEdgeFade',
        note: '只在还有内容可滚的那一端淡出;静止时内容不被压暗。',
        children: [
          ScrollEdgeFade(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              itemCount: 8,
              itemBuilder: (context, index) =>
                  Text('可滚动的第 ${index + 1} 行').paddingSymmetric(vertical: 8),
            ),
          ).sizedBox(height: 140),
        ],
      ),
      ComponentShowcaseSection(
        title: 'HorizontalEdgeFade / EdgeFadeScrollBehavior',
        note: '横向还有内容时那一端淡出 24;只听自己那层滚动,不拦截外层。',
        children: [
          HorizontalEdgeFade(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Text('列 ${index + 1}').container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.05),
                  borderRadius: AppShape.radiusSm,
                ),
              ),
            ),
          ).sizedBox(height: 44),
          ScrollConfiguration(
            behavior: const EdgeFadeScrollBehavior(),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Text('行为列 ${index + 1}'),
            ),
          ).sizedBox(height: 32),
        ],
      ),
      ComponentShowcaseSection(
        title: 'OverscrollForwarder',
        note: '内层滚到边后继续拖,增量转交给外层列表。',
        children: [
          OverscrollForwarder(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const ClampingScrollPhysics(),
                  itemCount: 6,
                  itemBuilder: (context, index) =>
                      Text('内层 ${index + 1}').paddingSymmetric(vertical: 6),
                ),
              )
              .sizedBox(height: 120)
              .container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.12),
                  ),
                  borderRadius: AppShape.radiusSm,
                ),
              ),
        ],
      ),
      const ComponentShowcaseSection(
        title: 'EasedKeyboardInset',
        note: '键盘高度只报最终值时,按 250ms 缓动过去,上面的内容不跳。',
        children: [
          EasedKeyboardInset(
            child: TextField(
              decoration: InputDecoration(labelText: '聚焦后看键盘弹出', isDense: true),
            ),
          ),
        ],
      ),
    ],
  );
}
