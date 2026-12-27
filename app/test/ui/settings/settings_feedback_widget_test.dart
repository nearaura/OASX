import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oas_platform/oas_platform.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_sink.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/ui/common/feedback.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/settings/autostart_state.dart';
import 'package:oasx/ui/settings/settings_view.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../store/support/storage_test_support.dart';

final class _FakeNoticeSink implements NoticeSink {
  int requestPermissionCalls = 0;

  @override
  Stream<String> get taps => const Stream.empty();

  @override
  Future<String?> initialize() async => null;

  @override
  Future<bool> isPermissionGranted() async => false;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return true;
  }

  @override
  Future<void> show(Notice notice) async {}

  @override
  Future<void> cancel(Notice notice) async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets('系统通知权限提示走右上角轻提示', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1800, 2100);
    addTearDown(tester.view.reset);

    final sink = _FakeNoticeSink();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...storageOverrides(),
          autostartClientProvider.overrideWithValue(
            const UnsupportedAutostartClient(),
          ),
          noticeSinkProvider.overrideWithValue(sink),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: SettingsView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final permissionTile = find.text('系统通知权限');
    await tester.ensureVisible(permissionTile);
    await tester.pumpAndSettle();
    await tester.tap(permissionTile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(sink.requestPermissionCalls, 1);
    expect(find.text('系统通知已启用'), findsOneWidget);
    final feedback = find.ancestor(
      of: find.text('系统通知已启用'),
      matching: find.byType(LiquidSurface),
    );
    expect(feedback, findsOneWidget);
    final rect = tester.getRect(feedback);
    expect(rect.top, 12);
    expect(rect.right, 1800 - 12);

    await tester.pump(feedbackDurationMax);
    await tester.pump();
  });
}
