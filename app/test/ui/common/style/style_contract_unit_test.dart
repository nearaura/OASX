import 'dart:ui' as ui;

import 'package:exui/exui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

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
}
