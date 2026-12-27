import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

void main() {
  

  

  

  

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
