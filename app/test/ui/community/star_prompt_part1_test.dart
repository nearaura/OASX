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
  testWidgets('等待期间条件失效就取消排队，安静后重新申请', (tester) async {
    final harness = await _pumpHost(tester);
    final gate = harness.container.read(modalGateProvider);
    final permit = await gate.acquire('other');
    await tester.pump(_settle + const Duration(milliseconds: 100));
    harness.container.read(modalOverlayProvider.notifier).update(true);
    await tester.pump();
    gate.release(permit);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_dialog(), findsNothing);
    expect(harness.controller.shownCalls, 0);
    harness.container.read(modalOverlayProvider.notifier).update(false);
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    expect(harness.controller.shownCalls, 1);
    await _closeHost(tester);
  });

  testWidgets('下次再说只记展示不结束', (tester) async {
    final harness = await _pumpHost(tester);
    await _settleAndShow(tester);
    await tester.tap(find.text(_zh['starPromptLater']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.controller.finishCalls, 0);
    expect(harness.controller.shownCalls, 1);
    await _closeHost(tester);
  });

  testWidgets('已经点过永久结束', (tester) async {
    final harness = await _pumpHost(tester);
    await _settleAndShow(tester);
    await tester.tap(find.text(_zh['starPromptDone']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.controller.finishCalls, 1);
    await _closeHost(tester);
  });

  testWidgets('点 star 打开 OAS 仓库并结束提示', (tester) async {
    final harness = await _pumpHost(tester);
    await _settleAndShow(tester);
    await tester.tap(find.text(_zh['starPromptStar']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.openedUrls, [Uri.parse(starProjectPage)]);
    expect(harness.controller.finishCalls, 1);
    await _closeHost(tester);
  });

  testWidgets('测试页的预览请求会弹窗，打开外链但不写记录', (tester) async {
    final harness = await _pumpHost(tester, record: const StarPromptRecord());
    harness.container.read(starPromptPreviewProvider.notifier).request();
    await tester.pump();
    await _settleAndShow(tester);
    expect(_dialog(), findsOneWidget);
    expect(harness.controller.shownCalls, 0);
    await tester.tap(find.text(_zh['starPromptStar']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.openedUrls, [Uri.parse(starProjectPage)]);
    expect(harness.controller.finishCalls, 0);
    await _closeHost(tester);
  });

  testWidgets('打不开浏览器时复制地址并轻提示', (tester) async {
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
    final harness = await _pumpHost(tester);
    harness.openerSucceeds = false;
    await _settleAndShow(tester);
    await tester.tap(find.text(_zh['starPromptStar']!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(copied, [starProjectPage]);
    expect(find.text(_zh['starPromptUrlCopied']!), findsOneWidget);
    await _closeHost(tester);
  });

  group('对话框内容', () {
    Future<void> pumpDialog(
      WidgetTester tester, {
      required int ask,
      int hours = 0,
      bool reducedMotion = false,
      bool english = false,
    }) async {
      if (english) {
        L10nBinding.install(TranslationMap(), const Locale('en', 'US'));
        addTearDown(
          () => L10nBinding.install(TranslationMap(), fallbackLocale),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reducedMotion),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: StarPromptDialog(hours: hours, ask: ask, onShown: () {}),
            ),
          ),
        ),
      );
      if (!reducedMotion) {
        await tester.pump(const Duration(milliseconds: 600));
      }
    }

    testWidgets('五档正文与请求各不相同，最后一档说明是最后一次', (tester) async {
      const bodyKeys = [
        'starPromptBody',
        'starPromptBody2',
        'starPromptBody3',
        'starPromptBody4',
        'starPromptBody5',
      ];
      const pleaKeys = [
        'starPromptPlea',
        'starPromptPlea2',
        'starPromptPlea3',
        'starPromptPlea4',
        'starPromptPlea5',
      ];
      for (var ask = 0; ask < 5; ask++) {
        await pumpDialog(tester, ask: ask);
        expect(find.text(_zh[bodyKeys[ask]]!), findsOneWidget);
        expect(find.text(_zh[pleaKeys[ask]]!), findsOneWidget);
      }
      expect(_zh['starPromptBody5']!, contains('最后一次'));
      await _closeHost(tester);
    });
    testWidgets('第一句写实际时长', (tester) async {
      await pumpDialog(tester, ask: 0);
      expect(find.text('不知火已经在 OASX\n里陪你半个小时啦~'), findsOneWidget);
      await pumpDialog(tester, ask: 1, hours: 1);
      expect(find.text('不知火已经在 OASX\n里陪你一个小时啦~'), findsOneWidget);
      await pumpDialog(tester, ask: 1, hours: 5);
      expect(find.textContaining('5 个小时啦~'), findsOneWidget);
      await _closeHost(tester);
    });
    testWidgets('英文文案完整', (tester) async {
      await pumpDialog(tester, ask: 0, hours: 0, english: true);
      expect(find.textContaining('Shiranui'), findsWidgets);
      expect(find.text(_en['starPromptStar']!), findsOneWidget);
      expect(find.text(_en['starPromptDone']!), findsOneWidget);
      expect(find.text(_en['starPromptLater']!), findsOneWidget);
      await _closeHost(tester);
    });
    testWidgets('减少动效时不做弹起动画', (tester) async {
      await pumpDialog(tester, ask: 0, reducedMotion: true);
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('star-prompt-content')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1);
      await _closeHost(tester);
    });
  });
}
