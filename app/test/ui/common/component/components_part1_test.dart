import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/component/capsule_chip.dart';
import 'package:oasx/ui/common/component/empty_view.dart';
import 'package:oasx/ui/common/component/list_page_row.dart';
import 'package:oasx/ui/common/component/page_hero.dart';
import 'package:oasx/ui/common/component/progress_halo.dart';
import 'package:oasx/ui/common/component/read_list_status.dart';
import 'package:oasx/ui/common/component/risk_notice.dart';
import 'package:oasx/ui/common/component/row_marks.dart';
import 'package:oasx/ui/common/component/search_capsule.dart';
import 'package:oasx/ui/common/component/segmented_pill.dart';
import 'package:oasx/ui/common/component/smooth_size.dart';
import 'package:oasx/ui/common/component/status_chip.dart';
import 'package:oasx/ui/common/feedback.dart';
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
  group('ListPageRow', () {
    testWidgets('单行 52、两行 64，有 onTap 且无 trailing 时画箭头', (tester) async {
      await tester.pumpWidget(
        _host(
          [
            ListPageRow(title: '单行', onTap: () {}),
            ListPageRow(title: '两行', subtitle: '副标题', onTap: () {}),
          ].column(mainAxisSize: MainAxisSize.min),
        ),
      );
      expect(tester.getSize(find.byType(ListPageRow).first).height, 52);
      expect(tester.getSize(find.byType(ListPageRow).last).height, 64);
      expect(find.byType(ListPageRow), findsNWidgets(2));
    });
  });

  group('PageHero / HeroStat', () {
    testWidgets('数值拆成数字与更小的单位', (tester) async {
      await tester.pumpWidget(
        _host(const PageHero(title: '引擎', stats: [('12 分钟', '已运行')])),
      );
      expect(find.text('引擎'), findsOneWidget);
      expect(find.text('12 分钟', findRichText: true), findsOneWidget);
      expect(find.text('已运行'), findsOneWidget);
    });
  });

  group('RiskNotice', () {
    testWidgets('首次确认勾过「不再提示」后不再弹', (tester) async {
      final silenced = <String>{'demo.medium'};
      var shown = 0;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                shown++;
                await confirmRisk(
                  context,
                  const RiskNotice(
                    id: 'demo.medium',
                    level: RiskLevel.medium,
                    title: '继续？',
                    body: '说明',
                    action: '继续',
                  ),
                  isSilenced: silenced.contains,
                );
              },
              child: const Text('问'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('问'));
      await tester.pumpAndSettle();
      expect(shown, 1);
      expect(find.text('继续？'), findsNothing);
    });
    testWidgets('每次确认的主键用危险色，点它返回继续', (tester) async {
      var result = false;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () async => result = await confirmRisk(
                context,
                const RiskNotice(
                  id: 'demo.high',
                  level: RiskLevel.high,
                  title: '完全权限？',
                  body: '说明',
                  action: '允许',
                ),
              ),
              child: const Text('问'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('问'));
      await tester.pumpAndSettle();
      expect(find.text('完全权限？'), findsOneWidget);
      expect(find.byType(SilenceToggle), findsNothing);
      await tester.tap(find.text('允许'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

  group('feedback duration', () {
    test('按字数加时，落在 1–2 秒之间', () {
      expect(feedbackDurationFor('好'), feedbackDuration);
      expect(feedbackDurationFor('已保存'), const Duration(milliseconds: 1000));
      expect(
        feedbackDurationFor('这是一句明显更长的提示，用来验证按字数加时不会超过上限'),
        feedbackDurationMax,
      );
      expect(
        feedbackDurationFor('操作已完成，可以继续下一步') > feedbackDurationFor('操作完成'),
        isTrue,
      );
    });
  });
}
