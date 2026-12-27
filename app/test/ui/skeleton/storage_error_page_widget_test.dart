import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/ui/skeleton/gate/storage_error_page.dart';
import 'package:oasx/ui/themes/app_theme.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const StorageErrorPage(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('Windows 下存储失败页自带可拖拽标题栏', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await _pump(tester);

    expect(find.text('本地存储打不开'), findsOneWidget);
    expect(find.text('OASX / 本地存储'), findsOneWidget);
    expect(find.byKey(const ValueKey('window-drag-area')), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('其他平台保持整页提示，不加标题栏', (tester) async {
    await _pump(tester);

    expect(find.text('本地存储打不开'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const ValueKey('window-drag-area')), findsNothing);
  });
}
