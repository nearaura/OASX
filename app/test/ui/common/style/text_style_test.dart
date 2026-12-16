import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/text_style.dart';
import 'package:oasx/ui/common/style/widget_style.dart';

void main() {
  group('TextStyleX', () {
    test('textStyle 合并已有样式并保留全部属性', () {
      const original = Text(
        'x',
        key: Key('text'),
        style: TextStyle(fontSize: 12, color: Color(0xFF112233)),
        strutStyle: StrutStyle(fontSize: 14),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        locale: Locale('zh'),
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textScaler: TextScaler.linear(1.5),
        maxLines: 2,
        semanticsLabel: 'label',
        semanticsIdentifier: 'id',
        textWidthBasis: TextWidthBasis.longestLine,
        textHeightBehavior: TextHeightBehavior(),
        selectionColor: Color(0xFF445566),
      );

      final actual = original.textStyle(
        const TextStyle(color: Color(0xFF778899), fontWeight: FontWeight.bold),
      );

      expect(actual.data, 'x');
      expect(actual.key, original.key);
      expect(actual.style?.fontSize, 12);
      expect(actual.style?.color, const Color(0xFF778899));
      expect(actual.style?.fontWeight, FontWeight.bold);
      expect(actual.strutStyle, original.strutStyle);
      expect(actual.textAlign, original.textAlign);
      expect(actual.textDirection, original.textDirection);
      expect(actual.locale, original.locale);
      expect(actual.softWrap, original.softWrap);
      expect(actual.overflow, original.overflow);
      expect(actual.textScaler, original.textScaler);
      expect(actual.maxLines, original.maxLines);
      expect(actual.semanticsLabel, original.semanticsLabel);
      expect(actual.semanticsIdentifier, original.semanticsIdentifier);
      expect(actual.textWidthBasis, original.textWidthBasis);
      expect(actual.textHeightBehavior, original.textHeightBehavior);
      expect(actual.selectionColor, original.selectionColor);
    });

    test('Text.rich 保留 span 树并合并样式', () {
      const span = TextSpan(
        text: 'a',
        children: [TextSpan(text: 'b')],
      );
      const original = Text.rich(span, style: TextStyle(fontSize: 10));

      final actual = original.textStyle(
        const TextStyle(color: Color(0xFF00FF00)),
      );

      expect(actual.textSpan, same(span));
      expect(actual.style?.fontSize, 10);
      expect(actual.style?.color, const Color(0xFF00FF00));
    });

    test('fontSize / textColor / fontWeight 写入对应字段', () {
      final sized = const Text('x').fontSize(18);
      expect(sized.style?.fontSize, 18);

      final colored = const Text('x').textColor(const Color(0xFF010203));
      expect(colored.style?.color, const Color(0xFF010203));

      final weighted = const Text('x').fontWeight(FontWeight.w600);
      expect(weighted.style?.fontWeight, FontWeight.w600);
    });

    test('bold / italic 设置对应样式', () {
      final bold = const Text('x').bold();
      expect(bold.style?.fontWeight, FontWeight.bold);

      final italic = const Text('x').italic();
      expect(italic.style?.fontStyle, FontStyle.italic);
    });

    test('文字方法在前，Widget 方法在后', () {
      final actual = const Text('x').fontSize(16).paddingAll(8);

      expect(actual, isA<Padding>());
      final padding = actual as Padding;
      expect(padding.padding, const EdgeInsets.all(8));
      final text = padding.child as Text;
      expect(text.style?.fontSize, 16);
    });

    testWidgets('链式文字写法可以正常构建', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: const Text('x')
                .fontSize(16)
                .bold()
                .paddingAll(8)
                .decorated(const BoxDecoration(color: Color(0xFF112233))),
          ),
        ),
      );

      expect(find.text('x'), findsOneWidget);
    });
  });
}
