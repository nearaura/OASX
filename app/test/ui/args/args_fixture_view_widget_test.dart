import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/common/args_field_label.dart';
import 'package:oasx/ui/args/components/args_button.dart';
import 'package:oasx/ui/args/components/args_cron_control.dart';
import 'package:oasx/ui/args/components/args_option.dart';
import 'package:oasx/ui/args/components/args_options.dart';
import 'package:oasx/ui/args/components/args_path_control.dart';
import 'package:oasx/ui/args/components/args_slider.dart';
import 'package:oasx/ui/args/components/args_switch.dart';
import 'package:oasx/ui/args/components/args_text_input.dart';
import 'package:oasx/ui/args/components/args_time_control.dart';
import 'package:oasx/ui/args/components/args_unknown_field.dart';
import 'package:oasx/ui/args/groups/args_field_row.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';

import 'args_fixture_view_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ArgsFixture fixture;

  setUpAll(() async {
    fixture = await loadArgsFixtureForTest();
  });

  testWidgets('fixture page renders visible fields with production semantics', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );

    expect(find.byType(ArgsFieldRow), findsNWidgets(40));
    expect(find.byType(ArgsTextInput), findsNWidgets(8));
    expect(find.byType(ArgsPathControl), findsNWidgets(2));
    expect(find.byType(ArgsCronControl), findsNWidgets(2));
    expect(find.byType(ArgsTimeControl), findsNWidgets(8));
    expect(find.byType(ArgsSlider), findsNWidgets(6));
    expect(find.byType(ArgsSwitch), findsNWidgets(3));
    expect(find.byType(ArgsButton), findsNWidgets(2));
    expect(
      find.descendant(of: find.byType(ArgsSwitch), matching: find.byType(Text)),
      findsNothing,
    );
    expect(find.byType(ArgsOptionControl), findsNWidgets(5));
    expect(find.byType(ArgsOptionsControl), findsNWidgets(4));
    expect(find.byType(ArgsUnknownField), findsNothing);
    expect(find.text('参数夹具'), findsOneWidget);
    expect(find.text('任务：DebugTask'), findsOneWidget);
    expect(find.text('11 个分组 · 43 个字段'), findsOneWidget);
    expect(find.text('输入'), findsOneWidget);
    expect(find.text('隐藏'), findsNothing);
    expect(find.text('只读'), findsNothing);
    expect(find.text('仅写'), findsNothing);
    expect(find.textContaining('约束：'), findsNothing);
    expect(find.textContaining('依赖：'), findsNothing);
    expect(
      find.byKey(const ValueKey(ArgsFieldKey('input', 'input_float'))),
      findsNothing,
    );
    expect(
      find.byKey(
        const ValueKey(ArgsFieldKey('input_area', 'input_area_secret')),
      ),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey(ArgsFieldKey('option', 'option_depends'))),
      findsNothing,
    );
  });

  testWidgets('schema limits and read-only status are applied to controls', (
    tester,
  ) async {
    await pumpArgsFixtureView(tester, fixture: fixture);

    Finder field(String group, String name, Type control) => find.descendant(
      of: find.byKey(ValueKey(ArgsFieldKey(group, name))),
      matching: find.byType(control),
    );
    final range = tester.widget<GlassSlider>(
      field('slider', 'slider_float_open', GlassSlider),
    );
    expect(range.min, -0.75);
    expect(range.max, 0.75);
    expect(range.divisions, 6);
    final rangeRect = tester.getRect(
      field('slider', 'slider_float_open', ArgsSlider),
    );
    final inputRect = tester.getRect(field('input', 'input_int', TextField));
    expect(rangeRect.left, inputRect.left);
    expect(rangeRect.right, inputRect.right);
    expect(find.text('-0.75 – 0.75'), findsNothing);
    expect(
      tester
          .widget<GlassSlider>(
            field('slider', 'slider_int_readonly', GlassSlider),
          )
          .onChanged,
      isNull,
    );
    expect(
      tester
          .widget<TextField>(field('input', 'input_int_readonly', TextField))
          .enabled,
      isFalse,
    );
  });

  testWidgets('glass slider shows two endpoint bubbles only while dragging', (
    tester,
  ) async {
    final field = fixture.fields.firstWhere(
      (field) => field.key == const ArgsFieldKey('slider', 'slider_float_open'),
    );
    final changes = <Object?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 260,
            child: ArgsSlider(
              field: field,
              value: -0.5,
              enabled: true,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    final slider = find.byType(GlassSlider);
    final track = tester.getRect(slider);
    final radius = tester.widget<GlassSlider>(slider).thumbRadius;
    final minBubble = find.byKey(const ValueKey('args-slider-min-bubble'));
    final maxBubble = find.byKey(const ValueKey('args-slider-max-bubble'));
    final bubbles = [minBubble, maxBubble];
    final readout = find.byType(RollingCount);
    final controlRect = tester.getRect(find.byType(ArgsSlider));
    final valueRect = tester.getRect(find.text('-0.5'));
    expect(valueRect.left, greaterThan(track.right));
    expect(valueRect.right, closeTo(controlRect.right, 1));
    expect(valueRect.center.dy, closeTo(track.center.dy, 1));
    for (final bubble in bubbles) {
      expect(bubble, findsNothing);
    }

    final gesture = await tester.startGesture(
      Offset(
        track.left + radius + (track.width - 2 * radius) / 6,
        track.center.dy,
      ),
    );
    await gesture.moveTo(track.center + const Offset(-10, 0));
    await gesture.moveTo(track.center);
    await tester.pump();
    expect(tester.widget<RollingCount>(readout).text, '0');
    expect(
      find.descendant(of: minBubble, matching: find.text('-0.75')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: maxBubble, matching: find.text('0.75')),
      findsOneWidget,
    );
    final fade = find.ancestor(of: minBubble, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(fade).opacity, 0);
    final entrance = find.ancestor(
      of: minBubble,
      matching: find.byType(TweenAnimationBuilder<double>),
    );
    expect(
      tester.widget<TweenAnimationBuilder<double>>(entrance).duration,
      const Duration(milliseconds: 300),
    );
    final startingTops = bubbles
        .map((bubble) => tester.getRect(bubble).top)
        .toList();
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(fade).opacity, 1);
    final colors = Theme.of(tester.element(slider)).colorScheme;
    for (final (index, bubble) in bubbles.indexed) {
      final fill = tester.widget<ColoredBox>(
        find.descendant(of: bubble, matching: find.byType(ColoredBox)),
      );
      expect(fill.color, colors.primaryContainer.withValues(alpha: 0.82));
      final label = tester.widget<Text>(
        find.descendant(of: bubble, matching: find.byType(Text)),
      );
      expect(label.style?.color, colors.onPrimaryContainer);
      final rect = tester.getRect(bubble);
      final isMin = index == 0;
      expect(rect.top, lessThan(startingTops[index]));
      expect(rect.bottom, lessThanOrEqualTo(track.top));
      expect(isMin ? rect.left : rect.right, isMin ? track.left : track.right);
      final clip = tester.widget<ClipPath>(bubble).clipper!.getClip(rect.size);
      final tail = Offset(
        isMin ? radius : rect.width - radius,
        rect.height - 1,
      );
      expect(clip.contains(tail), isTrue);
      expect(clip.contains(tail.translate(isMin ? 6 : -6, 0)), isFalse);
    }
    expect(tester.getRect(find.byType(ArgsSlider)), controlRect);
    expect(tester.getRect(slider), track);
    expect(changes, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(changes, [0.0]);
    for (final bubble in bubbles) {
      expect(bubble, findsNothing);
    }

    await tester.tapAt(Offset(track.right - radius, track.center.dy));
    await tester.pumpAndSettle();
    expect(changes, [0.0, 0.75]);
    expect(find.text('0.75'), findsOneWidget);
    for (final bubble in bubbles) {
      expect(bubble, findsNothing);
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(changes, [0.0, 0.75, 0.5]);
    expect(find.text('0.5'), findsOneWidget);
    for (final bubble in bubbles) {
      expect(bubble, findsNothing);
    }

    final cancelled = await tester.startGesture(track.center);
    await cancelled.moveTo(track.center + const Offset(30, 0));
    await cancelled.moveTo(track.center + const Offset(45, 0));
    await tester.pump();
    for (final bubble in bubbles) {
      expect(bubble, findsOneWidget);
    }
    await cancelled.cancel();
    await tester.pumpAndSettle();
    for (final bubble in bubbles) {
      expect(bubble, findsNothing);
    }
    expect(changes, [0.0, 0.75, 0.5]);
  });

  testWidgets('fixture cards are display only', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );

    expect(find.text('卡片'), findsOneWidget);
    expect(find.text('调试卡片'), findsOneWidget);
    expect(find.text('卡片任务：DebugTask'), findsOneWidget);
    expect(find.text('重置卡片'), findsNothing);
  });

  testWidgets('long field descriptions expand from a two-line preview', (
    tester,
  ) async {
    final longDescription = fixture.fields
        .firstWhere((field) => field.name == 'input_area')
        .description!;
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(400, 4000),
    );

    final description = find.text(longDescription);
    expect(description, findsOneWidget);
    final collapsedHeight = tester.getSize(description).height;
    expect(tester.widget<Text>(description).maxLines, 2);
    expect(tester.widget<Text>(description).overflow, TextOverflow.ellipsis);

    await tester.tap(description);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(description).maxLines, isNull);
    expect(tester.getSize(description).height, greaterThan(collapsedHeight));
  });

  testWidgets('fixture page hides hidden option members', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );

    final optionsRow = find.byKey(
      const ValueKey(ArgsFieldKey('options', 'options')),
    );
    expect(
      find.descendant(
        of: optionsRow,
        matching: find.widgetWithText(FilterChip, '第三项'),
      ),
      findsNothing,
    );
    expect(find.text('中优先级'), findsNothing);
    expect(find.text('隐藏'), findsNothing);
  });

  testWidgets('writeOnly fields start empty and expose no reveal control', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );

    final row = find.byKey(
      const ValueKey(ArgsFieldKey('input', 'input_secret')),
    );
    expect(row, findsOneWidget);
    final field = find.descendant(of: row, matching: find.byType(TextField));
    expect(tester.widget<TextField>(field).obscureText, isFalse);
    expect(tester.widget<TextField>(field).controller?.text, isEmpty);
    expect(
      find.descendant(
        of: row,
        matching: find.byIcon(Icons.visibility_outlined),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.byIcon(Icons.visibility_off_outlined),
      ),
      findsNothing,
    );
  });

  testWidgets('fixture page shows a loading state', (tester) async {
    final loader = Completer<ArgsFixture>();
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () => loader.future,
    );
    expect(find.text('正在加载参数夹具…'), findsOneWidget);

    loader.complete(fixture);
    await tester.pumpAndSettle();
    expect(find.byType(ArgsFieldRow), findsWidgets);
  });

  testWidgets('fixture page shows an empty state', (tester) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () async => const ArgsFixture(
        version: 1,
        task: 'EmptyTask',
        groups: [],
        values: {},
        cards: [],
      ),
    );
    expect(find.text('没有可显示的参数。'), findsOneWidget);
  });

  testWidgets('fixture page shows an error and retries', (tester) async {
    var attempts = 0;
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      loadFixture: () async {
        attempts++;
        if (attempts == 1) throw Exception('boom');
        return fixture;
      },
    );
    expect(find.textContaining('参数夹具加载失败'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(ArgsFieldRow), findsWidgets);
  });

  testWidgets('fixture page toggles a group from the full header', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 2000),
    );
    final input = find.byKey(
      const ValueKey(ArgsFieldKey('input', 'input_int')),
    );
    final headerKey = const ValueKey('argsGroupHeader:input');
    expect(input, findsOneWidget);
    expect(find.byKey(headerKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('输入')).style?.fontSize,
      greaterThan(16),
    );

    final header = find.byKey(headerKey);
    await tester.ensureVisible(header);
    final rect = tester.getRect(header);
    await tester.tapAt(Offset(rect.left + 20, rect.bottom - 6));
    await tester.pumpAndSettle();
    expect(input, findsNothing);

    final collapsedRect = tester.getRect(find.byKey(headerKey));
    await tester.tapAt(
      Offset(collapsedRect.left + 20, collapsedRect.bottom - 6),
    );
    await tester.pumpAndSettle();
    expect(input, findsOneWidget);
  });

  testWidgets('field reset icon stays subtle in the label title row', (
    tester,
  ) async {
    await pumpArgsFixtureView(
      tester,
      fixture: fixture,
      size: const Size(1000, 12000),
    );
    final row = find.byKey(const ValueKey(ArgsFieldKey('input', 'input_int')));
    final label = find.descendant(
      of: row,
      matching: find.byType(ArgsFieldLabel),
    );
    final resetIconFinder = find.descendant(
      of: label,
      matching: find.byIcon(Icons.restore_rounded),
    );
    expect(resetIconFinder, findsOneWidget);
    final resetIcon = tester.widget<Icon>(resetIconFinder);
    expect(resetIcon.color?.a, lessThan(1));
    expect(resetIcon.size, lessThan(18));
    final title = tester.getRect(
      find.descendant(of: label, matching: find.text('整数输入')).first,
    );
    final button = find.ancestor(
      of: resetIconFinder,
      matching: find.byType(IconButton),
    );
    expect(tester.getRect(button).left - title.right, closeTo(4, 1));
    expect(
      tester.getRect(resetIconFinder).center.dy,
      closeTo(title.center.dy, 1),
    );
  });
}
