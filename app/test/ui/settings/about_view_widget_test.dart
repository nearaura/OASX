import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/settings/about_view.dart';
import 'package:oasx/ui/themes/app_icons.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/update/about_metadata.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_preferences.dart';

import '../../support/settings_test_support.dart';
import '../../support/update_test_support.dart';
import '../../support/update_ui_test_support.dart';

final _zh = baseMessages[const Locale('zh', 'CN')]!;
final _currentVersion = AppVersion.tryParse('1.1.0+1')!;

AppUpdateState _state({
  bool checkable = true,
  AppUpdatePhase phase = AppUpdatePhase.idle,
  bool candidate = true,
}) => AppUpdateState(
  currentVersion: _currentVersion,
  checkable: checkable,
  target: testTarget,
  phase: phase,
  candidate: candidate
      ? UpdateCandidate(
          release: testRelease().release,
          assets: testRelease().assets,
        )
      : null,
  preferences: AppUpdatePreferences(lastCheckSucceeded: candidate),
);

Future<TestAppUpdateController> _pump(
  WidgetTester tester, {
  required AppUpdateState state,
  TestAppUpdateController? controller,
}) async {
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final updateController =
      controller ??
      TestAppUpdateController(
        state,
        checkResult: AppUpdateCheckResult.upToDate,
      );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appUpdateProvider.overrideWith(() => updateController),
        settingsProvider.overrideWith(TestSettingsController.new),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: AboutView()),
      ),
    ),
  );
  await tester.pump();
  return updateController;
}

void main() {
  testWidgets('关于页显示当前版本、目标版本和更新开关', (tester) async {
    await _pump(tester, state: _state());
    expect(find.text('1.1.0+1'), findsOneWidget);
    expect(find.text(_zh['aboutCheckUpdate']!), findsOneWidget);
    expect(
      find.text(_zh['aboutStatusNewVersion']!.replaceAll('{version}', '1.2.0')),
      findsOneWidget,
    );
    expect(find.text(_zh['aboutAutoCheck']!), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
  });

  testWidgets('关于页使用应用图标集，作者链接显示外链图标', (tester) async {
    await _pump(tester, state: _state());
    expect(find.byIcon(AppIcons.info), findsOneWidget);
    expect(find.byIcon(AppIcons.checkUpdate), findsOneWidget);
    expect(find.byIcon(AppIcons.autoUpdate), findsOneWidget);
    expect(find.byIcon(AppIcons.starProject), findsOneWidget);
    expect(find.byIcon(AppIcons.profile), findsOneWidget);
    expect(find.byIcon(AppIcons.openExternal), findsNWidgets(2));
    expect(find.byIcon(Icons.code), findsNothing);
    expect(find.byIcon(Icons.play_circle_outline), findsNothing);
  });

  testWidgets('不支持更新时关于页保留版本但不展示更新区', (tester) async {
    await _pump(tester, state: _state(checkable: false));
    expect(find.text('1.1.0+1'), findsOneWidget);
    expect(find.text(_zh['aboutSectionUpdate']!), findsNothing);
    expect(find.text(_zh['aboutCheckUpdate']!), findsNothing);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('自动检查开关调用控制器', (tester) async {
    final controller = await _pump(tester, state: _state());
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(controller.autoCheckValue, isFalse);
  });

  testWidgets('手动检查已是最新时显示轻提示', (tester) async {
    final controller = await _pump(
      tester,
      state: _state(candidate: false),
      controller: TestAppUpdateController(
        _state(candidate: false),
        checkResult: AppUpdateCheckResult.upToDate,
      ),
    );
    await tester.tap(find.text(_zh['aboutCheckUpdate']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.checkCalls, 1);
    expect(controller.lastManual, isTrue);
    expect(find.text(_zh['aboutUpToDate']!), findsOneWidget);
    await tester.pump(feedbackDurationMax);
  });

  testWidgets('作者链接打不开时复制地址并轻提示', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    const launcherChannel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      launcherChannel,
      (call) async => false,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        launcherChannel,
        null,
      ),
    );

    await _pump(tester, state: _state(candidate: false));
    await tester.tap(find.text(_zh['aboutAuthorGithub']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(copied, [kOasxAuthorGitHubUrl]);
    expect(find.text(_zh['aboutAuthorLinkCopied']!), findsOneWidget);
    await tester.pump(feedbackDurationMax);
  });
}
