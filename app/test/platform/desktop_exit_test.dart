import 'dart:async';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/exit_sequence.dart';

// 假宿主记录调用顺序。实测（2026-12-14）：退出若走 `windowManager.destroy()`，Windows 上窗口要等约 3 秒才消失，期间界面不响应；走 `close()` 是 200 毫秒。 见 docs/architecture.md
final class _FakeDesktopHost implements DesktopHost {
  final calls = <String>[];
  bool preventClose = true;
  bool failClose = false;

  @override
  Future<void> initialize() async => calls.add('initialize');

  @override
  Future<void> setPreventClose(bool value) async {
    preventClose = value;
    calls.add('setPreventClose');
  }

  @override
  Future<void> hide() async => calls.add('hide');

  @override
  Future<void> show() async => calls.add('show');

  @override
  Future<void> close() async {
    calls.add('close');
    if (failClose) throw StateError('close failed');
  }

  @override
  Future<void> dispose() async => calls.add('dispose');

  @override
  Future<void> setBounds(Rect bounds) async => calls.add('setBounds');

  @override
  Future<List<Rect>> displayWorkAreas() async => const [];

  @override
  Future<({Rect bounds, bool maximized})?> captureNormalBounds() async => null;

  @override
  Future<void> maximize() async => calls.add('maximize');
}

void main() {
  test('退出先摘托盘，再走系统关闭流程', () async {
    final window = _FakeDesktopHost();
    var released = false;
    final exit = ExitSequence(
      releaseTray: () async => released = true,
      window: window,
    );

    await exit.run();

    expect(released, isTrue);
    expect(window.preventClose, isFalse);
    expect(window.calls, ['setPreventClose', 'close']);
  });

  test('重复触发退出只执行一次', () async {
    final window = _FakeDesktopHost();
    var releases = 0;
    final exit = ExitSequence(
      releaseTray: () async => releases++,
      window: window,
    );

    await Future.wait([exit.run(), exit.run()]);

    expect(releases, 1);
    expect(window.calls.where((call) => call == 'close').length, 1);
  });

  test('关闭失败后可以重试退出', () async {
    final window = _FakeDesktopHost()..failClose = true;
    var releases = 0;
    final exit = ExitSequence(
      releaseTray: () async => releases++,
      window: window,
    );

    await expectLater(exit.run(), throwsA(isA<StateError>()));

    window.failClose = false;
    await exit.run();

    expect(releases, 2);
    expect(window.calls.where((call) => call == 'close').length, 2);
  });

  // 守卫：退出阶段能并行就并行，别退回逐段 await；串行会让退出耗时叠加。 见 docs/openspec/changes/app-shutdown/design.md
  test('保存窗口边界、摘托盘与解除关闭拦截并行，close 最后调用', () async {
    final window = _FakeDesktopHost();
    final started = <String>[];
    final saveDone = Completer<void>();
    final releaseDone = Completer<void>();
    final exit = ExitSequence(
      releaseTray: () {
        started.add('releaseTray');
        return releaseDone.future;
      },
      window: window,
      saveWindowBounds: () {
        started.add('saveWindowBounds');
        return saveDone.future;
      },
    );

    final running = exit.run();
    await Future<void>.delayed(Duration.zero);

    expect(started, containsAll(['saveWindowBounds', 'releaseTray']));
    expect(window.preventClose, isFalse);
    expect(window.calls, isNot(contains('close')));

    saveDone.complete();
    releaseDone.complete();
    await running;

    expect(window.calls, ['setPreventClose', 'close']);
  });

  test('保存窗口边界默认超时不超过 400 ms', () {
    final exit = ExitSequence(
      releaseTray: () async {},
      window: _FakeDesktopHost(),
    );

    expect(
      exit.saveTimeout,
      lessThanOrEqualTo(const Duration(milliseconds: 400)),
    );
  });

  test('摘托盘失败时不关闭窗口，可重试退出', () async {
    final window = _FakeDesktopHost();
    var attempts = 0;
    final exit = ExitSequence(
      releaseTray: () async {
        attempts++;
        if (attempts == 1) throw StateError('tray failed');
      },
      window: window,
    );

    await expectLater(exit.run(), throwsA(isA<StateError>()));
    expect(window.calls, ['setPreventClose']);

    await exit.run();
    expect(window.calls, ['setPreventClose', 'setPreventClose', 'close']);
  });

  test('保存窗口边界失败仍继续退出并报告错误', () async {
    final window = _FakeDesktopHost();
    final calls = <String>[];
    Object? reported;
    final exit = ExitSequence(
      releaseTray: () async => calls.add('releaseTray'),
      window: window,
      saveWindowBounds: () async => throw StateError('save failed'),
      onSaveError: (error) => reported = error,
    );

    await exit.run();

    expect(reported, isA<StateError>());
    expect(calls, ['releaseTray']);
    expect(window.calls, ['setPreventClose', 'close']);
  });

  test('保存窗口边界超时不阻塞退出', () async {
    final window = _FakeDesktopHost();
    final calls = <String>[];
    Object? reported;
    final pending = Completer<void>();
    final exit = ExitSequence(
      releaseTray: () async => calls.add('releaseTray'),
      window: window,
      saveWindowBounds: () => pending.future,
      saveTimeout: const Duration(milliseconds: 20),
      onSaveError: (error) => reported = error,
    );

    await exit.run();

    expect(reported, isA<TimeoutException>());
    expect(calls, ['releaseTray']);
    expect(window.calls, ['setPreventClose', 'close']);
  });

  // 真实耗时由 tool/close_latency.py 测；这里只挡代码退回 destroy 路径。 见 docs/architecture.md
  test('桌面层不再调用 windowManager.destroy', () {
    final sources = Directory('lib/platform/desktop')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .map(
          (file) => file
              .readAsStringSync()
              .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
              .replaceAll(RegExp(r'//.*'), ''),
        );
    for (final source in sources) {
      expect(
        RegExp(r'\.destroy\(').hasMatch(source),
        isFalse,
        reason: 'destroy() 在 Windows 上要等约 3 秒才关窗，用 close()。',
      );
    }
  });
}
