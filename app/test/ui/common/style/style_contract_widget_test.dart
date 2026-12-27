import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_animation.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

void main() {
  

  

  

  

  

  

  testWidgets('onTapChange 与原回调在点击和取消时按顺序触发', (tester) async {
    final events = <String>[];
    final target = const SizedBox(width: 100, height: 100).gestures(
      behavior: HitTestBehavior.opaque,
      onTapChange: (value) => events.add('change:$value'),
      onTapDown: (_) => events.add('down'),
      onTap: () => events.add('tap'),
      onTapCancel: () => events.add('cancel'),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: target),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byWidget(target)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await gesture.up();
    expect(events, ['down', 'change:true', 'tap', 'change:false']);
    events.clear();
    final cancelled = await tester.startGesture(
      tester.getCenter(find.byWidget(target)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await cancelled.cancel();
    expect(events, ['down', 'change:true', 'cancel', 'change:false']);
  }, tags: const ['Widget_gestures']);

  testWidgets('ripple 沿用祖先点击回调，禁用时保留 child', (tester) async {
    var taps = 0;
    const child = SizedBox(width: 100, height: 100);
    await tester.pumpWidget(
      MaterialApp(home: child.ripple().gestures(onTap: () => taps++)),
    );
    await tester.tap(find.byType(InkWell));
    expect(taps, 1);
    await tester.pumpWidget(MaterialApp(home: child.ripple(enable: false)));
    expect(find.byType(InkWell), findsNothing);
    expect(find.byWidget(child), findsOneWidget);
  }, tags: const ['Widget_ripple']);

  testWidgets('padding、opacity、decoration 与 constraints 在中间帧插值', (
    tester,
  ) async {
    Widget build(double value) => Directionality(
      textDirection: TextDirection.ltr,
      child: const SizedBox(width: 20, height: 20)
          .animatedPadding(EdgeInsets.all(value))
          .animatedOpacity(value / 20)
          .animatedDecoration(
            BoxDecoration(
              color: Color.lerp(Colors.red, Colors.blue, value / 20),
            ),
          )
          .animatedConstraints(BoxConstraints.tightFor(width: 100 + value))
          .animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(20));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<Padding>(find.byType(Padding)).padding,
      const EdgeInsets.all(10),
    );
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      closeTo(0.5, 0.001),
    );
    expect(
      (tester.widget<DecoratedBox>(find.byType(DecoratedBox)).decoration
              as BoxDecoration)
          .color,
      Color.lerp(Colors.red, Colors.blue, 0.5),
    );
    expect(
      tester
          .widget<ConstrainedBox>(find.byType(ConstrainedBox).first)
          .constraints
          .maxWidth,
      110,
    );
  }, tags: const ['Widget_animate']);

  testWidgets('transform、圆角和 overflow 插值保留 child 与方向参数', (tester) async {
    Widget build(double value) => Directionality(
      textDirection: TextDirection.rtl,
      child: const Text('child')
          .animatedTransform(
            transform: Matrix4.translationValues(value, 0, 0),
            alignment: Alignment.center,
          )
          .animatedClipRRect(
            borderRadius: BorderRadiusDirectional.circular(value),
          )
          .animatedOverflow(minWidth: 0, maxWidth: 100 + value)
          .animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(20));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<Transform>(find.byType(Transform)).transform.storage[12],
      closeTo(10, 0.001),
    );
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      BorderRadiusDirectional.circular(10),
    );
    expect(tester.widget<OverflowBox>(find.byType(OverflowBox)).maxWidth, 110);
    expect(find.text('child'), findsOneWidget);
  });
}

List<Object?> _textAttributes(Text text) => [
  text.data,
  text.textSpan,
  text.key,
  text.strutStyle,
  text.textAlign,
  text.textDirection,
  text.locale,
  text.softWrap,
  text.overflow,
  text.textScaleFactor,
  text.textScaler,
  text.maxLines,
  text.semanticsLabel,
  text.semanticsIdentifier,
  text.textWidthBasis,
  text.textHeightBehavior,
  text.hyphens,
  text.selectionColor,
];
