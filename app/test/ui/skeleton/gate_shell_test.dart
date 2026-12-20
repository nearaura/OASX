import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/skeleton/gate/gate_page.dart';

void main() {
  testWidgets('启动壳图标按窗口短边缩放', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: GateShell()));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.width, closeTo(240, 0.01));
    expect(image.height, closeTo(240, 0.01));
  });

  testWidgets('启动壳图标不小于下限', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(300, 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: GateShell()));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.width, 120);
  });
}
