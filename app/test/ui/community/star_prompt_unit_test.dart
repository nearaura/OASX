import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/base_messages.dart';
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

const _beforeSettle = Duration(seconds: 2);

const _dialogIn = Duration(milliseconds: 700);

final _zh = baseMessages[const Locale('zh', 'CN')]!;

class _FakeController extends StarPromptController {_FakeController(this.initial); final StarPromptRecord initial; int shownCalls = 0; int finishCalls = 0; @override StarPromptRecord build() => initial; @override void shown() {shownCalls++; state = state.copyWith(shows: state.shows + 1, askedAt: state.used);} @override Future<void> finish() async {finishCalls++; state = state.copyWith(finished: true);}}

class _FakeOverlay extends ModalOverlay {_FakeOverlay(this.initial); final bool initial; @override bool build() => initial;}

class _FakeNotifications extends NotificationsController {_FakeNotifications(this.initial); final NotificationsState initial; @override Future<NotificationsState> build() async => initial; void setBanners(List<NoticeEntry> entries) {state = AsyncData(state.requireValue.copyWith(entries: entries));}}

NoticeEntry _banner() => NoticeEntry(notice: Notice(id: 'banner', kind: NoticeKind.complete, title: '任务完成', body: '内容', createdAt: DateTime.utc(2026)), target: NoticeTarget.inApp, unread: true);

class _Harness {_Harness(this.controller, this.notices, this.container); final _FakeController controller; final _FakeNotifications notices; final ProviderContainer container; final openedUrls = <Uri>[]; bool openerSucceeds = true;}

Future<_Harness> _pumpHost(WidgetTester tester, {StarPromptRecord record = const StarPromptRecord(used: Duration(minutes: 31)), bool overlay = false, List<NoticeEntry> banners = const [], bool menuOpen = false, Size size = const Size(1280, 800), double textScale = 1, Widget? child}) async {tester.view.devicePixelRatio = 1; tester.view.physicalSize = size; addTearDown(tester.view.reset); final controller = _FakeController(record); final notices = _FakeNotifications(NotificationsState(entries: banners)); late final _Harness harness; final container = ProviderContainer(overrides: [settingsProvider.overrideWith(TestSettingsController.new), starPromptProvider.overrideWith(() => controller), modalOverlayProvider.overrideWith(() => _FakeOverlay(overlay)), notificationsProvider.overrideWith(() => notices), starPromptLinkOpenerProvider.overrideWithValue((url) async {harness.openedUrls.add(url); return harness.openerSucceeds;})]); harness = _Harness(controller, notices, container); addTearDown(container.dispose); await tester.pumpWidget(UncontrolledProviderScope(container: container, child: MaterialApp(theme: buildLightTheme(), builder: (context, app) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)), child: app!), home: StarPromptHost(menuOpen: menuOpen, child: child ?? const Scaffold(body: Text('正文')))))); await tester.pump(); return harness;}

Future<void> _settleAndShow(WidgetTester tester) async {await tester.pump(_settle); await tester.pump(); await tester.pump(_dialogIn); await tester.pump();}

Future<void> _closeHost(WidgetTester tester) => tester.pumpWidget(const SizedBox.shrink());

Finder _dialog() => find.text(_zh['starPromptLater']!);

void main() {
  test('标题在中点附近断行，不让「啦~」单独一行', () {expect(balanceTitle('不知火已经在 OASX 里陪你半个小时啦~'), '不知火已经在 OASX\n里陪你半个小时啦~'); expect(balanceTitle('Shiranui has kept you company in OASX for half an hour now~'), contains('\n')); expect(balanceTitle('短'), '短'); expect(balanceTitle('已经\n断行'), '已经\n断行');});
}
