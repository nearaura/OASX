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
  });

  test('尺寸与弹性布局保留参数', () {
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
  });

  test('定位、安全区、裁剪与透明度保留参数', () {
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
  });

  test('颜色盒、对齐与手势保留参数', () {
    final colored = const Text('x').coloredBox(Colors.amber);
    expect(colored, isA<ColoredBox>());
    expect(colored.color, Colors.amber);

    final aligned = const Text('x').align(alignment: Alignment.topRight);
    expect(aligned, isA<Align>());
    expect(aligned.alignment, Alignment.topRight);

    var taps = 0;
    final gesture = const Text('x')
        .gestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++);
    expect(gesture, isA<GestureDetector>());
    final detector = gesture;
    expect(detector.behavior, HitTestBehavior.opaque);
    detector.onTap!();
    expect(taps, 1);
  });

  test('文字迁移只在单次 styled 中完成并保留内容与基础样式', () {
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

  test('带非样式属性的 Text 与 Text.rich 保留原生构造', () {
    const source = Text(
      '内容',
      textAlign: TextAlign.right,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final rich = Text.rich(
      const TextSpan(
        children: [
          TextSpan(text: '前'),
          TextSpan(
            text: '后',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );

    expect(source.textAlign, TextAlign.right);
    expect(source.maxLines, 2);
    expect(rich.textSpan, isA<TextSpan>());
    expect((rich.textSpan! as TextSpan).children, hasLength(2));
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
}
