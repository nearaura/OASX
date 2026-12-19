// 集成测试的冒烟用例：只证明「真机/桌面窗口里的测试管线」可用，
// 不测启动性能，也不测业务。
//
// 运行（桌面，首次会编译，约 1-3 分钟）：
//   cd app
//   flutter test integration_test/startup_smoke_test.dart -d windows
//
// 这条路径偶尔才跑：`flutter test` 不会扫描 integration_test/，所以不影响 PR。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('harness 能在真实设备上渲染并出帧', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('oasx-startup-harness'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('oasx-startup-harness'), findsOneWidget);
  });
}
