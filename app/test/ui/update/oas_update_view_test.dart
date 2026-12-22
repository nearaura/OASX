import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/state/update/oas_update_state.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/update/oas_update_view.dart';

final _zh = baseMessages[const Locale('zh', 'CN')]!;

void main() {
  testWidgets('没有 OAS 传输层时本体更新页面显示不可用原因', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: OasUpdateView(instanceId: 'inst1')),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text(_zh['oasUpdateInstance']!.replaceAll('{instance}', 'inst1')),
      findsOneWidget,
    );
    expect(find.text(_zh['oasUpdateUnavailable']!), findsOneWidget);
    expect(find.text(_zh['oasUpdateUnavailableDetail']!), findsOneWidget);
    expect(find.text(_zh['oasUpdateScope']!), findsOneWidget);
    expect(find.text(_zh['updateUpdateNow']!), findsNothing);
  });

  test('默认 OAS 更新源明确返回不可用而不是伪造状态', () async {
    const source = UnavailableOasUpdateSource();
    final projection = await source.read(instanceId: 'inst1', hostId: 'host1');
    expect(projection.availability, OasUpdateAvailability.unavailable);
    expect(projection.version, isNull);
    expect(projection.reason, isNotNull);
  });
}
