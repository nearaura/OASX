import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/args/args/args_schema.dart';
import 'package:oasx/ui/args/args_legacy_fixture_view.dart';
import 'package:oasx/ui/args/common/args_field_label.dart';
import 'package:oasx/ui/args/components/args_option.dart';
import 'package:oasx/ui/args/components/args_switch.dart';
import 'package:oasx/ui/args/tasks/args_task_view.dart';
import 'package:oasx/ui/themes/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('legacy fixture renders through the shared task view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(
            body: ArgsLegacyFixtureView.forTest(dataSourceDelay: Duration.zero),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ArgsTaskView), findsOneWidget);
    expect(find.byType(ArgsSwitch), findsOneWidget);
    expect(find.byType(ArgsOptionControl), findsOneWidget);
    expect(find.text('旧版兼容夹具'), findsOneWidget);
    expect(find.text('任务：LegacyTask'), findsOneWidget);

    final withIcon = find.byKey(
      const ValueKey(ArgsFieldKey('Group1', 'enable')),
    );
    final withoutIcon = find.descendant(
      of: find.byKey(const ValueKey(ArgsFieldKey('Group1', 'priority'))),
      matching: find.byType(ArgsFieldLabel),
    );
    expect(
      find.descendant(
        of: withIcon,
        matching: find.byIcon(Icons.toggle_on_outlined),
      ),
      findsOneWidget,
    );
    final icons = find.descendant(of: withoutIcon, matching: find.byType(Icon));
    expect(tester.widgetList<Icon>(icons).map((icon) => icon.icon), [
      Icons.restore_rounded,
    ]);
    final title = tester.getRect(find.text('Enable'));
    final description = tester.getRect(find.text('enable_help'));
    final next = tester.getRect(withoutIcon);
    expect(
      next.top - description.bottom,
      greaterThan(description.top - title.bottom),
    );
  });
}
