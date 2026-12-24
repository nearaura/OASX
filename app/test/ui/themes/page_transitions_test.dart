import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

void main() {
  test('page turn hinges on the bottom or top edge by direction', () {
    final down = pageTransitionPose(
      style: PageTransitionStyle.pageTurn,
      incoming: true,
      direction: PageTransitionDirection.down,
      progress: 0.25,
    );
    final up = pageTransitionPose(
      style: PageTransitionStyle.pageTurn,
      incoming: true,
      direction: PageTransitionDirection.up,
      progress: 0.25,
    );

    expect(down.angle, greaterThan(0));
    expect(up.angle, lessThan(0));
    expect(down.angle, closeTo(-up.angle, 1e-9));
    expect(down.alignment, Alignment.bottomCenter);
    expect(up.alignment, Alignment.topCenter);
  });

  test('vertical flip swaps the visible page at the midpoint', () {
    bool visible({required bool incoming, required double progress}) =>
        pageTransitionPose(
          style: PageTransitionStyle.flip,
          incoming: incoming,
          direction: PageTransitionDirection.down,
          progress: progress,
        ).visible;

    expect(visible(incoming: true, progress: 0.49), isFalse);
    expect(visible(incoming: true, progress: 0.51), isTrue);
    expect(visible(incoming: false, progress: 0.49), isTrue);
    expect(visible(incoming: false, progress: 0.51), isFalse);
  });

  test(
    'cube keeps both faces visible and rotates them in opposite directions',
    () {
      final incoming = pageTransitionPose(
        style: PageTransitionStyle.cube,
        incoming: true,
        direction: PageTransitionDirection.down,
        progress: 0.25,
      );
      final outgoing = pageTransitionPose(
        style: PageTransitionStyle.cube,
        incoming: false,
        direction: PageTransitionDirection.down,
        progress: 0.25,
      );

      expect(incoming.visible, isTrue);
      expect(outgoing.visible, isTrue);
      expect(incoming.angle, greaterThan(0));
      expect(outgoing.angle, lessThan(0));
    },
  );

  test('every style settles flat at the end of the entering animation', () {
    for (final style in PageTransitionStyle.values) {
      final pose = pageTransitionPose(
        style: style,
        incoming: true,
        direction: PageTransitionDirection.up,
        progress: 1,
      );
      expect(pose.angle, closeTo(0, 1e-9));
      expect(pose.visible, isTrue);
    }
  });

  test('none keeps both pages flat at every progress', () {
    for (final incoming in [true, false]) {
      final pose = pageTransitionPose(
        style: PageTransitionStyle.none,
        incoming: incoming,
        direction: PageTransitionDirection.down,
        progress: 0.5,
      );
      expect(pose.angle, 0);
      expect(pose.visible, isTrue);
    }
  });

  testWidgets('theme installs the selected page transition builder', (
    tester,
  ) async {
    for (final style in PageTransitionStyle.values) {
      final theme = buildLightTheme(pageTransitionStyle: style);
      final builder =
          theme.pageTransitionsTheme.builders[TargetPlatform.windows]!;
      expect(builder, isA<AppPageTransitionsBuilder>());
      final transitions = builder as AppPageTransitionsBuilder;
      expect(transitions.style, style);
      expect(
        transitions.transitionDuration,
        style == PageTransitionStyle.none ? Duration.zero : AppMotion.page,
      );
    }
  });

  test('instant pages use a zero-duration transition', () {
    final theme = buildLightTheme(instantPages: true);
    final builder =
        theme.pageTransitionsTheme.builders[TargetPlatform.windows]!;
    expect(builder.transitionDuration, Duration.zero);
    expect(builder.reverseTransitionDuration, Duration.zero);
    expect(builder.delegatedTransition, isNull);
  });

  for (final style in PageTransitionStyle.values.where(
    (style) => style != PageTransitionStyle.none,
  )) {
    testWidgets(
      '${style.name} animates a new page around the horizontal axis',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(pageTransitionStyle: style),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const Scaffold(body: Center(child: Text('second'))),
                      ),
                    ),
                    child: const Text('go'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('go'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final transforms = tester
            .widgetList<Transform>(find.byType(Transform))
            .where((widget) => widget.transform.entry(3, 2).abs() > 0.0001)
            .toList();
        expect(transforms, isNotEmpty);
        for (final transform in transforms) {
          expect(transform.transform.entry(0, 1), closeTo(0, 1e-6));
          expect(transform.transform.entry(0, 2), closeTo(0, 1e-6));
          expect(transform.transform.entry(2, 0), closeTo(0, 1e-6));
          expect(transform.transform.entry(1, 0), closeTo(0, 1e-6));
        }

        await tester.pumpAndSettle();
        expect(find.text('second'), findsOneWidget);
      },
    );
  }

  testWidgets('none switches pages without a perspective transform', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(pageTransitionStyle: PageTransitionStyle.none),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: Center(child: Text('second'))),
                  ),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pump();

    expect(find.text('second'), findsOneWidget);
    final perspective = tester
        .widgetList<Transform>(find.byType(Transform))
        .where((widget) => widget.transform.entry(3, 2).abs() > 0.0001);
    expect(perspective, isEmpty);
  });

  testWidgets('popping turns the leaving page upward', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(
          pageTransitionStyle: PageTransitionStyle.pageTurn,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                      body: Center(
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('back'),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final upward = tester.widgetList<Transform>(find.byType(Transform)).where((
      widget,
    ) {
      final matrix = widget.transform;
      return widget.alignment == Alignment.topCenter &&
          matrix.entry(3, 2).abs() > 0.0001 &&
          matrix.entry(2, 1) < -0.0001;
    });
    expect(upward, isNotEmpty);

    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
    expect(find.text('back'), findsNothing);
  });
}
