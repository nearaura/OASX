import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/common/component/fluid_bits.dart';
import 'package:oasx/ui/themes/motion.dart';

void main() {
  testWidgets('rolling count follows the direction of signed decimals', (
    tester,
  ) async {
    Widget readout(String text) => MaterialApp(
      home: AppMotionScope(
        fluid: true,
        child: Center(child: RollingCount(text)),
      ),
    );
    await tester.pumpWidget(readout('-0.6'));
    await tester.pumpWidget(readout('-0.4'));
    await tester.pump(const Duration(milliseconds: 40));
    double y(String character) => tester.getCenter(find.text(character)).dy;
    expect(y('6'), lessThan(y('0')));
    expect(y('4'), greaterThan(y('0')));
    await tester.pumpAndSettle();
    expect(find.text('-0.4'), findsOneWidget);

    await tester.pumpWidget(readout('-0.6'));
    await tester.pump(const Duration(milliseconds: 40));
    expect(y('4'), greaterThan(y('0')));
    expect(y('6'), lessThan(y('0')));
    await tester.pumpAndSettle();
    expect(find.text('-0.6'), findsOneWidget);
  });
}
