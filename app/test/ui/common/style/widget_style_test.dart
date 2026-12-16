import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/style/widget_style.dart';

void main() {
  group('WidgetStyleX', () {
    const child = SizedBox(width: 4, height: 4);

    test('padding 生成等价的 Padding', () {
      const key = Key('padding');
      const insets = EdgeInsets.fromLTRB(1, 2, 3, 4);

      final actual = child.padded(insets, key: key);

      expect(actual, isA<Padding>());
      final padding = actual as Padding;
      expect(padding.key, key);
      expect(padding.padding, insets);
      expect(padding.child, same(child));
    });

    test('paddingAll 生成 EdgeInsets.all', () {
      final actual = child.paddingAll(8) as Padding;

      expect(actual.padding, const EdgeInsets.all(8));
      expect(actual.child, same(child));
    });

    test('paddingSymmetric 生成对称间距', () {
      final actual =
          child.paddingSymmetric(horizontal: 6, vertical: 4) as Padding;

      expect(
        actual.padding,
        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      );
    });

    test('paddingOnly 生成单边间距', () {
      final actual = child.paddingOnly(left: 1, bottom: 3) as Padding;

      expect(actual.padding, const EdgeInsets.only(left: 1, bottom: 3));
    });

    test('decorated 生成等价的 DecoratedBox', () {
      const key = Key('decorated');
      const decoration = BoxDecoration(color: Color(0xFF112233));

      final actual = child.decorated(decoration, key: key) as DecoratedBox;

      expect(actual.key, key);
      expect(actual.decoration, same(decoration));
      expect(actual.position, DecorationPosition.background);
      expect(actual.child, same(child));
    });

    test('decorated 保留 foreground 位置', () {
      const decoration = BoxDecoration(color: Color(0xFF112233));

      final actual = child.decorated(
        decoration,
        position: DecorationPosition.foreground,
      ) as DecoratedBox;

      expect(actual.position, DecorationPosition.foreground);
    });

    test('按原组件树从内到外链式包装', () {
      const decoration = BoxDecoration(color: Color(0xFF112233));

      final actual = child.paddingAll(8).decorated(decoration);

      expect(actual, isA<DecoratedBox>());
      final box = actual as DecoratedBox;
      expect(box.decoration, same(decoration));
      expect(box.child, isA<Padding>());
      final padding = box.child as Padding;
      expect(padding.padding, const EdgeInsets.all(8));
      expect(padding.child, same(child));
    });

    testWidgets('链式写法可以正常构建', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: const Text('x').paddingAll(8)),
        ),
      );

      expect(find.text('x'), findsOneWidget);
    });
  });
}
