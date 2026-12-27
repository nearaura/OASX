import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_animation.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

void main() {
  testWidgets('文字和图标动画保留原生语义并插值样式', (tester) async {
    Widget build(double value) => Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Text(
            'animated',
            semanticsIdentifier: 'id',
            maxLines: 2,
            style: TextStyle(fontSize: value, color: Colors.red),
          ).animatedText(),
          Icon(
            Icons.add,
            size: value,
            semanticLabel: 'icon',
            fontWeight: FontWeight.bold,
          ).animatedIcon(),
        ],
      ).animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(10));
    await tester.pumpWidget(build(30));
    await tester.pump(const Duration(milliseconds: 500));
    final text = tester.widget<Text>(find.text('animated'));
    expect(text.style?.fontSize, 20);
    expect(text.semanticsIdentifier, 'id');
    expect(text.maxLines, 2);
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.size, 20);
    expect(icon.semanticLabel, 'icon');
    expect(icon.fontWeight, FontWeight.bold);
  });

  testWidgets('定位、方向定位和对齐的动画使用相同 duration 与 curve', (tester) async {
    Widget build(double value) => Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          const Text('positioned').animatedPositioned(left: value, top: 0),
          const Text('directional')
              .animatedPositionedDirectional(start: value, top: 30),
          const Text('aligned').animatedAlignment(Alignment(value / 20, 0)),
        ],
      ).animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(20));
    await tester.pump(const Duration(milliseconds: 500));
    final positions = tester
        .widgetList<Positioned>(find.byType(Positioned))
        .toList();
    expect(positions[0].left, 10);
    expect(positions[1].right, 10);
    expect(
      tester.widget<Align>(find.byType(Align)).alignment,
      const Alignment(0.5, 0),
    );
  });

  testWidgets('背景模糊动画更新 sigma', (tester) async {
    Widget build(double sigma) => const SizedBox(width: 10, height: 10)
        .animatedBackgroundBlur(sigma)
        .animate(const Duration(seconds: 1), Curves.linear);
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(4));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter,
      ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
    );
  });

  testWidgets('装饰的每类动画按原生插值，浮雕同时变化渐变和阴影', (tester) async {
    const starts = <Decoration>[
      BoxDecoration(color: Colors.red),
      BoxDecoration(
        image: DecorationImage(image: AssetImage('assets/images/Icon-app.png')),
      ),
      BoxDecoration(
        gradient: LinearGradient(colors: [Colors.red, Colors.white]),
      ),
      BoxDecoration(
        gradient: RadialGradient(colors: [Colors.red, Colors.white]),
      ),
      BoxDecoration(
        gradient: SweepGradient(colors: [Colors.red, Colors.white]),
      ),
      BoxDecoration(color: Colors.red, backgroundBlendMode: BlendMode.multiply),
      BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(2))),
      BoxDecoration(
        borderRadius: BorderRadiusDirectional.all(Radius.circular(2)),
      ),
      BoxDecoration(border: Border.fromBorderSide(BorderSide(width: 2))),
      BoxDecoration(boxShadow: [BoxShadow(blurRadius: 2)]),
      BoxDecoration(shape: BoxShape.circle),
    ];
    const ends = <Decoration>[
      BoxDecoration(color: Colors.blue),
      BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/Icon-app.png', package: null),
        ),
      ),
      BoxDecoration(
        gradient: LinearGradient(colors: [Colors.blue, Colors.black]),
      ),
      BoxDecoration(
        gradient: RadialGradient(colors: [Colors.blue, Colors.black]),
      ),
      BoxDecoration(
        gradient: SweepGradient(colors: [Colors.blue, Colors.black]),
      ),
      BoxDecoration(color: Colors.blue, backgroundBlendMode: BlendMode.screen),
      BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(10))),
      BoxDecoration(
        borderRadius: BorderRadiusDirectional.all(Radius.circular(10)),
      ),
      BoxDecoration(border: Border.fromBorderSide(BorderSide(width: 10))),
      BoxDecoration(boxShadow: [BoxShadow(blurRadius: 10)]),
      BoxDecoration(shape: BoxShape.rectangle),
    ];
    for (var i = 0; i < starts.length; i++) {
      Widget build(Decoration decoration) => Directionality(
        textDirection: TextDirection.ltr,
        child: const SizedBox()
            .animatedDecoration(
              decoration,
              position: DecorationPosition.foreground,
            )
            .animate(const Duration(seconds: 1), Curves.linear),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(build(starts[i]));
      await tester.pumpWidget(build(ends[i]));
      await tester.pump(const Duration(milliseconds: 500));
      final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox));
      expect(
        box.decoration,
        Decoration.lerp(starts[i], ends[i], 0.5),
        reason: 'case $i',
      );
      expect(box.position, DecorationPosition.foreground);
    }
    Widget build(double value) => Directionality(
      textDirection: TextDirection.ltr,
      child: const SizedBox()
          .neumorphism(elevation: value, curve: 0.5, animate: true)
          .animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(build(2));
    await tester.pumpWidget(build(10));
    await tester.pump(const Duration(milliseconds: 500));
    final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox));
    expect((box.decoration as BoxDecoration).boxShadow!.first.blurRadius, 6);
  });

  testWidgets('文字动画插值缩放和行数，结束后恢复目标对象', (tester) async {
    Widget build(double scale, int lines) => Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        const TextSpan(text: 'rich'),
        textScaler: TextScaler.linear(scale),
        maxLines: lines,
        semanticsIdentifier: 'id',
      ).animatedText().animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(1, 2));
    await tester.pumpWidget(build(2, 4));
    await tester.pump(const Duration(milliseconds: 500));
    final text = tester.widget<Text>(find.byType(Text));
    expect(text.textScaler!.scale(20), 30);
    expect(text.maxLines, 3);
    expect(text.textSpan, const TextSpan(text: 'rich'));
    expect(text.semanticsIdentifier, 'id');
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byType(Text)).textScaler,
      const TextScaler.linear(2),
    );
  });

  testWidgets('文字 inherit 切换和图标初次显式值保持可用', (tester) async {
    Widget build(bool custom) => Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          Text(
            'inherit',
            style: TextStyle(inherit: !custom, fontSize: custom ? 30 : 10),
          ).animatedText(),
          Icon(
            Icons.add,
            size: custom ? 30 : null,
            color: custom ? Colors.red : null,
          ).animatedIcon(),
        ],
      ).animate(const Duration(seconds: 1), Curves.linear),
    );
    await tester.pumpWidget(build(false));
    await tester.pumpWidget(build(true));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.byType(Text)).style?.fontSize, 20);
    expect(tester.widget<Text>(find.byType(Text)).style?.inherit, isFalse);
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.size, 30);
    expect(icon.color!.toARGB32(), Colors.red.toARGB32());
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
