import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('window_manager');
  const screens = MethodChannel('dev.leanflutter.plugins/screen_retriever');
  final calls = <MethodCall>[];
  Completer<void>? ready;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    calls.clear();
    ready = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'waitUntilReadyToShow':
          await ready?.future;
          return null;
        case 'isFullScreen':
        case 'isMaximized':
        case 'isMinimized':
          return false;
        case 'getBounds':
          return {'x': 0.0, 'y': 0.0, 'width': 1200.0, 'height': 800.0};
        default:
          return null;
      }
    });
    messenger.setMockMethodCallHandler(screens, (call) async {
      final display = {
        'id': 'primary',
        'size': {'width': 1920.0, 'height': 1080.0},
        'visiblePosition': {'dx': 0.0, 'dy': 0.0},
      };
      return switch (call.method) {
        'getPrimaryDisplay' => display,
        'getAllDisplays' => {
          'displays': [display],
        },
        'getCursorScreenPoint' => {'dx': 0.0, 'dy': 0.0},
        _ => null,
      };
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(screens, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> drain() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('窗口配置完成后才返回，交给原生首帧回调显示窗口', () async {
    ready = Completer<void>();
    var completed = false;
    final configuration = configureDesktopWindow().then(
      (_) => completed = true,
    );
    await drain();
    final returnedBeforeReady = completed;
    ready!.complete();
    await configuration;
    await drain();

    expect(returnedBeforeReady, isFalse);
    expect(calls.map((call) => call.method), isNot(contains('show')));
    expect(calls.map((call) => call.method), contains('setSkipTaskbar'));
  });

  test('原生启动背景不透明，首帧之前不会透出桌面', () async {
    await configureDesktopWindow();
    await drain();
    final background = calls.singleWhere(
      (call) => call.method == 'setBackgroundColor',
    );
    expect((background.arguments as Map)['backgroundColorA'], 255);
  });
}
