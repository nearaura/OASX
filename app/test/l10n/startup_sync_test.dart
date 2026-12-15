import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/l10n/connection_probe.dart';
import 'package:oasx/l10n/l10n.dart';
import 'package:oasx/l10n/locale_provider.dart';
import 'package:oasx/l10n/oas_translation_source.dart';
import 'package:oasx/store/store.dart';
import 'package:riverpod/experimental/persist.dart';

import 'support/memory_blob_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late MemoryBlobStore blobs;

  Future<void> build({required bool hasCache, required bool reachable}) async {
    blobs = MemoryBlobStore();
    if (hasCache) {
      await blobs.writeAtomic(
        'i18n/zh-CN.json',
        Uint8List.fromList(utf8.encode(jsonEncode({'cachedKey': '缓存值'}))),
      );
      await blobs.writeAtomic(
        'i18n/en-US.json',
        Uint8List.fromList(utf8.encode(jsonEncode({'cachedKey': 'Cached'}))),
      );
    }
    container = ProviderContainer(
      overrides: [
        jsonSqlStorageProvider.overrideWithValue(
          Future.value(Storage<String, String>.inMemory()),
        ),
        blobStoreProvider.overrideWithValue(blobs),
        oasConnectionProbeProvider.overrideWithValue(
          FakeConnectionProbe(reachable: reachable),
        ),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(localeControllerProvider.notifier);
    controller.setLocale(const Locale('zh', 'CN'));
    await controller.loadFromDisk();
    await controller.syncFromOas();
  }

  test('有缓存且不可达：只用缓存，不拉 OAS', () async {
    await build(hasCache: true, reachable: false);
    expect('cachedKey'.tr(), '缓存值');
    expect('save'.tr(), 'save');
    expect(blobs.files.keys, contains('i18n/zh-CN.json'));
  });

  test('有缓存且可达：夹具异步数据合并内存并写回文件', () async {
    await build(hasCache: true, reachable: true);
    expect('cachedKey'.tr(), '缓存值');
    expect('save'.tr(), '保存');
    expect('save'.tr('dialog'), '确认保存');
    final cached = jsonDecode(
      utf8.decode(blobs.files['i18n/zh-CN.json']!),
    ) as Map<String, dynamic>;
    expect(cached['save'], '保存');
    expect(cached['dialog::save'], '确认保存');
  });

  test('无缓存且不可达：用基础表与 key 兜底，不写文件', () async {
    await build(hasCache: false, reachable: false);
    expect('stateWallpaper'.tr(), '壁纸取色');
    expect('missing_key'.tr(), 'missing_key');
    expect(blobs.files, isEmpty);
  });

  test('无缓存且可达：新 key 当场生效', () async {
    await build(hasCache: false, reachable: true);
    expect('save'.tr(), '保存');
    expect('save'.tr('dialog'), '确认保存');
    expect(
      blobs.files.keys,
      containsAll(['i18n/zh-CN.json', 'i18n/en-US.json']),
    );
  });

  test('门闩先读缓存再放行，网络订阅不阻塞', () async {
    blobs = MemoryBlobStore();
    await blobs.writeAtomic(
      'i18n/zh-CN.json',
      Uint8List.fromList(utf8.encode(jsonEncode({'cachedKey': '缓存值'}))),
    );
    container = ProviderContainer(
      overrides: [
        jsonSqlStorageProvider.overrideWithValue(
          Future.value(Storage<String, String>.inMemory()),
        ),
        blobStoreProvider.overrideWithValue(blobs),
        oasConnectionProbeProvider.overrideWithValue(
          FakeConnectionProbe(reachable: false),
        ),
        oasTranslationSourceProvider.overrideWithValue(
          FakeOasTranslationSource(delay: const Duration(seconds: 30)),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('zh', 'CN'));
    await container.read(l10nReadyProvider.future);
    expect('cachedKey'.tr(), '缓存值');
    expect('save'.tr(), 'save');
  });

  test('语言切换后门面立即读新语言，revision 变化', () async {
    await build(hasCache: false, reachable: false);
    final before = container.read(l10nRevisionProvider);
    container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en', 'US'));
    expect('stateWallpaper'.tr(), 'Wallpaper');
    expect(container.read(l10nRevisionProvider), greaterThan(before));
  });
}
