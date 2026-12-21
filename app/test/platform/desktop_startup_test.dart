import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/window_bounds.dart';
import 'package:oasx/platform/desktop/window_memory.dart';

import '../support/memory_structured_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('window_manager');
  const screens = MethodChannel('dev.leanflutter.plugins/screen_retriever');
  final calls = <MethodCall>[];
  Completer<void>? ready;
  var bounds = const Rect.fromLTWH(0, 0, 1200, 800);
  var maximized = false;
  var visible = true;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    calls.clear();
    ready = null;
    bounds = const Rect.fromLTWH(0, 0, 1200, 800);
    maximized = false;
    visible = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'waitUntilReadyToShow':
          await ready?.future;
          return null;
        case 'isFullScreen':
        case 'isMinimized':
          return false;
        case 'isVisible':
          return visible;
        case 'isMaximized':
          return maximized;
        case 'maximize':
          maximized = true;
          bounds = const Rect.fromLTWH(0, 0, 1920, 1040);
          return null;
        case 'unmaximize':
          maximized = false;
          return null;
        case 'getBounds':
          return {
            'x': bounds.left,
            'y': bounds.top,
            'width': bounds.width,
            'height': bounds.height,
          };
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

  test('最大化时保存最近一次普通边界与最大化状态', () async {
    final host = WindowManagerDesktopHost(onClose: () {}, onForeground: (_) {});
    bounds = const Rect.fromLTWH(100, 120, 900, 600);
    final normal = await host.captureNormalBounds();
    expect(normal!.bounds, bounds);
    expect(normal.maximized, isFalse);

    maximized = true;
    bounds = const Rect.fromLTWH(0, 0, 1920, 1040);
    final restored = await host.captureNormalBounds();
    expect(restored!.bounds, const Rect.fromLTWH(100, 120, 900, 600));
    expect(restored.maximized, isTrue);
  });

  test('首次启动没有旧记录，直接最大化退出仍保存初始普通边界', () async {
    final host = WindowManagerDesktopHost(onClose: () {}, onForeground: (_) {});
    bounds = const Rect.fromLTWH(540, 140, 1200, 800);
    await host.initialize();
    await host.toggleMaximize();

    final store = MemoryStructuredStore();
    await saveCurrentWindowBounds(host: host, store: store);

    final record = await store.read(windowBoundsKey);
    expect(record, isNotNull);
    final saved = WindowBounds.decode(record!.valueJson)!;
    expect(saved.rect, const Rect.fromLTWH(540, 140, 1200, 800));
    expect(saved.maximized, isTrue);
  });

  test('隐藏到托盘前缓存普通边界，隐藏后退出取缓存', () async {
    final host = WindowManagerDesktopHost(onClose: () {}, onForeground: (_) {});
    bounds = const Rect.fromLTWH(100, 120, 900, 600);
    await host.hide();
    bounds = const Rect.fromLTWH(0, 0, 1920, 1040);
    final methods = calls.map((call) => call.method).toList();
    expect(methods.indexOf('getBounds'), lessThan(methods.indexOf('hide')));
    final captured = await host.captureNormalBounds();
    expect(captured!.bounds, const Rect.fromLTWH(100, 120, 900, 600));
  });

  test('窗口恢复最大化走 maximize 通道，未显示时等首次聚焦后最大化', () async {
    final host = WindowManagerDesktopHost(onClose: () {}, onForeground: (_) {});
    await host.maximize();
    expect(calls.map((call) => call.method), contains('maximize'));

    calls.clear();
    visible = false;
    await host.maximize();
    expect(calls.map((call) => call.method), isNot(contains('maximize')));
    visible = true;
    host.onWindowFocus();
    await drain();
    expect(calls.map((call) => call.method), contains('maximize'));
  });

  test('窗口工作区来自显示器可见区域，setBounds 传递目标边界', () async {
    final host = WindowManagerDesktopHost(onClose: () {}, onForeground: (_) {});
    expect(await host.displayWorkAreas(), [
      const Rect.fromLTWH(0, 0, 1920, 1080),
    ]);
    await host.setBounds(const Rect.fromLTWH(40, 50, 800, 600));
    final call = calls.lastWhere((call) => call.method == 'setBounds');
    expect((call.arguments as Map)['x'], 40.0);
    expect((call.arguments as Map)['y'], 50.0);
    expect((call.arguments as Map)['width'], 800.0);
    expect((call.arguments as Map)['height'], 600.0);
  });
}
