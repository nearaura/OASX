import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_decider.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/common/surfaces/liquid_surface.dart';
import 'package:oasx/ui/notifications/notice_host.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../support/settings_test_support.dart';

class _HostController extends NotificationsController {
  _HostController(this._state);

  final NotificationsState _state;

  @override
  Future<NotificationsState> build() async => _state;
}

NoticeEntry _entry(
  String id, {
  NoticeKind kind = NoticeKind.complete,
  String title = '应用内完成提醒',
  String body = '内容',
  NoticeTarget target = NoticeTarget.inApp,
}) => NoticeEntry(
  notice: Notice(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: DateTime.utc(2026),
  ),
  target: target,
  unread: true,
);

Future<void> _pumpHost(
  WidgetTester tester,
  List<NoticeEntry> entries, {
  Size size = const Size(1280, 800),
  FakeViewPadding padding = FakeViewPadding.zero,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = padding;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsProvider.overrideWith(TestSettingsController.new),
        notificationsProvider.overrideWith(
          () => _HostController(NotificationsState(entries: entries)),
        ),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) =>
            NoticeHost(onRoute: (_) async {}, child: child!),
        home: const Scaffold(body: Text('正文')),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('横幅在根 builder 中可渲染且超时不标记已读', (tester) async {
    await _pumpHost(tester, [
      _entry('visible', title: '应用内完成提醒'),
      _entry('system', title: '系统提醒不渲染横幅', target: NoticeTarget.system),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('应用内完成提醒'), findsOneWidget);
    expect(find.text('系统提醒不渲染横幅'), findsNothing);

    await tester.pump(const Duration(seconds: 7));
    await tester.pump();
    expect(find.text('应用内完成提醒'), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NoticeHost)),
    );
    expect(container.read(notificationsProvider).requireValue.unreadCount, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('横幅使用液态玻璃并随内容收缩且保持顶部居中', (tester) async {
    await _pumpHost(tester, [
      _entry('short', title: '短', body: '短'),
      _entry(
        'long',
        title: '很长的事件标题一长串文字用来撑开宽度',
        body: '这是一段很长很长的正文内容用来验证宽度到达上限之后会换行省略而不是把整行铺满。' * 2,
      ),
    ]);
    expect(find.byType(LiquidSurface), findsNWidgets(2));
    final flow = find.byKey(const ValueKey('notice-banner-flow'));
    expect(flow, findsNWidgets(2));
    final painters = tester
        .widgetList<CustomPaint>(flow)
        .map((paint) => paint.foregroundPainter)
        .toList();
    expect(identical(painters[0], painters[1]), isFalse);

    final shortRect = tester.getRect(find.byType(LiquidSurface).at(0));
    final longRect = tester.getRect(find.byType(LiquidSurface).at(1));
    expect(shortRect.width, lessThan(300));
    expect(longRect.width, 420);
    expect(shortRect.center.dx, closeTo(640, 0.5));
    expect(longRect.center.dx, closeTo(640, 0.5));
    expect(shortRect.top, 12);
    expect(longRect.top, greaterThan(shortRect.bottom));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('有状态栏时横幅顶部只让安全区生效一次', (tester) async {
    await _pumpHost(tester, [
      _entry('one'),
    ], padding: const FakeViewPadding(top: 24, left: 8, right: 8));
    final rect = tester.getRect(find.byType(LiquidSurface));
    // 12 + 24 = 36；曾经外层加 padding.top、内层再套 SafeArea，渲染成 60。 见 docs/openspec/changes/add-notification-system/design.md
    expect(rect.top, 36);
    // 左右安全区只由 SafeArea 计入一次：内容居中，但不越过 12 + 8。 见 docs/openspec/changes/add-notification-system/design.md
    expect(rect.left, greaterThanOrEqualTo(20));
    expect(rect.right, lessThanOrEqualTo(1280 - 20));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
