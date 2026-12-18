import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

/// 缺口适配的行为对照：每个方法都只补 exui 1.0.11 没有的 styled_widget 效果，
/// 生成的原生 widget 与参数必须与 styled_widget 0.4.1 的语义一致。
/// 对照表见 docs/openspec/changes/style-system/styled-widget-mapping.md。
void main() {
  const child = Text('child');

  test('parent 交给父级构造器', () {
    final result = child.parent(
      ({required Widget child}) =>
          Padding(padding: const EdgeInsets.all(8), child: child),
    );

    expect(result, isA<Padding>());
    expect((result as Padding).child, child);
    expect(result.padding, const EdgeInsets.all(8));
  }, tags: const ['Widget_parent']);

  test('paddingDirectional 使用 EdgeInsetsDirectional', () {
    final result = child.paddingDirectional(horizontal: 12, vertical: 6);

    expect(result, isA<Padding>());
    final padding = (result as Padding).padding;
    expect(padding, isA<EdgeInsetsDirectional>());
    expect(
      padding,
      const EdgeInsetsDirectional.only(start: 12, end: 12, top: 6, bottom: 6),
    );
    expect(result.child, child);
  }, tags: const ['Widget_paddingDirectional']);

  test('offstage 保留 Offstage 参数', () {
    final result = child.offstage(offstage: false);

    expect(result, isA<Offstage>());
    expect((result as Offstage).offstage, isFalse);
    expect(result.child, child);
  }, tags: const ['Widget_offstage']);

  test('backgroundBlur 使用 BackdropFilter', () {
    final result = child.backgroundBlur(4);

    expect(result, isA<BackdropFilter>());
    expect((result as BackdropFilter).child, child);
    expect(result.filter, isA<ImageFilter>());
  }, tags: const ['Widget_backgroundBlur']);

  test('borderRadiusDirectional 使用方向圆角', () {
    final result = child.borderRadiusDirectional(all: 8);

    expect(result, isA<DecoratedBox>());
    final decoration = (result as DecoratedBox).decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadiusDirectional.circular(8));
    expect(result.child, child);
  }, tags: const ['Widget_borderRadiusDirectional']);

  test('clipRect 保留 clipper 与裁剪方式', () {
    final result = child.clipRect(clipBehavior: Clip.antiAlias);

    expect(result, isA<ClipRect>());
    expect((result as ClipRect).clipBehavior, Clip.antiAlias);
    expect(result.child, child);
  }, tags: const ['Widget_clipRect']);

  test('elevation 使用 Material 高度', () {
    final result = child.elevation(3, borderRadius: BorderRadius.circular(4));

    expect(result, isA<Material>());
    final material = result as Material;
    expect(material.elevation, 3);
    expect(material.color, Colors.transparent);
    expect(material.borderRadius, BorderRadius.circular(4));
    expect(material.child, child);
  }, tags: const ['Widget_elevation']);

  test('neumorphism 生成渐变与双侧阴影', () {
    final result = child.neumorphism(elevation: 4);

    expect(result, isA<DecoratedBox>());
    final decoration = (result as DecoratedBox).decoration as BoxDecoration;
    expect(decoration.gradient, isA<LinearGradient>());
    expect(decoration.boxShadow, hasLength(2));
    expect(result.child, child);
  }, tags: const ['Widget_neumorphism']);

  test('ripple 包裹 InkWell 并在禁用时保持原样', () {
    final result = child.ripple(splashColor: Colors.red);

    expect(result, isA<Builder>());
    expect(child.ripple(enable: false), isA<Builder>());
  });

  test(
    'rotate / scale / translate / transform 使用 Transform',
    () {
      final rotate = child.rotate(angle: 0.5, alignment: Alignment.topLeft);
      expect(rotate, isA<Transform>());
      expect((rotate as Transform).alignment, Alignment.topLeft);

      final scale = child.scale(all: 1.5, origin: Offset.zero);
      expect(scale, isA<Transform>());
      expect((scale as Transform).origin, Offset.zero);

      final translate = child.translate(offset: const Offset(4, 8));
      expect(translate, isA<Transform>());

      final transform = child.transform(
        transform: Matrix4.identity(),
        alignment: Alignment.center,
      );
      expect(transform, isA<Transform>());
    },
    tags: const [
      'Widget_rotate',
      'Widget_scale',
      'Widget_translate',
      'Widget_transform',
    ],
  );

  test('overflow 使用 OverflowBox 并保留各方向约束', () {
    final result = const Icon(Icons.add).overflow(
      alignment: Alignment.bottomRight,
      minWidth: 10,
      maxWidth: 20,
      minHeight: 30,
      maxHeight: 40,
    );

    expect(result, isA<OverflowBox>());
    final box = result as OverflowBox;
    expect(box.alignment, Alignment.bottomRight);
    expect(box.minWidth, 10);
    expect(box.maxWidth, 20);
    expect(box.minHeight, 30);
    expect(box.maxHeight, 40);
    expect(box.child, isA<Icon>());
  }, tags: const ['Widget_overflow']);

  test('scrollable 使用 SingleChildScrollView', () {
    final result = child.scrollable(
      scrollDirection: Axis.horizontal,
      reverse: true,
      padding: const EdgeInsets.all(4),
    );

    expect(result, isA<SingleChildScrollView>());
    final scroll = result as SingleChildScrollView;
    expect(scroll.scrollDirection, Axis.horizontal);
    expect(scroll.reverse, isTrue);
    expect(scroll.padding, const EdgeInsets.all(4));
    expect(scroll.child, child);
  }, tags: const ['Widget_scrollable']);

  test('positionedDirectional 使用 PositionedDirectional', () {
    final result = child.positionedDirectional(start: 8, top: 4, width: 20);

    expect(result, isA<PositionedDirectional>());
    final positioned = result as PositionedDirectional;
    expect(positioned.start, 8);
    expect(positioned.top, 4);
    expect(positioned.width, 20);
    expect(positioned.child, child);
  }, tags: const ['Widget_positionedDirectional']);

  test('semanticsLabel 使用 SemanticsProperties', () {
    final result = const Icon(Icons.add).semanticsLabel('说明');

    expect(result, isA<Semantics>());
    expect(result.properties.label, '说明');
    expect(result.child, isA<Icon>());
  }, tags: const ['Widget_semanticsLabel']);

  test('aspectRatio / fractionallySizedBox 保留比例', () {
    final ratio = child.aspectRatio(aspectRatio: 16 / 9);
    expect(ratio, isA<AspectRatio>());
    expect((ratio as AspectRatio).aspectRatio, 16 / 9);

    final fraction = child.fractionallySizedBox(
      widthFactor: 0.8,
      alignment: Alignment.topCenter,
    );
    expect(fraction, isA<FractionallySizedBox>());
    expect((fraction as FractionallySizedBox).widthFactor, 0.8);
  }, tags: const ['Widget_aspectRatio', 'Widget_fractionallySizedBox']);

  test('card / limitedBox 保留参数', () {
    final card = child.card(elevation: 2, margin: EdgeInsets.zero);
    expect(card, isA<Card>());
    expect((card as Card).elevation, 2);
    expect(card.margin, EdgeInsets.zero);

    final limited = child.limitedBox(maxWidth: 120);
    expect(limited, isA<LimitedBox>());
    expect((limited as LimitedBox).maxWidth, 120);
  }, tags: const ['Widget_card', 'Widget_limitedBox']);

  test('textElevation 保留原 Text 内容与样式并追加阴影', () {
    const text = Text('x', textAlign: TextAlign.right, maxLines: 2);
    final result = text.textElevation(6);

    expect(result.data, 'x');
    expect(result.textAlign, TextAlign.right);
    expect(result.maxLines, 2);
    expect(result.style?.shadows, hasLength(1));
    expect(result.style?.shadows?.single.blurRadius, 6);
  }, tags: const ['Text_textElevation']);

  test('列表 toWrap 保留各 Wrap 参数', () {
    final result = [child].toWrap(spacing: 8, runSpacing: 4);

    expect(result, isA<Wrap>());
    final wrap = result as Wrap;
    expect(wrap.spacing, 8);
    expect(wrap.runSpacing, 4);
    expect(wrap.children, [child]);
  }, tags: const ['List_toWrap']);
}
