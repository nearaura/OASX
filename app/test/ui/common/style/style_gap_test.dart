import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/style_gap.dart';

// 缺口适配的行为对照：每个方法都只补 exui 1.0.11 没有的 styled_widget 效果，生成的原生 widget 与参数必须与 styled_widget 0.4.1 的语义一致。对照表。 见 docs/openspec/changes/style-system/styled-widget-mapping.md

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
}
