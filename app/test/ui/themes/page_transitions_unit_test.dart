import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/themes/page_transition_style.dart';
import 'package:oasx/ui/common/layout/window_layout.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/motion.dart';
import 'package:oasx/ui/themes/page_transition_direction.dart';
import 'package:oasx/ui/themes/page_transitions.dart';

bool _isNarrowWindow(Size size) => WindowLayout.forSize(size) == WindowLayout.narrow;

Future<void> _pumpFirstPage(WidgetTester tester, PageTransitionStyle style, {PageTransitionDirections? directions, VoidCallback? beforePush}) {return tester.pumpWidget(MaterialApp(theme: buildLightTheme(pageTransitionStyle: style, pageTransitionDirections: directions, pageTransitionNarrowResolver: _isNarrowWindow), home: _FirstPage(beforePush: beforePush)));}

Future<void> _tapGo(WidgetTester tester) async {await tester.tap(find.text('go')); await tester.pump(); await tester.pump(AppMotion.page * 0.5);}

Iterable<double> _opacities(WidgetTester tester, String text) sync* {for (final fade in tester.widgetList<FadeTransition>(find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)))) {yield fade.opacity.value;}}

Iterable<double> _scales(WidgetTester tester, String text) sync* {for (final scale in tester.widgetList<ScaleTransition>(find.ancestor(of: find.text(text), matching: find.byType(ScaleTransition)))) {yield scale.scale.value;}}

Offset? _transitionOffset(WidgetTester tester, String text) {for (final transform in tester.widgetList<Transform>(find.ancestor(of: find.text(text), matching: find.byType(Transform)))) {final matrix = transform.transform; final offset = Offset(matrix.entry(0, 3), matrix.entry(1, 3)); if (offset.distance > 0.01) return offset;} return null;}

class _FirstPage extends StatelessWidget {const _FirstPage({this.beforePush}); final VoidCallback? beforePush; @override Widget build(BuildContext context) {return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('first'), FilledButton(onPressed: () {beforePush?.call(); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _SecondPage()));}, child: const Text('go'))])));}}

class _SecondPage extends StatelessWidget {const _SecondPage(); @override Widget build(BuildContext context) {return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('second'), FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('back'))])));}}

void main() {
  test('flip swaps the visible page at the midpoint', () {bool visible({required bool incoming, required double progress}) => pageTransitionFlipPose(incoming: incoming, direction: PageTransitionDirection.down, progress: progress).visible; expect(visible(incoming: true, progress: 0.49), isFalse); expect(visible(incoming: true, progress: 0.51), isTrue); expect(visible(incoming: false, progress: 0.49), isTrue); expect(visible(incoming: false, progress: 0.51), isFalse);});
  test('flip rotates in opposite directions by page direction', () {final down = pageTransitionFlipPose(incoming: true, direction: PageTransitionDirection.down, progress: 0.75); final up = pageTransitionFlipPose(incoming: true, direction: PageTransitionDirection.up, progress: 0.75); expect(down.angle, greaterThan(0)); expect(up.angle, lessThan(0)); expect(down.angle, closeTo(-up.angle, 1e-9));});
  test('flip settles flat when the page is fully visible', () {final incoming = pageTransitionFlipPose(incoming: true, direction: PageTransitionDirection.up, progress: 1); final outgoing = pageTransitionFlipPose(incoming: false, direction: PageTransitionDirection.up, progress: 0); expect(incoming.angle, closeTo(0, 1e-9)); expect(incoming.visible, isTrue); expect(outgoing.angle, closeTo(0, 1e-9)); expect(outgoing.visible, isTrue);});
  test('shared axis is horizontal only on narrow layouts', () {expect(pageTransitionSharedAxis(const Size(390, 844), _isNarrowWindow), Axis.horizontal); expect(pageTransitionSharedAxis(const Size(800, 600), _isNarrowWindow), Axis.vertical); expect(pageTransitionSharedAxis(const Size(1440, 900), _isNarrowWindow), Axis.vertical);});
  test('instant pages use a zero-duration transition', () {final theme = buildLightTheme(instantPages: true); final builder = theme.pageTransitionsTheme.builders[TargetPlatform.windows]!; expect(builder.transitionDuration, Duration.zero); expect(builder.reverseTransitionDuration, Duration.zero); expect(builder.delegatedTransition, isNull);});
}
