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
  testWidgets('窄屏、大字号与桌面都不溢出，内容宽度受限', (tester) async {
    await _pumpHost(tester, size: const Size(360, 780), textScale: 1.3);
    await _settleAndShow(tester);
    expect(tester.takeException(), isNull);
    final content = tester.getSize(
      find.byKey(const ValueKey('star-prompt-content')),
    );
    expect(content.width, lessThanOrEqualTo(340));
    expect(content.width, greaterThan(200));
    expect(
      tester.getSize(find.byType(FilledButton)).width,
      moreOrLessEquals(content.width),
    );
    await _closeHost(tester);
    await _pumpHost(tester, size: const Size(1280, 800));
    await _settleAndShow(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const ValueKey('star-prompt-content'))).width,
      340,
    );
    await _closeHost(tester);
  });

  testWidgets('返回键等于下次再说', (tester) async {
    final harness = await _pumpHost(tester);
    await _settleAndShow(tester);
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(harness.controller.finishCalls, 0);
    expect(_dialog(), findsNothing);
    await _closeHost(tester);
  });
}
