import 'dart:io';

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
