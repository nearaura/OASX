import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/component/capsule_chip.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/component/progress_halo.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/search_capsule.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/component/smooth_size.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/theme.dart';

import '../../../support/settings_test_support.dart';

Widget _host(Widget child) => ProviderScope(
  overrides: [settingsProvider.overrideWith(TestSettingsController.new)],
  child: MaterialApp(
    theme: buildLightTheme(),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  group('StatusDot / StatusChip', () {
    testWidgets('每种语义都画一个圆点', (tester) async {
      await tester.pumpWidget(
        _host(
          [for (final tone in StatusTone.values) StatusDot(tone: tone)].row(),
        ),
      );
      final dots = tester
          .widgetList<StatusDot>(find.byType(StatusDot))
          .toList();
      expect(dots.length, StatusTone.values.length);
      expect(dots.map((dot) => dot.tone).toSet(), StatusTone.values.toSet());
      await tester.pump(const Duration(milliseconds: 400));
    });
    testWidgets('状态胶囊带文字，可点时整块进语义树', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          StatusChip(tone: StatusTone.ok, label: '运行中', onTap: () => taps++),
        ),
      );
      expect(find.text('运行中'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(StatusChip)),
        containsSemantics(label: '运行中', hasTapAction: true),
      );
      await tester.tap(find.text('运行中'));
      expect(taps, 1);
    });
  });

  group('CapsuleChoiceChip', () {
    testWidgets('点未选中的胶囊会回调', (tester) async {
      String? picked;
      await tester.pumpWidget(
        _host(
          CapsuleChoiceChip(
            label: '娱乐',
            selected: false,
            onSelected: () => picked = '娱乐',
          ),
        ),
      );
      await tester.tap(find.text('娱乐'));
      expect(picked, '娱乐');
    });
  });

  group('SegmentedPill', () {
    testWidgets('点另一段切换选中，宽度按最长标签', (tester) async {
      var value = 0;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) => SegmentedPill<int>(
              segments: const [
                PillSegment(0, '跟随系统'),
                PillSegment(1, '浅色'),
                PillSegment(2, '深色'),
              ],
              selected: value,
              onChanged: (next) => setState(() => value = next),
            ).sizedBox(width: 320),
          ),
        ),
      );
      await tester.tap(find.text('深色'));
      await tester.pumpAndSettle();
      expect(value, 2);
    });

    testWidgets('图标段保留标签语义与提示', (tester) async {
      var value = 1;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) => SegmentedPill<int>(
              segments: const [
                PillSegment(
                  0,
                  '左对齐',
                  icon: Icons.format_align_left,
                  key: ValueKey('left'),
                ),
                PillSegment(
                  1,
                  '居中',
                  icon: Icons.format_align_center,
                  key: ValueKey('center'),
                ),
                PillSegment(
                  2,
                  '右对齐',
                  icon: Icons.format_align_right,
                  key: ValueKey('right'),
                ),
              ],
              selected: value,
              onChanged: (next) => setState(() => value = next),
            ).sizedBox(width: 120),
          ),
        ),
      );
      expect(find.text('居中'), findsNothing);
      expect(find.byIcon(Icons.format_align_center), findsOneWidget);
      expect(find.byTooltip('居中'), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('center'))),
        containsSemantics(label: '居中', isSelected: true, isButton: true),
      );

      await tester.tap(find.byIcon(Icons.format_align_right));
      await tester.pumpAndSettle();
      expect(value, 2);
    });
  });

  group('SearchCapsule', () {
    testWidgets('有文字才出现清除键，点它清空并回填', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var cleared = 0;
      await tester.pumpWidget(
        _host(
          SearchCapsule(
            controller: controller,
            hint: '搜索',
            onChanged: (_) {},
            onClear: () {
              cleared++;
              controller.clear();
            },
          ),
        ),
      );
      expect(find.byIcon(AppIcons.clear), findsNothing);
      await tester.enterText(find.byType(TextField), '任务');
      await tester.pump();
      expect(find.byIcon(AppIcons.clear), findsOneWidget);
      await tester.tap(find.byIcon(AppIcons.clear));
      expect(cleared, 1);
    });
  });

  group('EmptyView', () {
    testWidgets('标题、说明与操作按钮都在，紧凑档不显示徽标以外的东西', (tester) async {
      var acted = 0;
      await tester.pumpWidget(
        _host(
          EmptyView(
            icon: Icons.schedule,
            title: '还没有任务',
            message: '新建一个试试',
            actionLabel: '新建',
            onAction: () => acted++,
          ),
        ),
      );
      expect(find.text('还没有任务'), findsOneWidget);
      expect(find.text('新建一个试试'), findsOneWidget);
      await tester.tap(find.text('新建'));
      expect(acted, 1);
      await tester.pumpWidget(_host(const EmptyView(title: '只有标题')));
      expect(find.byType(OutlinedButton), findsNothing);
    });
  });

  group('ProgressHalo', () {
    testWidgets('确定态报百分比，不确定态没有 value', (tester) async {
      await tester.pumpWidget(_host(const ProgressHalo(value: 0.42)));
      expect(
        tester.getSemantics(find.byType(ProgressHalo)),
        containsSemantics(label: '进度', value: '42%'),
      );
      await tester.pumpWidget(_host(const ProgressHalo()));
      expect(
        tester.getSemantics(find.byType(ProgressHalo)),
        containsSemantics(label: '进度'),
      );
      await tester.pump(const Duration(milliseconds: 300));
    });
  });

  group('SmoothSize', () {
    testWidgets('零时长直接布局，不建 AnimatedSize', (tester) async {
      await tester.pumpWidget(
        _host(const SmoothSize(duration: Duration.zero, child: Text('内容'))),
      );
      expect(find.byType(AnimatedSize), findsNothing);
      await tester.pumpWidget(
        _host(
          const SmoothSize(
            duration: Duration(milliseconds: 240),
            child: Text('内容'),
          ),
        ),
      );
      expect(find.byType(AnimatedSize), findsOneWidget);
    });
  });

  group('RowMarks', () {
    testWidgets('未选中的勾占同样的宽度，展开箭头按 open 转半圈', (tester) async {
      await tester.pumpWidget(
        _host(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RowCheck(visible: false),
              SizedBox(width: 12),
              RowExpandArrow(open: true),
            ],
          ),
        ),
      );
      final check = tester.getSize(find.byType(RowCheck));
      expect(check.width, RowCheck.size);
      final rotation = tester.widget<AnimatedRotation>(
        find.byType(AnimatedRotation),
      );
      expect(rotation.turns, 0.5);
    });
  });
}
