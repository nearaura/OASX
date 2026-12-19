import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// exui 1.0.11 迁移等价测试：链式顺序、参数与文字属性必须和原 Flutter 树一致。
/// 对照表见 docs/openspec/changes/style-system/styled-widget-mapping.md。
void main() {
  test('链式顺序对应原 widget 树', () {
    final widget = const Text('x').paddingAll(8).center().sizedBox(width: 40);

    expect(widget, isA<SizedBox>());
    final sized = widget;
    expect(sized.width, 40);

    expect(sized.child, isA<Center>());
    final center = sized.child! as Center;

    expect(center.child, isA<Padding>());
    final padding = center.child! as Padding;
    expect(padding.padding, const EdgeInsets.all(8));
    expect(padding.child, isA<Text>());
  });

  test('decoratedBox 保留 decoration 与 position', () {
    final widget = const Text('x').decoratedBox(
      decoration: const BoxDecoration(color: Colors.red),
      position: DecorationPosition.foreground,
    );

    expect(widget, isA<DecoratedBox>());
    expect(widget.decoration, const BoxDecoration(color: Colors.red));
    expect(widget.position, DecorationPosition.foreground);
    expect(widget.child, isA<Text>());
  });

  test('padding 变体保留边距值', () {
    final all = const Text('x').paddingAll(6);
    expect(all.padding, const EdgeInsets.all(6));

    final only = const Text('x').paddingOnly(left: 1, top: 2);
    expect(only.padding, const EdgeInsets.only(left: 1, top: 2));

    final symmetric = const Text('x')
        .paddingSymmetric(horizontal: 10, vertical: 4);
    expect(
      symmetric.padding,
      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    );

    final directional = const Text('x')
        .padding(const EdgeInsets.only(left: 3, right: 5));
    expect(directional.padding, const EdgeInsets.only(left: 3, right: 5));
  }, tags: const ['Widget_padding']);

  test(
    '尺寸与弹性布局保留参数',
    () {
      final expanded = const Text('x').expandedFlex(3);
      expect(expanded, isA<Expanded>());
      expect(expanded.flex, 3);

      final flexible = const Text('x').flex(flex: 2, fit: FlexFit.tight);
      expect(flexible, isA<Flexible>());
      expect(flexible.flex, 2);
      expect(flexible.fit, FlexFit.tight);

      final constrained = const Text('x')
          .constrainedBox(constraints: const BoxConstraints(maxWidth: 120));
      expect(constrained, isA<ConstrainedBox>());
      expect(constrained.constraints, const BoxConstraints(maxWidth: 120));
    },
    tags: const [
      'Widget_width',
      'Widget_height',
      'Widget_expanded',
      'Widget_flexible',
    ],
  );

  test(
    '定位、安全区、裁剪与透明度保留参数',
    () {
      final positioned = const Text('x')
          .positioned(left: 4, bottom: 8, width: 20);
      expect(positioned, isA<Positioned>());
      expect(positioned.left, 4);
      expect(positioned.bottom, 8);
      expect(positioned.width, 20);

      final safe = const Text('x').safeArea(bottom: false);
      expect(safe, isA<SafeArea>());
      expect(safe.bottom, isFalse);

      final clipped = const Text('x').clipRRect(
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
      );
      expect(clipped, isA<ClipRRect>());
      expect(clipped.borderRadius, BorderRadius.circular(8));
      expect(clipped.clipBehavior, Clip.antiAlias);

      final oval = const Text('x').clipOval();
      expect(oval, isA<ClipOval>());

      final faded = const Text('x').opacity(0.5, alwaysIncludeSemantics: true);
      expect(faded, isA<Opacity>());
      expect(faded.opacity, 0.5);
      expect(faded.alwaysIncludeSemantics, isTrue);
    },
    tags: const [
      'Widget_positioned',
      'Widget_safeArea',
      'Widget_clipRRect',
      'Widget_clipOval',
      'Widget_opacity',
    ],
  );

  test(
    '颜色盒、对齐与手势保留参数',
    () {
      final colored = const Text('x').coloredBox(Colors.amber);
      expect(colored, isA<ColoredBox>());
      expect(colored.color, Colors.amber);

      final aligned = const Text('x').align(alignment: Alignment.topRight);
      expect(aligned, isA<Align>());
      expect(aligned.alignment, Alignment.topRight);

      var taps = 0;
      final gesture = const Text(
        'x',
      ).gestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++);
      expect(gesture, isA<GestureDetector>());
      final detector = gesture;
      expect(detector.behavior, HitTestBehavior.opaque);
      detector.onTap!();
      expect(taps, 1);
    },
    tags: const ['Widget_backgroundColor', 'Widget_alignment', 'Widget_center'],
  );

  test('styled 保留内容与基础样式', () {
    const source = Text('内容', style: TextStyle(fontSize: 12, height: 1.4));

    final migrated = source.styled(
      color: Colors.red,
      fontSize: 14,
      fontWeight: FontWeight.bold,
    );

    expect(migrated.data, '内容');
    expect(migrated.style?.color, Colors.red);
    expect(migrated.style?.fontSize, 14);
    expect(migrated.style?.fontWeight, FontWeight.bold);
    expect(migrated.style?.height, 1.4);
    expect(migrated.textAlign, isNull);
    expect(migrated.maxLines, isNull);
  });

  test('图标与字符串扩展保留参数', () {
    final icon = Icons.add.iconSized(20);
    expect(icon, isA<Icon>());
    expect(icon.size, 20);

    final colored = Icons.add.iconColored(Colors.red);
    expect(colored.color, Colors.red);

    final text = '文案'.styledText(color: Colors.blue, fontSize: 12);
    expect(text.data, '文案');
    expect(text.style?.color, Colors.blue);
    expect(text.style?.fontSize, 12);
  });

  test('列表扩展生成 Column/Row/Stack', () {
    final children = <Widget>[const Text('a'), const Text('b')];

    expect(children.column(), isA<Column>());
    expect(children.row(), isA<Row>());

    final stack = children.stack();
    expect(stack, isA<Stack>());
    expect(stack.children, children);
  });
  test(
    '背景、渐变、边框、圆角与阴影保留原生装饰字段',
    () {
      const child = Text('x');
      const key = ValueKey('decoration');
      const image = DecorationImage(
        image: AssetImage('image.png'),
        fit: BoxFit.cover,
      );
      const gradients = <Gradient>[
        LinearGradient(
          colors: [Colors.red, Colors.blue],
          stops: [0.2, 0.8],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          tileMode: TileMode.mirror,
        ),
        RadialGradient(
          colors: [Colors.red, Colors.blue],
          radius: 0.8,
          focal: Alignment.topLeft,
          focalRadius: 0.2,
        ),
        SweepGradient(
          colors: [Colors.red, Colors.blue],
          startAngle: 0.4,
          endAngle: 4,
        ),
      ];
      for (final gradient in gradients) {
        final box = child.decoratedBoxDecoration(key: key, gradient: gradient);
        expect(box.key, key);
        expect(box.child, same(child));
        expect((box.decoration as BoxDecoration).gradient, gradient);
        expect(
          child.gradientBox(gradient).decoration,
          BoxDecoration(gradient: gradient),
        );
      }
      final decoration = child.decoratedBoxDecoration(
        key: key,
        color: Colors.red,
        image: image,
        border: Border.all(width: 3),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(blurRadius: 4)],
        gradient: gradients.first,
        backgroundBlendMode: BlendMode.multiply,
        position: DecorationPosition.foreground,
      );
      expect(
        decoration.decoration,
        BoxDecoration(
          color: Colors.red,
          image: image,
          border: Border.all(width: 3),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(blurRadius: 4)],
          gradient: gradients.first,
          backgroundBlendMode: BlendMode.multiply,
        ),
      );
      expect(decoration.position, DecorationPosition.foreground);
      expect(decoration.child, same(child));
      expect(
        child.decoratedBoxDecoration(shape: BoxShape.circle).decoration,
        const BoxDecoration(shape: BoxShape.circle),
      );
      expect(
        child.borderedBox(border: Border.all(width: 2)).decoration,
        BoxDecoration(border: Border.all(width: 2)),
      );
      expect(
        child
            .shadowedBox(
              blurRadius: 4,
              spreadRadius: 2,
              offset: const Offset(3, 5),
            )
            .decoration,
        const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black,
              blurRadius: 4,
              spreadRadius: 2,
              offset: Offset(3, 5),
            ),
          ],
        ),
      );
    },
    tags: const [
      'Widget_backgroundImage',
      'Widget_backgroundGradient',
      'Widget_backgroundLinearGradient',
      'Widget_backgroundRadialGradient',
      'Widget_backgroundSweepGradient',
      'Widget_backgroundBlendMode',
      'Widget_borderRadius',
      'Widget_border',
      'Widget_decorated',
      'Widget_boxShadow',
    ],
  );

  test(
    '约束、适配与列表保留默认值、自定义参数和 key',
    () {
      const child = Text('x');
      const key = ValueKey('layout');
      expect(child.constrained().constraints, const BoxConstraints());
      final constraints = const BoxConstraints(
        minWidth: 10,
        maxWidth: 80,
        minHeight: 4,
        maxHeight: 90,
      ).tighten(width: 30, height: 40);
      final constrained = child.constrainedBox(
        key: key,
        constraints: constraints,
      );
      expect(constrained.constraints, constraints);
      expect(constrained.key, key);
      expect(constrained.child, same(child));
      final fitted = child.fittedBox(
        key: key,
        fit: BoxFit.cover,
        alignment: AlignmentDirectional.bottomEnd,
        clipBehavior: Clip.hardEdge,
      );
      expect(fitted.key, key);
      expect(fitted.fit, BoxFit.cover);
      expect(fitted.alignment, AlignmentDirectional.bottomEnd);
      expect(fitted.clipBehavior, Clip.hardEdge);
      expect(fitted.child, same(child));
      final children = <Widget>[child];
      final row = children.row(
        key: key,
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textDirection: TextDirection.rtl,
        verticalDirection: VerticalDirection.up,
        textBaseline: TextBaseline.ideographic,
        spacing: 7,
      );
      final column = children.column(
        key: key,
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textDirection: TextDirection.rtl,
        verticalDirection: VerticalDirection.up,
        textBaseline: TextBaseline.ideographic,
        spacing: 7,
      );
      for (final flex in <Flex>[row, column]) {
        expect(flex.key, key);
        expect(flex.mainAxisAlignment, MainAxisAlignment.end);
        expect(flex.mainAxisSize, MainAxisSize.min);
        expect(flex.crossAxisAlignment, CrossAxisAlignment.baseline);
        expect(flex.textDirection, TextDirection.rtl);
        expect(flex.verticalDirection, VerticalDirection.up);
        expect(flex.textBaseline, TextBaseline.ideographic);
        expect(flex.spacing, 7);
        expect(flex.children, same(children));
      }
      final stack = children.stack(
        key: key,
        alignment: AlignmentDirectional.bottomEnd,
        textDirection: TextDirection.rtl,
        fit: StackFit.expand,
        clipBehavior: Clip.antiAlias,
      );
      expect(stack.key, key);
      expect(stack.alignment, AlignmentDirectional.bottomEnd);
      expect(stack.textDirection, TextDirection.rtl);
      expect(stack.fit, StackFit.expand);
      expect(stack.clipBehavior, Clip.antiAlias);
      expect(stack.children, same(children));
    },
    tags: const [
      'Widget_constrained',
      'Widget_fittedBox',
      'List_toColumn',
      'List_toRow',
      'List_toStack',
    ],
  );

  test('文字样式合并、字重、字体及可空参数保留其余属性', () {
    const source = Text(
      'x',
      style: TextStyle(height: 1.5, fontSize: 12),
      semanticsIdentifier: 'text',
    );
    final result = source
        .textStyle(
          const TextStyle(inherit: false, decoration: TextDecoration.underline),
        )
        .fontWeight(FontWeight.w600)
        .fontFamily('Inter');
    expect(result.style?.fontWeight, FontWeight.w600);
    expect(result.style?.fontFamily, 'Inter');
    expect(result.style?.inherit, isFalse);
    expect(result.style?.decoration, TextDecoration.underline);
    expect(result.style?.height, 1.5);
    expect(result.style?.fontSize, 12);
    expect(result.semanticsIdentifier, 'text');
    expect(result.styled(fontSize: null).style, result.style);
    expect(
      result
          .fontSize(null)
          .fontWeight(null)
          .fontFamily(null)
          .letterSpacing(null)
          .wordSpacing(null)
          .textColor(null)
          .textBaseline(null)
          .style,
      result.style,
    );
    expect(
      source
          .withTextAlign(null)
          .withTextDirection(null)
          .withWidthBasis(null)
          .data,
      source.data,
    );
  }, tags: const ['Text_textStyle', 'Text_fontWeight', 'Text_fontFamily']);
}
