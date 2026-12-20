import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_decider.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/notifications/notifications_view.dart';
import 'package:oasx/ui/themes/app_theme.dart';
import 'package:oasx/ui/themes/oasx_glyphs.dart';

import '../../support/memory_structured_store.dart';

class _ViewController extends NotificationsController {
  _ViewController(this._state);

  final NotificationsState _state;

  @override
  Future<NotificationsState> build() async => _state;
}

NoticeEntry _entry(
  String id, {
  required NoticeKind kind,
  required String title,
  String? body,
  bool unread = true,
  bool routed = false,
}) => NoticeEntry(
  notice: Notice(
    id: id,
    kind: kind,
    title: title,
    body: body ?? '正文 $id',
    createdAt: DateTime.now(),
    hostId: 'oas1',
    sessionId: 'task',
    route: routed ? const NoticeRoute(hostId: 'oas1') : null,
  ),
  target: NoticeTarget.inApp,
  unread: unread,
);

Future<void> _pump(WidgetTester tester, List<NoticeEntry> entries) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageReadyProvider.overrideWith(
          (ref) async => MemoryStructuredStore(),
        ),
        notificationsProvider.overrideWith(
          () => _ViewController(NotificationsState(entries: entries)),
        ),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        home: const Scaffold(body: NotificationsView()),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('通知按时间倒序渲染，并显示未读计数', (tester) async {
    await _pump(tester, [
      _entry('old', kind: NoticeKind.complete, title: '早一点的通知'),
      _entry('new', kind: NoticeKind.approval, title: '最新一条通知'),
      _entry(
        'read',
        kind: NoticeKind.announcement,
        title: '已读的通知',
        unread: false,
      ),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('最新一条通知'), findsOneWidget);
    expect(find.text('早一点的通知'), findsOneWidget);
    expect(find.text('2 条未读'), findsOneWidget);
    final newest = tester.getTopLeft(find.text('最新一条通知')).dy;
    final oldest = tester.getTopLeft(find.text('早一点的通知')).dy;
    expect(newest, lessThan(oldest));
  });

  testWidgets('没有通知时显示空态', (tester) async {
    await _pump(tester, const []);
    expect(tester.takeException(), isNull);
    expect(find.text('暂无通知'), findsOneWidget);
    expect(find.text('暂无未读'), findsOneWidget);
  });

  testWidgets('全部已读清空未读并把按钮置灰', (tester) async {
    await _pump(tester, [
      _entry('a', kind: NoticeKind.complete, title: '通知 A'),
      _entry('b', kind: NoticeKind.failure, title: '通知 B'),
    ]);
    expect(find.text('2 条未读'), findsOneWidget);

    await tester.tap(find.text('全部已读'));
    await tester.pump();

    expect(find.text('暂无未读'), findsOneWidget);
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '全部已读'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('类型筛选只保留该类别', (tester) async {
    await _pump(tester, [
      _entry('done', kind: NoticeKind.complete, title: '完成的通知'),
      _entry('news', kind: NoticeKind.announcement, title: '公告的通知'),
    ]);
    expect(find.text('完成的通知'), findsOneWidget);
    expect(find.text('公告的通知'), findsOneWidget);

    await tester.tap(find.text('公告 1'));
    await tester.pump();

    expect(find.text('公告的通知'), findsOneWidget);
    expect(find.text('完成的通知'), findsNothing);
    expect(find.text('这个分类下还没有通知'), findsNothing);
  });

  testWidgets('点开通知即标记已读', (tester) async {
    await _pump(tester, [
      _entry('only', kind: NoticeKind.complete, title: '唯一一条通知'),
    ]);
    expect(find.text('1 条未读'), findsOneWidget);

    await tester.tap(find.text('唯一一条通知'));
    await tester.pump();

    expect(find.text('暂无未读'), findsOneWidget);
  });

  testWidgets('点开卡片展开整段正文', (tester) async {
    const longBody = '本次更新包含若干改动。\n通知中心重做。\n存储分批清理。';
    await _pump(tester, [
      _entry('long', kind: NoticeKind.update, title: '更新说明', body: longBody),
    ]);
    Text body() => tester.widget<Text>(find.text(longBody));
    expect(body().maxLines, 2);

    await tester.tap(find.text('更新说明'));
    await tester.pump();

    expect(body().maxLines, isNull);
    expect(find.byIcon(OasxGlyphs.caretUp), findsOneWidget);
  });

  testWidgets('更新分类只保留更新通知', (tester) async {
    await _pump(tester, [
      _entry('news', kind: NoticeKind.update, title: '更新通知'),
      _entry('notice', kind: NoticeKind.announcement, title: '公告通知'),
    ]);
    await tester.tap(find.text('更新 1'));
    await tester.pump();

    expect(find.text('更新通知'), findsOneWidget);
    expect(find.text('公告通知'), findsNothing);
  });

  testWidgets('只有更新和公告提供删除文字按钮', (tester) async {
    await _pump(tester, [
      _entry('update', kind: NoticeKind.update, title: '更新通知', routed: true),
      _entry('done', kind: NoticeKind.complete, title: '完成通知', routed: true),
    ]);
    expect(find.text('删除'), findsOneWidget);
    expect(find.text('打开'), findsNWidgets(2));

    // 打开和删除排在同一行，删除在右侧。 见 docs/openspec/changes/add-notification-system/specs/notifications/spec.md
    final open = tester.getCenter(find.text('打开').last);
    final remove = tester.getCenter(find.text('删除'));
    expect(open.dy, moreOrLessEquals(remove.dy, epsilon: 0.5));
    expect(open.dx, lessThan(remove.dx));

    await tester.tap(find.text('删除'));
    await tester.pump();

    expect(find.text('更新通知'), findsNothing);
    expect(find.text('完成通知'), findsOneWidget);
  });
}
