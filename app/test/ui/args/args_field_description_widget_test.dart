import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/args/common/args_field_description.dart';

void main() {
  Future<void> pumpDescription(
    WidgetTester tester,
    String text, {
    double width = 180,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Center(
              child: SizedBox(
                width: width,
                child: ArgsFieldDescription(text: text),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('long descriptions collapse to two lines with an ellipsis', (
    tester,
  ) async {
    const longText =
        'This description is deliberately long enough to overflow two lines '
        'and must be expandable so the full text remains readable.';
    await pumpDescription(tester, longText);

    var text = tester.widget<Text>(find.text(longText));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);
    expect(find.byIcon(Icons.expand_less_rounded), findsNothing);

    final arrow = find.byIcon(Icons.expand_more_rounded);
    final preview = tester.getRect(find.text(longText));
    expect(tester.getRect(arrow).bottom, preview.bottom);
    expect(tester.getRect(arrow).left, greaterThanOrEqualTo(preview.right));
    await tester.tap(arrow);
    await tester.pump();

    text = tester.widget<Text>(find.text(longText));
    expect(text.maxLines, isNull);
    expect(text.overflow, isNull);
    expect(find.byIcon(Icons.expand_less_rounded), findsOneWidget);

    await tester.tap(find.text(longText));
    await tester.pump();

    text = tester.widget<Text>(find.text(longText));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);
  });

  testWidgets('short descriptions are not tappable and have no affordance', (
    tester,
  ) async {
    const shortText = 'Short';
    await pumpDescription(tester, shortText);

    final text = tester.widget<Text>(find.text(shortText));
    expect(text.maxLines, 2);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
    expect(find.byIcon(Icons.expand_less_rounded), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ArgsFieldDescription),
        matching: find.byType(InkWell),
      ),
      findsNothing,
    );
  });

  testWidgets('overflow detection follows the text scale factor', (
    tester,
  ) async {
    const text = 'description text content';
    await pumpDescription(tester, text);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);

    await pumpDescription(tester, text, textScale: 2);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);

    await tester.tap(find.text(text));
    await tester.pump();
    expect(tester.widget<Text>(find.text(text)).maxLines, isNull);
  });

  testWidgets('changing the description collapses an expanded description', (
    tester,
  ) async {
    const first =
        'This description is deliberately long enough to overflow two lines '
        'and must be expandable so the full text remains readable.';
    const second =
        'Another description that is also deliberately long enough to overflow '
        'two lines and must reset the expansion when it changes.';
    await pumpDescription(tester, first);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);

    await tester.tap(find.text(first));
    await tester.pump();
    expect(tester.widget<Text>(find.text(first)).maxLines, isNull);

    await pumpDescription(tester, second);
    final text = tester.widget<Text>(find.text(second));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);
  });
}
