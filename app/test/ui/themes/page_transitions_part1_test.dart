import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

void main() {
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
