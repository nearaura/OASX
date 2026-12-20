import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/list_page_row.dart';
import 'package:oasx/ui/common/component/overview_card.dart';
import 'package:oasx/ui/common/component/page_hero.dart';
import 'package:oasx/ui/common/component/read_list_status.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/component/tile_grid.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';
import 'package:oasx/ui/themes/theme.dart';

@RoutePage(name: 'ComponentGalleryRowsRoute')
class ComponentRowsView extends StatefulWidget {
  const ComponentRowsView({super.key});

  static const path = 'componentrowsview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_rows',
      label: '列表与卡片',
      title: '列表与卡片',
    ),
  };

  @override
  State<ComponentRowsView> createState() => _ComponentRowsViewState();
}

class _ComponentRowsViewState extends State<ComponentRowsView> {
  var _switch = true;
  var _read = ReadListStatus.current;

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '列表与卡片',
    intro: '列表行、卡片、概览卡、页面标题区、磁贴网格,以及刷新时的列表状态文字。',
    sections: [
      ComponentShowcaseSection(
        title: 'ListPageRow / ListPageCard',
        note: '单行最低 52、两行 64;图形位 32 宽不带底色;右侧顺序为 数值 · 元信息 · 控件 · ›。',
        children: [
          ListPageCard(
            title: '单行与双行',
            children: [
              ListPageRow(
                icon: Icons.timer_outlined,
                title: '自动化任务',
                meta: '3 个',
                onTap: () {},
              ),
              ListPageRow(
                icon: Icons.dns_outlined,
                title: '后台任务',
                subtitle: '2 个在跑 · 1 个等待',
                value: '运行中',
                metaColor: OasxColors.of(context).success,
                onTap: () {},
              ),
              ListPageRow(
                title: '开关行',
                subtitle: 'trailing 是 Switch 时右内边距收 12',
                trailing: Switch(
                  value: _switch,
                  onChanged: (value) => setState(() => _switch = value),
                ),
              ),
              ListPageRow(
                title: '危险行',
                danger: true,
                icon: Icons.delete_outline,
                onTap: () {},
              ),
              ListPageRow(
                title: '自定义前导',
                leading: const RowCheck(),
                meta: '已选',
                onTap: () {},
              ),
            ],
          ),
          const ListPageRow(
            title: '带标签与附注',
            titleNote: '同义词',
            badge: StatusChip(tone: StatusTone.busy, label: '安装中'),
            chevron: false,
            subtitle: '标签在标题后,副标题在下',
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'ReadListStatus',
        note: '保留列表刷新时不加进度行,只在标题后补一小段状态。',
        children: [
          ComponentStateRow(
            label: '标题',
            child: Text(
              readListHeading('已加载 12 条', _read),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          [
            for (final status in ReadListStatus.values)
              TextButton(
                onPressed: () => setState(() => _read = status),
                child: Text(status.name),
              ),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'OverviewCard / OverviewFooter',
        note: '头像位 52、内缩 16;footer 的色点以头像中线为中心,文字与标题左对齐。',
        children: [
          OverviewCard(
            leading: const OverviewGlyph(Icons.smartphone_outlined),
            title: const Text('手机操控'),
            subtitle: const Text('可以操作手机'),
            footer: const OverviewFooter(tone: StatusTone.ok, text: '无障碍已开启'),
            onTap: () {},
            onFooterTap: () {},
          ),
          OverviewCard(
            leading: OverviewGlyph(
              Icons.language,
              circle: (
                fill: OasxColors.of(context).infoContainer,
                ink: OasxColors.of(context).info,
              ),
            ),
            title: const Text('网页版'),
            subtitle: const Text('在浏览器里打开'),
            trailing: Switch(
              value: _switch,
              onChanged: (value) => setState(() => _switch = value),
            ),
          ),
          [
            const Text('OverviewChevron:'),
            const SizedBox(width: 8),
            const OverviewChevron(),
          ].row(crossAxisAlignment: CrossAxisAlignment.center),
        ],
      ),
      const ComponentShowcaseSection(
        title: 'PageHero / HeroStat',
        note: '数值按数字 + 单位拆开:数字等宽,单位更小更淡。',
        children: [
          PageHero(
            leading: OverviewGlyph(Icons.memory),
            title: '本机引擎',
            subtitle: Text('运行中 · 1.2 GB'),
            stats: [('2 小时', '已运行'), ('34', '对话'), ('1.2 GB', '占用')],
            trailing: StatusChip(tone: StatusTone.ok, label: '正常'),
          ),
          PageHero(
            title: '只有标题',
            titleMaxLines: 1,
            padding: EdgeInsets.fromLTRB(0, 8, 0, 8),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'TileGrid / FeatureCard',
        note: '两列等宽、同行等高;最后一行的空位留白;enabled 为 false 时淡到 45%。',
        children: [
          TileGrid(
            padding: EdgeInsets.zero,
            children: [
              FeatureCard(
                icon: Icons.auto_awesome,
                title: '自动化任务',
                subtitle: '定时提醒和周期任务',
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.language,
                badge: '网页版',
                title: '远程访问',
                subtitle: '在浏览器里打开',
                onTap: () {},
              ),
              FeatureCard(
                icon: Icons.extension_outlined,
                corner: const RowExpandArrow(open: false),
                title: '插件',
                subtitle: '装好的和可以装的',
                onTap: () {},
                circle: (
                  fill: OasxColors.of(context).infoContainer,
                  ink: OasxColors.of(context).info,
                ),
              ),
              const FeatureCard(
                icon: Icons.block,
                title: '不可用',
                subtitle: 'enabled 为 false',
                enabled: false,
              ),
              FeatureCard(
                art: const Icon(Icons.auto_awesome, size: 36),
                title: '艺术字',
                subtitle: 'art 取代圆底图标',
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
