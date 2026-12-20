import 'package:auto_route/auto_route.dart';
import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:oasx/ui/common/component/breadcrumb_row.dart';
import 'package:oasx/ui/common/component/capsule_chip.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/search_capsule.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/navigator/menu_destination.dart';
import 'package:oasx/ui/home/component_gallery/component_showcase_section.dart';

@RoutePage(name: 'ComponentGalleryBasicsRoute')
class ComponentBasicsView extends StatefulWidget {
  const ComponentBasicsView({super.key});

  static const path = 'componentbasicsview';
  static const routeMeta = {
    MainDestination.metaKey: MainDestination(
      primaryMenuId: 'home',
      id: 'component_gallery_basics',
      label: '基础组件',
      title: '基础组件',
    ),
  };

  @override
  State<ComponentBasicsView> createState() => _ComponentBasicsViewState();
}

class _ComponentBasicsViewState extends State<ComponentBasicsView> {
  var _tone = StatusTone.ok;
  var _filter = 0;
  var _pill = 0;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ComponentGalleryPage(
    title: '基础组件',
    intro: '状态、胶囊、分段控件、搜索框与面包屑。',
    sections: [
      ComponentShowcaseSection(
        title: 'StatusDot / StatusChip',
        note: '颜色不是唯一信号,busy 时缓慢呼吸;换状态时底色和文字一起渐变。',
        children: [
          for (final tone in StatusTone.values)
            ComponentStateRow(
              label: tone.name,
              child: StatusChip(tone: tone, label: statusLabel(tone)),
            ),
          ComponentStateRow(
            label: '可点',
            child: StatusChip(
              tone: _tone,
              label: statusLabel(_tone),
              onTap: () => setState(() {
                _tone = StatusTone
                    .values[(_tone.index + 1) % StatusTone.values.length];
              }),
            ),
          ),
          ComponentStateRow(
            label: '圆点',
            child: [
              for (final tone in StatusTone.values)
                StatusDot(tone: tone).paddingOnly(right: 12),
            ].row(),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'CapsuleChoiceChip',
        note: '筛选不是主操作:未选很淡,选中是墨色实心。',
        children: [
          [
            for (final label in ['全部', '效率', '娱乐'])
              CapsuleChoiceChip(
                label: label,
                selected: _filter == ['全部', '效率', '娱乐'].indexOf(label),
                onSelected: () =>
                    setState(() => _filter = ['全部', '效率', '娱乐'].indexOf(label)),
              ),
          ].row(spacing: 8),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SegmentedPill',
        note: '等宽胶囊分段,按住滑块可拖动;关掉 expand 时按最长标签定宽。',
        children: [
          SegmentedPill<int>(
            segments: const [
              PillSegment(0, '跟随系统'),
              PillSegment(1, '浅色'),
              PillSegment(2, '深色'),
            ],
            selected: _pill,
            onChanged: (value) => setState(() => _pill = value),
          ),
          ComponentStateRow(
            label: '自然宽',
            child: SegmentedPill<int>(
              segments: const [PillSegment(0, '开'), PillSegment(1, '关')],
              selected: _pill == 0 ? 0 : 1,
              expand: false,
              onChanged: (value) => setState(() => _pill = value),
            ),
          ),
        ],
      ),
      ComponentShowcaseSection(
        title: 'SearchCapsule / SearchCapsuleButton',
        note: '玻璃位与清除键各占 44,有无文字时输入框都不跳。',
        children: [
          SearchCapsule(
            controller: _search,
            hint: '搜索设置',
            onChanged: (_) => setState(() {}),
            onClear: () => setState(_search.clear),
          ),
          SearchCapsuleButton(hint: '搜索设置', onTap: () {}),
        ],
      ),
      ComponentShowcaseSection(
        title: 'BreadcrumbRow / BreadcrumbCapsule',
        note: '一行横向滚动,始终滚到当前(最后)一级;当前级不可点。',
        children: [
          BreadcrumbRow(
            crumbs: const [
              (label: '工具', path: '/tools'),
              (label: '自动化', path: '/tools/automation'),
              (label: '新建任务', path: '/tools/automation/new'),
            ],
            onTap: (_) {},
          ),
          [
            BreadcrumbCapsule(label: '已选', current: true, onTap: () {}),
            const SizedBox(width: 8),
            BreadcrumbCapsule(label: '可点', current: false, onTap: () {}),
          ].row(),
        ],
      ),
      ComponentShowcaseSection(
        title: 'RowCheck / RowExpandArrow',
        note: '按字形墨迹对齐行尾,不是按字形框;展开箭头转半圈但墨迹不动。',
        children: [
          [
            const RowCheck(),
            const RowCheck(visible: false),
            const SizedBox(width: 16),
            const RowExpandArrow(open: true),
            const SizedBox(width: 16),
            const RowExpandArrow(open: false),
          ].row(),
        ],
      ),
    ],
  );
}

String statusLabel(StatusTone tone) => switch (tone) {
  StatusTone.ok => '运行中',
  StatusTone.busy => '连接中',
  StatusTone.warn => '需注意',
  StatusTone.error => '失败',
  StatusTone.idle => '已停止',
};
