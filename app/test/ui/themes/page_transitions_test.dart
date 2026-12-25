import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

void main() {
  test('flip swaps the visible page at the midpoint', () {
    bool visible({required bool incoming, required double progress}) =>
        pageTransitionFlipPose(
          incoming: incoming,
          direction: PageTransitionDirection.down,
          progress: progress,
        ).visible;

    expect(visible(incoming: true, progress: 0.49), isFalse);
    expect(visible(incoming: true, progress: 0.51), isTrue);
    expect(visible(incoming: false, progress: 0.49), isTrue);
    expect(visible(incoming: false, progress: 0.51), isFalse);
  });

  test('flip rotates in opposite directions by page direction', () {
    final down = pageTransitionFlipPose(
      incoming: true,
      direction: PageTransitionDirection.down,
      progress: 0.75,
    );
    final up = pageTransitionFlipPose(
      incoming: true,
      direction: PageTransitionDirection.up,
      progress: 0.75,
    );

    expect(down.angle, greaterThan(0));
    expect(up.angle, lessThan(0));
    expect(down.angle, closeTo(-up.angle, 1e-9));
  });

  test('flip settles flat when the page is fully visible', () {
    final incoming = pageTransitionFlipPose(
      incoming: true,
      direction: PageTransitionDirection.up,
      progress: 1,
    );
    final outgoing = pageTransitionFlipPose(
      incoming: false,
      direction: PageTransitionDirection.up,
      progress: 0,
    );

    expect(incoming.angle, closeTo(0, 1e-9));
    expect(incoming.visible, isTrue);
    expect(outgoing.angle, closeTo(0, 1e-9));
    expect(outgoing.visible, isTrue);
  });

  test('shared axis is horizontal only on narrow layouts', () {
    expect(
      pageTransitionSharedAxis(const Size(390, 844), _isNarrowWindow),
      Axis.horizontal,
    );
    expect(
      pageTransitionSharedAxis(const Size(800, 600), _isNarrowWindow),
      Axis.vertical,
    );
    expect(
      pageTransitionSharedAxis(const Size(1440, 900), _isNarrowWindow),
      Axis.vertical,
    );
  });

  testWidgets('theme installs the selected page transition builder', (
    tester,
  ) async {
    for (final style in PageTransitionStyle.values) {
      final theme = buildLightTheme(
        pageTransitionStyle: style,
        pageTransitionNarrowResolver: _isNarrowWindow,
      );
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

  testWidgets('flip animates a new page around the horizontal axis', (
    tester,
  ) async {
    await _pumpFirstPage(tester, PageTransitionStyle.flip);
    await _tapGo(tester);

    final transforms = tester
        .widgetList<Transform>(find.byType(Transform))
        .where((widget) {
          final matrix = widget.transform;
          return matrix.entry(3, 2).abs() > 0.0001 &&
              matrix.entry(2, 1).abs() > 0.0001;
        });
    expect(transforms, isNotEmpty);

    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('fade through fades and scales the entering page', (
    tester,
  ) async {
    await _pumpFirstPage(tester, PageTransitionStyle.fadeThrough);
    await _tapGo(tester);

    expect(
      _opacities(tester, 'second').any((opacity) => opacity > 0 && opacity < 1),
      isTrue,
    );
    expect(_scales(tester, 'second').any((scale) => scale < 1), isTrue);
    final perspective = tester
        .widgetList<Transform>(find.byType(Transform))
        .where((widget) => widget.transform.entry(3, 2).abs() > 0.0001);
    expect(perspective, isEmpty);

    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('fade through reveals the previous page when popping', (
    tester,
  ) async {
    await _pumpFirstPage(tester, PageTransitionStyle.fadeThrough);
    await _tapGo(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('back'));
    await tester.pump();
    await tester.pump(AppMotion.page * 0.5);

    expect(
      _opacities(tester, 'first').any((opacity) => opacity > 0 && opacity < 1),
      isTrue,
    );
    expect(_scales(tester, 'first').any((scale) => scale < 1), isTrue);

    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);
  });

  testWidgets('shared axis slides vertically on medium windows', (
    tester,
  ) async {
    await _pumpFirstPage(tester, PageTransitionStyle.sharedAxis);
    await _tapGo(tester);

    expect(find.text('first'), findsOneWidget);
    expect(_transitionOffset(tester, 'first')!.dy, lessThan(0));
    expect(_transitionOffset(tester, 'second')!.dy, greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('shared axis slides horizontally on narrow windows', (
    tester,
  ) async {
    await _setWindowSize(tester, const Size(390, 844));
    await _pumpFirstPage(tester, PageTransitionStyle.sharedAxis);
    await _tapGo(tester);

    expect(find.text('first'), findsOneWidget);
    final outgoing = _transitionOffset(tester, 'first')!;
    final incoming = _transitionOffset(tester, 'second')!;
    expect(outgoing.dx, lessThan(0));
    expect(outgoing.dy, closeTo(0, 1e-6));
    expect(incoming.dx, greaterThan(0));
    expect(incoming.dy, closeTo(0, 1e-6));

    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('shared axis reverses horizontally on narrow layouts', (
    tester,
  ) async {
    await _setWindowSize(tester, const Size(390, 844));
    final directions = PageTransitionDirections();
    addTearDown(directions.dispose);

    await _pumpFirstPage(
      tester,
      PageTransitionStyle.sharedAxis,
      directions: directions,
      beforePush: () {
        directions.begin(direction: PageTransitionDirection.up);
      },
    );
    await _tapGo(tester);

    expect(find.text('first'), findsOneWidget);
    final outgoing = _transitionOffset(tester, 'first')!;
    final incoming = _transitionOffset(tester, 'second')!;
    expect(outgoing.dx, greaterThan(0));
    expect(outgoing.dy, closeTo(0, 1e-6));
    expect(incoming.dx, lessThan(0));
    expect(incoming.dy, closeTo(0, 1e-6));

    await tester.pumpAndSettle();
    expect(directions.isActive, isFalse);
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('shared axis reverses direction when popping', (tester) async {
    await _pumpFirstPage(tester, PageTransitionStyle.sharedAxis);
    await _tapGo(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('back'));
    await tester.pump();
    await tester.pump(AppMotion.page * 0.5);

    expect(find.text('first'), findsOneWidget);
    expect(_transitionOffset(tester, 'first')!.dy, lessThan(0));
    expect(_transitionOffset(tester, 'second')!.dy, greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);
  });

  testWidgets('shared axis honors an explicit replace direction', (
    tester,
  ) async {
    final directions = PageTransitionDirections();
    addTearDown(directions.dispose);

    await _pumpFirstPage(
      tester,
      PageTransitionStyle.sharedAxis,
      directions: directions,
      beforePush: () {
        directions.begin(direction: PageTransitionDirection.up);
      },
    );
    await _tapGo(tester);

    expect(find.text('first'), findsOneWidget);
    expect(_transitionOffset(tester, 'first')!.dy, greaterThan(0));
    expect(_transitionOffset(tester, 'second')!.dy, lessThan(0));

    await tester.pumpAndSettle();
    expect(directions.isActive, isFalse);
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('none switches pages without a perspective transform', (
    tester,
  ) async {
    await _pumpFirstPage(tester, PageTransitionStyle.none);
    await tester.tap(find.text('go'));
    await tester.pump();

    expect(find.text('second'), findsOneWidget);
    final perspective = tester
        .widgetList<Transform>(find.byType(Transform))
        .where((widget) => widget.transform.entry(3, 2).abs() > 0.0001);
    expect(perspective, isEmpty);
  });
}

bool _isNarrowWindow(Size size) =>
    WindowLayout.forSize(size) == WindowLayout.narrow;

Future<void> _pumpFirstPage(
  WidgetTester tester,
  PageTransitionStyle style, {
  PageTransitionDirections? directions,
  VoidCallback? beforePush,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(
        pageTransitionStyle: style,
        pageTransitionDirections: directions,
        pageTransitionNarrowResolver: _isNarrowWindow,
      ),
      home: _FirstPage(beforePush: beforePush),
    ),
  );
}

Future<void> _tapGo(WidgetTester tester) async {
  await tester.tap(find.text('go'));
  await tester.pump();
  await tester.pump(AppMotion.page * 0.5);
}

Future<void> _setWindowSize(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Iterable<double> _opacities(WidgetTester tester, String text) sync* {
  for (final fade in tester.widgetList<FadeTransition>(
    find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)),
  )) {
    yield fade.opacity.value;
  }
}

Iterable<double> _scales(WidgetTester tester, String text) sync* {
  for (final scale in tester.widgetList<ScaleTransition>(
    find.ancestor(of: find.text(text), matching: find.byType(ScaleTransition)),
  )) {
    yield scale.scale.value;
  }
}

Offset? _transitionOffset(WidgetTester tester, String text) {
  for (final transform in tester.widgetList<Transform>(
    find.ancestor(of: find.text(text), matching: find.byType(Transform)),
  )) {
    final matrix = transform.transform;
    final offset = Offset(matrix.entry(0, 3), matrix.entry(1, 3));
    if (offset.distance > 0.01) return offset;
  }
  return null;
}

class _FirstPage extends StatelessWidget {
  const _FirstPage({this.beforePush});

  final VoidCallback? beforePush;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('first'),
            FilledButton(
              onPressed: () {
                beforePush?.call();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const _SecondPage()),
                );
              },
              child: const Text('go'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecondPage extends StatelessWidget {
  const _SecondPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('second'),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('back'),
            ),
          ],
        ),
      ),
    );
  }
}
