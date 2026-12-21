import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/platform/desktop/desktop_host.dart';
import 'package:oasx/platform/desktop/window_bounds.dart';
import 'package:oasx/platform/desktop/window_memory.dart';

import '../support/memory_structured_store.dart';

final class _FakeHost implements DesktopHost {
  Rect? normalBounds;
  bool normalMaximized = false;
  List<Rect> workAreas = const [Rect.fromLTWH(0, 0, 1920, 1040)];
  final applied = <Rect>[];
  var maximizeCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setPreventClose(bool value) async {}

  @override
  Future<void> hide() async {}

  @override
  Future<void> show() async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> setBounds(Rect bounds) async => applied.add(bounds);

  @override
  Future<void> maximize() async => maximizeCalls++;

  @override
  Future<List<Rect>> displayWorkAreas() async => workAreas;

  @override
  Future<({Rect bounds, bool maximized})?> captureNormalBounds() async {
    final bounds = normalBounds;
    if (bounds == null) return null;
    return (bounds: bounds, maximized: normalMaximized);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.windows);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('WindowBounds', () {
    test('编解码往返，非法记录返回 null', () {
      const bounds = WindowBounds(x: 100, y: 80, width: 900, height: 650);
      final decoded = WindowBounds.decode(bounds.encode());

      expect(decoded, isNotNull);
      expect(decoded!.rect, bounds.rect);
      expect(decoded.maximized, isFalse);
      expect(WindowBounds.decode('not json'), isNull);
      expect(
        WindowBounds.decode(
          '{"version":2,"x":0,"y":0,"width":800,"height":600}',
        ),
        isNull,
      );
      expect(
        WindowBounds.decode(
          '{"version":1,"x":0,"y":0,"width":100,"height":600}',
        ),
        isNull,
      );
      expect(
        WindowBounds.decode(
          '{"version":1,"x":"0","y":0,"width":800,"height":600}',
        ),
        isNull,
      );
    });

    test('有效边界保持不变', () {
      const saved = WindowBounds(x: 100, y: 80, width: 900, height: 650);
      final fitted = fitWindowBounds(saved, const [
        Rect.fromLTWH(0, 0, 1920, 1040),
      ]);

      expect(fitted!.rect, saved.rect);
    });

    test('落在已移除显示器的窗口被移入最近的可见工作区', () {
      const saved = WindowBounds(x: 2200, y: 100, width: 800, height: 600);
      final fitted = fitWindowBounds(saved, const [
        Rect.fromLTWH(0, 0, 1920, 1040),
      ]);
      final rect = fitted!.rect;

      expect(rect.left, 1120);
      expect(rect.top, 100);
      expect(rect.width, 800);
      expect(rect.height, 600);
    });

    test('比工作区大的窗口收缩到工作区大小', () {
      const saved = WindowBounds(x: 0, y: 0, width: 3000, height: 2000);
      final fitted = fitWindowBounds(saved, const [
        Rect.fromLTWH(0, 0, 1920, 1040),
      ]);

      expect(fitted!.rect, const Rect.fromLTWH(0, 0, 1920, 1040));
    });

    test('多显示器按重叠面积最大的工作区校正', () {
      const saved = WindowBounds(x: 1700, y: 100, width: 800, height: 600);
      final fitted = fitWindowBounds(saved, const [
        Rect.fromLTWH(0, 0, 1920, 1040),
        Rect.fromLTWH(1920, 0, 1920, 1040),
      ]);

      expect(fitted!.rect, const Rect.fromLTWH(1920, 100, 800, 600));
    });

    test('最大化状态随记录保留，旧记录缺字段默认为非最大化', () {
      const bounds = WindowBounds(
        x: 100,
        y: 80,
        width: 900,
        height: 650,
        maximized: true,
      );
      expect(WindowBounds.decode(bounds.encode())!.maximized, isTrue);
      final legacy = WindowBounds.decode(
        '{"version":1,"x":100,"y":80,"width":900,"height":650}',
      );
      expect(legacy!.maximized, isFalse);
    });

    test('尺寸无效时不恢复', () {
      const saved = WindowBounds(x: 100, y: 80, width: 100, height: 650);

      expect(
        fitWindowBounds(saved, const [Rect.fromLTWH(0, 0, 1920, 1040)]),
        isNull,
      );
    });
  });

  group('窗口记录读写', () {
    test('恢复有效记录并应用校验后的边界', () async {
      const saved = WindowBounds(x: 100, y: 80, width: 900, height: 650);
      final store = MemoryStructuredStore();
      await store.write(
        windowBoundsKey,
        saved.encode(),
        domain: windowBoundsDomain,
      );
      final host = _FakeHost();

      await restoreSavedWindowBounds(host: host, store: store);

      expect(host.applied, [saved.rect]);
    });

    test('有效记录恢复边界，最大化记录随后最大化', () async {
      const saved = WindowBounds(
        x: 100,
        y: 80,
        width: 900,
        height: 650,
        maximized: true,
      );
      final store = MemoryStructuredStore();
      await store.write(
        windowBoundsKey,
        saved.encode(),
        domain: windowBoundsDomain,
      );
      final host = _FakeHost();

      await restoreSavedWindowBounds(host: host, store: store);

      expect(host.applied, [saved.rect]);
      expect(host.maximizeCalls, 1);
    });

    test('没有记录或记录损坏时保持默认窗口', () async {
      final store = MemoryStructuredStore();
      final host = _FakeHost();

      await restoreSavedWindowBounds(host: host, store: store);
      expect(host.applied, isEmpty);

      await store.write(
        windowBoundsKey,
        '{"version":1}',
        domain: windowBoundsDomain,
      );
      await expectLater(
        restoreSavedWindowBounds(host: host, store: store),
        throwsA(isA<FormatException>()),
      );
      expect(host.applied, isEmpty);
    });

    test('非 Windows 平台不读取也不应用记录', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      const saved = WindowBounds(x: 100, y: 80, width: 900, height: 650);
      final store = MemoryStructuredStore();
      await store.write(
        windowBoundsKey,
        saved.encode(),
        domain: windowBoundsDomain,
      );
      final host = _FakeHost();

      await restoreSavedWindowBounds(host: host, store: store);

      expect(host.applied, isEmpty);
    });

    test('退出保存普通边界与最大化状态到 kv 表', () async {
      final store = MemoryStructuredStore();
      final host = _FakeHost()
        ..normalBounds = const Rect.fromLTWH(120, 80, 1000, 700)
        ..normalMaximized = true;

      await saveCurrentWindowBounds(host: host, store: store);

      final record = await store.read(windowBoundsKey);
      expect(record, isNotNull);
      expect(record!.domain, windowBoundsDomain);
      final saved = WindowBounds.decode(record.valueJson);
      expect(saved!.rect, const Rect.fromLTWH(120, 80, 1000, 700));
      expect(saved.maximized, isTrue);
    });

    test('拿不到普通边界时不覆盖旧记录', () async {
      final store = MemoryStructuredStore();
      const old = WindowBounds(x: 100, y: 80, width: 900, height: 650);
      await store.write(
        windowBoundsKey,
        old.encode(),
        domain: windowBoundsDomain,
      );
      final host = _FakeHost();

      await saveCurrentWindowBounds(host: host, store: store);

      final record = await store.read(windowBoundsKey);
      expect(WindowBounds.decode(record!.valueJson)!.rect, old.rect);
    });
  });
}
