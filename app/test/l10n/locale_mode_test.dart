import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/connection_probe.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/l10n/oas_translation_source.dart';
import 'package:oasx/l10n/translation_map.dart';
import 'package:oasx/state/locale_mode_state.dart';
import 'package:oasx/store/store.dart';
import 'package:riverpod/experimental/persist.dart';

import 'support/memory_blob_store.dart';

ProviderContainer buildContainer(Storage<String, String> storage) {
  return ProviderContainer(
    overrides: [
      jsonSqlStorageProvider.overrideWithValue(Future.value(storage)),
      blobStoreProvider.overrideWithValue(MemoryBlobStore()),
      oasConnectionProbeProvider.overrideWithValue(
        FakeConnectionProbe(reachable: false),
      ),
      oasTranslationSourceProvider.overrideWithValue(
        FakeOasTranslationSource(delay: const Duration(seconds: 30)),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer? container;

  setUp(() {
    L10nBinding.install(TranslationMap(), const Locale('zh', 'CN'));
  });

  tearDown(() {
    container?.dispose();
    container = null;
  });

  test('三选一映射到对应语言', () async {
    container = buildContainer(Storage<String, String>.inMemory());
    await container!.read(l10nReadyProvider.future);
    final controller = container!.read(localeControllerProvider.notifier);

    controller.applyMode(LocaleMode.chinese);
    expect('stateWallpaper'.tr(), '壁纸取色');

    controller.applyMode(LocaleMode.english);
    expect('stateWallpaper'.tr(), 'Wallpaper');
  });

  test('运行时切换偏好立即生效，无需重启', () async {
    container = buildContainer(Storage<String, String>.inMemory());
    await container!.read(l10nReadyProvider.future);
    container!.read(localeModeProvider.notifier).select(LocaleMode.english);
    await Future<void>.delayed(Duration.zero);

    expect('stateWallpaper'.tr(), 'Wallpaper');
  });

  test('偏好从 kv 恢复后首帧就是目标语言', () async {
    final storage = Storage<String, String>.inMemory();
    await storage.write(
      LocaleModeKeys.mode,
      'english',
      const StorageOptions(destroyKey: LocaleModeKeys.version),
    );
    container = buildContainer(storage);

    await container!.read(l10nReadyProvider.future);

    expect(container!.read(localeModeProvider), LocaleMode.english);
    expect('stateWallpaper'.tr(), 'Wallpaper');
  });

  test('门闩等偏好恢复完成才放行，不闪切语言', () async {
    final gate = Completer<PersistedData<String>?>();
    final storage = _GatedStorage(() => gate.future);
    container = buildContainer(storage);

    var ready = false;
    final pending = container!.read(l10nReadyProvider.future);
    unawaited(pending.then((_) => ready = true));
    await Future<void>.delayed(Duration.zero);

    expect(ready, isFalse, reason: '偏好没恢复前门闩不应放行');

    gate.complete(
      const PersistedData<String>(
        'english',
        destroyKey: LocaleModeKeys.version,
      ),
    );
    await pending;

    expect(ready, isTrue);
    expect('stateWallpaper'.tr(), 'Wallpaper');
  });

  test('非法偏好值回退到跟随系统', () async {
    final storage = Storage<String, String>.inMemory();
    await storage.write(
      LocaleModeKeys.mode,
      'klingon',
      const StorageOptions(destroyKey: LocaleModeKeys.version),
    );
    container = buildContainer(storage);

    await container!.read(l10nReadyProvider.future);

    expect(container!.read(localeModeProvider), LocaleMode.system);
  });
}

// 只把读包成可控的 future，写与删落内存，避免测试互相污染。 见 docs/openspec/changes/dynamic-l10n/design.md
final class _GatedStorage extends Storage<String, String> {
  _GatedStorage(this._gate);

  final Future<PersistedData<String>?> Function() _gate;
  final Map<String, PersistedData<String>> _data = {};

  @override
  void deleteOutOfDate() {}

  @override
  Future<PersistedData<String>?> read(String key) => _gate();

  @override
  FutureOr<void> write(String key, String value, StorageOptions options) {
    _data[key] = PersistedData<String>(value, destroyKey: options.destroyKey);
  }

  @override
  FutureOr<void> delete(String key) => _data.remove(key);
}
