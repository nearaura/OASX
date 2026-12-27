import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/state/update/app_update_state.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/update/app_update_sheet.dart';
import 'package:oasx/update/app_version.dart';
import 'package:oasx/update/update_downloader_contract.dart';
import 'package:oasx/update/update_models.dart';
import 'package:oasx/update/update_preferences.dart';

import '../../support/settings_test_support.dart';
import '../../support/update_test_support.dart';
import '../../support/update_ui_test_support.dart';

final _zh = baseMessages[const Locale('zh', 'CN')]!;
final _currentVersion = AppVersion.tryParse('1.1.0+1')!;

AppUpdateState _state({
  AppUpdatePhase phase = AppUpdatePhase.idle,
  bool candidate = true,
  bool checkable = true,
  UpdateDownloadProgress? progress,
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
  downloadProgress: progress,
);

Future<TestAppUpdateController> _pump(
  WidgetTester tester, {
  required AppUpdateState state,
  bool viaSheet = false,
  TestAppUpdateController? controller,
}) async {
  tester.view.physicalSize = const Size(600, 900);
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
        home: viaSheet
            ? Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => showAppUpdateSheet(context),
                      child: const Text('open'),
                    ),
                  ),
                ),
              )
            : const Scaffold(body: AppUpdateSheet()),
      ),
    ),
  );
  await tester.pump();
  if (viaSheet) {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
  return updateController;
}

void main() {
  testWidgets('更新面板显示版本、大小、来源、说明和 star', (tester) async {
    await _pump(tester, state: _state());
    expect(find.text(_zh['updateCurrentVersion']!), findsOneWidget);
    expect(find.text(_zh['updateTargetVersion']!), findsOneWidget);
    expect(find.text('1.1.0+1'), findsOneWidget);
    expect(find.text('1.2.0+202612231430'), findsOneWidget);
    expect(find.text('1.0 KB'), findsOneWidget);
    expect(find.text('github'), findsOneWidget);
    expect(find.text('测试发行说明'), findsOneWidget);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
    expect(find.text(_zh['updateUpdateNow']!), findsOneWidget);
  });

  testWidgets('下载进度和取消入口可见', (tester) async {
    await _pump(
      tester,
      state: _state(
        phase: AppUpdatePhase.downloading,
        progress: const UpdateDownloadProgress(
          stage: UpdateDownloadStage.downloading,
          received: 512,
          total: 1024,
          sourceId: 'github',
        ),
      ),
    );
    expect(
      find.text(_zh['updateDownloadingPercent']!.replaceAll('{percent}', '50')),
      findsOneWidget,
    );
    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, 0.5);
    expect(
      find.text(
        _zh['updateDownloadProgress']!
            .replaceAll('{received}', '512 B')
            .replaceAll('{total}', '1.0 KB'),
      ),
      findsOneWidget,
    );
    expect(find.text(_zh['updateBackgroundHint']!), findsOneWidget);
    expect(find.text(_zh['updateCancelDownload']!), findsOneWidget);
    expect(find.text(_zh['updateBackgroundDownload']!), findsOneWidget);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
  });

  testWidgets('校验中显示不确定进度', (tester) async {
    await _pump(tester, state: _state(phase: AppUpdatePhase.verifying));
    expect(find.text(_zh['updateVerifying']!), findsWidgets);
    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, isNull);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
  });

  testWidgets('下载完成不会自动安装，用户点击后才调用安装', (tester) async {
    final controller = await _pump(
      tester,
      state: _state(phase: AppUpdatePhase.ready),
    );
    expect(controller.installCalls, 0);
    expect(find.text(_zh['updateReady']!), findsOneWidget);
    expect(find.text(_zh['updateInstallNow']!), findsOneWidget);
    await tester.tap(find.text(_zh['updateInstallNow']!));
    await tester.pump();
    expect(controller.installCalls, 1);
  });

  testWidgets('不支持更新时显示空态和检查入口', (tester) async {
    await _pump(tester, state: _state(candidate: false, checkable: false));
    expect(find.text(_zh['updateNoCandidate']!), findsOneWidget);
    expect(find.text(_zh['aboutCheckUpdate']!), findsOneWidget);
    expect(find.text(_zh['updateTargetVersion']!), findsNothing);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
  });

  testWidgets('检查已是最新时在面板显示轻提示', (tester) async {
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
    expect(find.text(_zh['aboutUpToDate']!), findsOneWidget);
    await tester.pump(feedbackDurationMax);
  });

  testWidgets('更新面板关闭后可以重新打开', (tester) async {
    await _pump(tester, state: _state(candidate: false), viaSheet: true);
    expect(find.text(_zh['updateSheetTitle']!), findsOneWidget);
    await tester.tap(find.text(_zh['updateLater']!));
    await tester.pumpAndSettle();
    expect(find.text(_zh['updateSheetTitle']!), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(_zh['updateSheetTitle']!), findsOneWidget);
    expect(find.text(_zh['starPromptSettingsRow']!), findsOneWidget);
  });
}
