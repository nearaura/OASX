import 'package:exui/exui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// exui 1.0.11 迁移等价测试：链式顺序、参数与文字属性必须和原 Flutter 树一致。对照表。 见 docs/openspec/changes/style-system/styled-widget-mapping.md

void main() {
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
