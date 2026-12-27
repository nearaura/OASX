import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/notices/notice.dart';
import 'package:oasx/notices/notice_decider.dart';
import 'package:oasx/state/common/modal_overlay_state.dart';
import 'package:oasx/state/community/star_prompt_state.dart';
import 'package:oasx/state/notifications/notifications_state.dart';
import 'package:oasx/state/settings_state.dart';
import 'package:oasx/ui/community/star_prompt_dialog.dart';
import 'package:oasx/ui/community/star_prompt_host.dart';
import 'package:oasx/ui/themes/app_theme.dart';

import '../../support/settings_test_support.dart';

const _settle = StarPromptRules.settle;
const _dialogIn = Duration(milliseconds: 700);
final _zh = baseMessages[const Locale('zh', 'CN')]!;
final _en = baseMessages[const Locale('en', 'US')]!;

class _FakeController extends StarPromptController {
  _FakeController(this.initial);

  final StarPromptRecord initial;
  int shownCalls = 0;
  int finishCalls = 0;

  @override
  StarPromptRecord build() => initial;

  @override
  void shown() {
    shownCalls++;
    state = state.copyWith(shows: state.shows + 1, askedAt: state.used);
  }

  @override
  Future<void> finish() async {
    finishCalls++;
    state = state.copyWith(finished: true);
  }
}

class _FakeOverlay extends ModalOverlay {
  _FakeOverlay(this.initial);

  final bool initial;

  @override
  bool build() => initial;
}

class _FakeNotifications extends NotificationsController {
  _FakeNotifications(this.initial);

  final NotificationsState initial;

  @override
  Future<NotificationsState> build() async => initial;

  void setBanners(List<NoticeEntry> entries) {
    state = AsyncData(state.requireValue.copyWith(entries: entries));
  }
}

NoticeEntry _banner() => NoticeEntry(
  notice: Notice(
    id: 'banner',
    kind: NoticeKind.complete,
    title: '任务完成',
    body: '内容',
    createdAt: DateTime.utc(2026),
  ),
  target: NoticeTarget.inApp,
  unread: true,
);

class _Harness {
  _Harness(this.controller, this.notices, this.container);

  final _FakeController controller;
  final _FakeNotifications notices;
  final ProviderContainer container;
  final openedUrls = <Uri>[];
  bool openerSucceeds = true;
}

Future<_Harness> _pumpHost(
  WidgetTester tester, {
  StarPromptRecord record = const StarPromptRecord(used: Duration(minutes: 31)),
  bool overlay = false,
  List<NoticeEntry> banners = const [],
  bool menuOpen = false,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Widget? child,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  final controller = _FakeController(record);
  final notices = _FakeNotifications(NotificationsState(entries: banners));
  late final _Harness harness;
  final container = ProviderContainer(
    overrides: [
      settingsProvider.overrideWith(TestSettingsController.new),
      starPromptProvider.overrideWith(() => controller),
      modalOverlayProvider.overrideWith(() => _FakeOverlay(overlay)),
      notificationsProvider.overrideWith(() => notices),
      starPromptLinkOpenerProvider.overrideWithValue((url) async {
        harness.openedUrls.add(url);
        return harness.openerSucceeds;
      }),
    ],
  );
  harness = _Harness(controller, notices, container);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildLightTheme(),
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: app!,
        ),
        home: StarPromptHost(
          menuOpen: menuOpen,
          child: child ?? const Scaffold(body: Text('正文')),
        ),
      ),
    ),
  );
  await tester.pump();
  return harness;
}

// 走完「安静 3 秒 → 拿许可 → 弹窗出现」。 见 docs/design/star-prompt.md
Future<void> _settleAndShow(WidgetTester tester) async {
  await tester.pump(_settle);
  await tester.pump();
  await tester.pump(_dialogIn);
  await tester.pump();
}

Future<void> _closeHost(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox.shrink());

// 只属于提示的按钮文案：比标题里的「不知火」更不容易误判。 见 docs/design/star-prompt.md
Finder _dialog() => find.text(_zh['starPromptLater']!);

void main() {
  test('标题在中点附近断行，不让「啦~」单独一行', () {
    expect(balanceTitle('不知火已经在 OASX 里陪你半个小时啦~'), '不知火已经在 OASX\n里陪你半个小时啦~');
    expect(
      balanceTitle(
        'Shiranui has kept you company in OASX for half an hour now~',
      ),
      contains('\n'),
    );
    expect(balanceTitle('短'), '短');
    expect(balanceTitle('已经\n断行'), '已经\n断行');
  });

  testWidgets('累计到期且安静满 3 秒才弹，同一次运行不重复弹', (tester) async {
    final harness = await _pumpHost(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(_dialog(), findsNothing);
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    expect(harness.controller.shownCalls, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsOneWidget);
    expect(harness.controller.shownCalls, 1);
    await _closeHost(tester);
  });

  testWidgets('未到期不弹', (tester) async {
    await _pumpHost(
      tester,
      record: const StarPromptRecord(used: Duration(minutes: 29)),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    await _closeHost(tester);
  });

  testWidgets('有模态浮层时等它关闭，满 3 秒才弹', (tester) async {
    final harness = await _pumpHost(tester, overlay: true);
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    harness.container.read(modalOverlayProvider.notifier).update(false);
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    await _closeHost(tester);
  });

  testWidgets('通知横幅显示时不弹，横幅收起后再等 3 秒', (tester) async {
    final harness = await _pumpHost(tester, banners: [_banner()]);
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    harness.notices.setBanners(const []);
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    await _closeHost(tester);
  });

  testWidgets('键盘弹着时不弹', (tester) async {
    await _pumpHost(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    await _closeHost(tester);
  });

  testWidgets('输入框持有焦点时不弹', (tester) async {
    await _pumpHost(tester, child: const Scaffold(body: TextField()));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    await _closeHost(tester);
  });

  testWidgets('窄屏停在菜单页时不弹', (tester) async {
    await _pumpHost(tester, menuOpen: true, size: const Size(390, 844));
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    await _closeHost(tester);
  });

  testWidgets('应用不在前台时不弹，回到前台再等 3 秒', (tester) async {
    await _pumpHost(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    expect(_dialog(), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    await _closeHost(tester);
  });

  testWidgets('别的模态持有许可时排队等待，等待期间不记展示次数', (tester) async {
    final harness = await _pumpHost(tester);
    final gate = harness.container.read(modalGateProvider);
    final permit = await gate.acquire('other');
    await tester.pump(_settle + const Duration(milliseconds: 100));
    await tester.pump();
    expect(_dialog(), findsNothing);
    expect(harness.controller.shownCalls, 0);
    gate.release(permit);
    await tester.pump();
    await tester.pump(_dialogIn);
    await tester.pump();
    expect(_dialog(), findsOneWidget);
    expect(harness.controller.shownCalls, 1);
    await _closeHost(tester);
  });
}
