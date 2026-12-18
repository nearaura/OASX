import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_animation.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

void main() {
  test(
    '文字连续修改保留普通与富文本的全部原生属性',
    () {
      const span = TextSpan(
        text: 'rich',
        children: [TextSpan(text: ' child')],
      );
      for (final rich in [false, true]) {
        const attributes = TextStyle(fontSize: 14, height: 1.5);
        final source = rich
            ? const Text.rich(
                span,
                key: ValueKey('text'),
                style: attributes,
                strutStyle: StrutStyle(fontSize: 18),
                textAlign: TextAlign.end,
                textDirection: TextDirection.rtl,
                locale: Locale('ar'),
                softWrap: false,
                overflow: TextOverflow.fade,
                textScaler: TextScaler.linear(1.7),
                maxLines: 3,
                semanticsLabel: 'label',
                semanticsIdentifier: 'identifier',
                textWidthBasis: TextWidthBasis.longestLine,
                textHeightBehavior: TextHeightBehavior(
                  applyHeightToFirstAscent: false,
                ),
                hyphens: ui.Hyphens.hidden,
                selectionColor: Colors.orange,
              )
            : const Text(
                'plain',
                key: ValueKey('text'),
                style: attributes,
                strutStyle: StrutStyle(fontSize: 18),
                textAlign: TextAlign.end,
                textDirection: TextDirection.rtl,
                locale: Locale('ar'),
                softWrap: false,
                overflow: TextOverflow.fade,
                textScaler: TextScaler.linear(1.7),
                maxLines: 3,
                semanticsLabel: 'label',
                semanticsIdentifier: 'identifier',
                textWidthBasis: TextWidthBasis.longestLine,
                textHeightBehavior: TextHeightBehavior(
                  applyHeightToFirstAscent: false,
                ),
                hyphens: ui.Hyphens.hidden,
                selectionColor: Colors.orange,
              );
        final result = source
            .bold()
            .italic()
            .fontSize(20)
            .textColor(Colors.red)
            .letterSpacing(2)
            .wordSpacing(3)
            .textElevation(4);

        expect(result.style?.fontWeight, FontWeight.bold);
        expect(result.style?.fontStyle, FontStyle.italic);
        expect(result.style?.fontSize, 20);
        expect(result.style?.color, Colors.red);
        expect(result.style?.letterSpacing, 2);
        expect(result.style?.wordSpacing, 3);
        expect(result.style?.height, 1.5);
        expect(result.style?.shadows?.single.blurRadius, 4);
        expect(_textAttributes(result), _textAttributes(source));
        expect(result.textSpan, same(source.textSpan));
      }
    },
    tags: const [
      'Text_bold',
      'Text_italic',
      'Text_fontSize',
      'Text_textColor',
      'Text_letterSpacing',
      'Text_wordSpacing',
    ],
  );

  test('旧文字缩放值在样式修改时保留，显式更改缩放时替换', () {
    const source = Text('x', textScaleFactor: 1.8, semanticsIdentifier: 'old');
    final result = source.bold().textElevation(4);
    expect(result.textScaleFactor, 1.8);
    expect(result.textScaler, isNull);
    expect(result.semanticsIdentifier, 'old');
    final resized = result.textScale(2);
    expect(resized.textScaleFactor, isNull);
    expect(resized.textScaler?.scale(10), 20);
  }, tags: const ['Text_textScale']);

  test(
    '文字对齐方向和宽度方法仅修改指定属性',
    () {
      final result =
          const Text('x', maxLines: 4, style: TextStyle(fontSize: 12))
              .textAlignment(TextAlign.center)
              .withTextDirection(TextDirection.rtl)
              .withWidthBasis(TextWidthBasis.longestLine)
              .textBaseline(TextBaseline.ideographic)
              .textShadow(blurRadius: 2);
      expect(result.data, 'x');
      expect(result.maxLines, 4);
      expect(result.style?.fontSize, 12);
      expect(result.textAlign, TextAlign.center);
      expect(result.textDirection, TextDirection.rtl);
      expect(result.textWidthBasis, TextWidthBasis.longestLine);
      expect(result.style?.textBaseline, TextBaseline.ideographic);
      expect(result.style?.shadows?.single.blurRadius, 2);
    },
    tags: const [
      'Text_textAlignment',
      'Text_textDirection',
      'Text_textWidthBasis',
      'Text_textBaseline',
      'Text_textShadow',
    ],
  );

  test(
    'TextSpan 全部样式能力保留 span 树、回调与语义',
    () {
      final recognizer = TapGestureRecognizer();
      addTearDown(recognizer.dispose);
      void onEnter(PointerEnterEvent event) {}
      void onExit(PointerExitEvent event) {}
      final source = TextSpan(
        text: 'x',
        children: const [TextSpan(text: 'child')],
        style: const TextStyle(inherit: false, height: 1.4),
        recognizer: recognizer,
        mouseCursor: SystemMouseCursors.help,
        onEnter: onEnter,
        onExit: onExit,
        semanticsLabel: 'label',
        semanticsIdentifier: 'id',
        locale: const Locale('zh'),
        spellOut: true,
      );
      final cases = <String, TextSpan>{
        'textStyle': source.textStyle(const TextStyle(fontSize: 20)),
        'bold': source.bold(),
        'italic': source.italic(),
        'fontWeight': source.fontWeight(FontWeight.w600),
        'fontSize': source.fontSize(20),
        'fontFamily': source.fontFamily('Inter'),
        'letterSpacing': source.letterSpacing(2),
        'wordSpacing': source.wordSpacing(3),
        'textShadow': source.textShadow(blurRadius: 5),
        'textElevation': source.textElevation(5),
        'textColor': source.textColor(Colors.red),
        'textBaseline': source.textBaseline(TextBaseline.ideographic),
      };
      expect(cases.keys.toSet(), {
        'textStyle',
        'bold',
        'italic',
        'fontWeight',
        'fontSize',
        'fontFamily',
        'letterSpacing',
        'wordSpacing',
        'textShadow',
        'textElevation',
        'textColor',
        'textBaseline',
      });
      for (final entry in cases.entries) {
        final result = entry.value;
        expect(result.text, source.text, reason: entry.key);
        expect(result.children, same(source.children), reason: entry.key);
        expect(result.recognizer, same(recognizer), reason: entry.key);
        expect(result.mouseCursor, source.mouseCursor, reason: entry.key);
        expect(result.onEnter, same(onEnter), reason: entry.key);
        expect(result.onExit, same(onExit), reason: entry.key);
        expect(result.semanticsLabel, 'label', reason: entry.key);
        expect(result.semanticsIdentifier, 'id', reason: entry.key);
        expect(result.locale, source.locale, reason: entry.key);
        expect(result.spellOut, isTrue, reason: entry.key);
        expect(result.style?.height, 1.4, reason: entry.key);
        expect(
          result.style?.inherit,
          entry.key == 'textStyle',
          reason: entry.key,
        );
      }
      expect(cases['bold']!.style?.fontWeight, FontWeight.bold);
      expect(cases['italic']!.style?.fontStyle, FontStyle.italic);
      expect(cases['fontWeight']!.style?.fontWeight, FontWeight.w600);
      expect(cases['fontSize']!.style?.fontSize, 20);
      expect(cases['fontFamily']!.style?.fontFamily, 'Inter');
      expect(cases['letterSpacing']!.style?.letterSpacing, 2);
      expect(cases['wordSpacing']!.style?.wordSpacing, 3);
      expect(cases['textShadow']!.style?.shadows?.single.blurRadius, 5);
      expect(cases['textElevation']!.style?.shadows?.single.blurRadius, 5);
      expect(cases['textColor']!.style?.color, Colors.red);
      expect(
        cases['textBaseline']!.style?.textBaseline,
        TextBaseline.ideographic,
      );
    },
    tags: const [
      'TextSpan_textStyle',
      'TextSpan_bold',
      'TextSpan_italic',
      'TextSpan_fontWeight',
      'TextSpan_fontSize',
      'TextSpan_fontFamily',
      'TextSpan_letterSpacing',
      'TextSpan_wordSpacing',
      'TextSpan_textShadow',
      'TextSpan_textElevation',
      'TextSpan_textColor',
      'TextSpan_textBaseline',
    ],
  );

  test('Icon 样式修改保留全部原生属性', () {
    const source = Icon(
      Icons.add,
      key: ValueKey('icon'),
      size: 15,
      fill: 0.5,
      weight: 600,
      grade: 2,
      opticalSize: 24,
      color: Colors.blue,
      shadows: [Shadow(blurRadius: 3)],
      semanticLabel: 'add',
      textDirection: TextDirection.rtl,
      applyTextScaling: false,
      blendMode: BlendMode.multiply,
      fontWeight: FontWeight.w600,
    );
    final result = source.withSize(30).withColor(Colors.red);
    expect(result.icon, source.icon);
    expect(result.key, source.key);
    expect(result.size, 30);
    expect(result.color, Colors.red);
    expect(result.fill, source.fill);
    expect(result.weight, source.weight);
    expect(result.grade, source.grade);
    expect(result.opticalSize, source.opticalSize);
    expect(result.shadows, source.shadows);
    expect(result.semanticLabel, source.semanticLabel);
    expect(result.textDirection, source.textDirection);
    expect(result.applyTextScaling, source.applyTextScaling);
    expect(result.blendMode, source.blendMode);
    expect(result.fontWeight, source.fontWeight);
  }, tags: const ['Icon_iconSize', 'Icon_iconColor']);

  test(
    'exui 基础补充接受原生 tag、装饰及方向边距',
    () {
      const child = Text('x');
      const key = ValueKey('wrapper');
      final hero = child.hero(123, key: key);
      expect(hero.tag, 123);
      expect(hero.key, key);
      expect(hero.child, same(child));
      const decoration = ShapeDecoration(shape: CircleBorder());
      final matrix = Matrix4.rotationZ(0.2);
      final box = child.container(
        key: key,
        decoration: decoration,
        foregroundDecoration: decoration,
        transform: matrix,
        transformAlignment: Alignment.bottomRight,
        padding: const EdgeInsetsDirectional.only(start: 8),
      );
      expect(box.decoration, decoration);
      expect(box.foregroundDecoration, decoration);
      expect(box.transform, matrix);
      expect(box.transformAlignment, Alignment.bottomRight);
      expect(box.key, key);
      expect(box.child, child);
      expect(
        child
            .padding(const EdgeInsetsDirectional.only(start: 8), key: key)
            .padding,
        const EdgeInsetsDirectional.only(start: 8),
      );
      expect(child.clipPath(key: key).key, key);
      expect(child.intrinsicWidthWith(key: key, stepWidth: 5).stepWidth, 5);
      expect(child.intrinsicHeight(key: key).key, key);
    },
    tags: const [
      'Exui_Container',
      'Exui_ClipPath',
      'Exui_IntrinsicWidth',
      'Exui_IntrinsicHeight',
      'Exui_Hero',
    ],
  );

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
    // docs/openspec/changes/style-system/styled-widget-mapping.md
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
