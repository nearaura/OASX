import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/state/wallpaper/wallpaper_state.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
import 'package:oasx/wallpaper/default_wallpaper.dart';
import 'package:oasx/wallpaper/wallpaper_import.dart';

import '../l10n/support/memory_blob_store.dart';
import '../store/support/storage_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('随包默认图资源可解码，尺寸与取景一致', () async {
    final data = await rootBundle.load(defaultWallpaperAsset);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    addTearDown(codec.dispose);
    final frame = await codec.getNextFrame();
    addTearDown(frame.image.dispose);

    expect(frame.image.width, defaultWallpaper.width);
    expect(frame.image.height, defaultWallpaper.height);
  });

  test('随包默认图按普通导入写进 wallpaper/', () async {
    final blobs = MemoryBlobStore();
    final result = await importDefaultWallpaper(blobs);

    expect(result.problem, isNull);
    final wall = result.wallpaper!;
    expect(wall.path, startsWith('${CustomWallpaper.directory}/'));
    expect(blobs.files[wall.path], isNotNull);
    expect(wall.width, defaultWallpaper.width);
    expect(wall.height, defaultWallpaper.height);
    expect(wall.blur, defaultWallpaper.blur);
    expect(wall.lighten, defaultWallpaper.lighten);
    expect(wall.dim, defaultWallpaper.dim);
    expect(wall.on, isTrue);
  });

  test('首次自定义启用随包默认图并落一条普通记录', () async {
    final container = ProviderContainer(overrides: storageOverrides());
    addTearDown(container.dispose);
    await container.read(storageReadyProvider.future);
    final controller = container.read(customWallpaperProvider.notifier);

    expect(await controller.useDefault(), isNull);

    final wall = container.read(customWallpaperProvider).value!;
    expect(wall.path, startsWith('${CustomWallpaper.directory}/'));
    expect(wall.on, isTrue);
    expect(wall.width, defaultWallpaper.width);
    expect(wall.height, defaultWallpaper.height);
    final blobs = container.read(blobStoreProvider);
    expect(await blobs.read(wall.path), isNotEmpty);
    expect(
      (await CustomWallpaper.load(
        await container.read(storageReadyProvider.future),
        blobs,
      )),
      wall,
    );
  });
}
