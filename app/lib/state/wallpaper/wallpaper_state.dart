// 用户壁纸的状态：读 / 存 `ui.wallpaper`，换图、开关、取景、模糊、提亮 / 压暗。 图片字节只走 BlobStore（`wallpaper/`），这里不碰渲染；烘图和画背景在 `ui/common/wallpaper/wallpaper_providers.dart` 与 `wallpaper_backdrop.dart`。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:ui' show Brightness;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
import 'package:oasx/wallpaper/wallpaper_import.dart';

// 存着的壁纸；null 表示没有（或文件已经丢了）。 见 docs/openspec/changes/add-wallpaper-background/design.md
class CustomWallpaperController extends AsyncNotifier<CustomWallpaper?> {
  @override
  Future<CustomWallpaper?> build() async {
    final store = await ref.watch(storageReadyProvider.future);
    return CustomWallpaper.load(store, ref.watch(blobStoreProvider));
  }

  // 从系统选择器换一张图；取消时什么也不做。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<WallpaperImportProblem?> choose() async =>
      _install(await importWallpaper(ref.read(blobStoreProvider)));

  // 首次点选「自定义」时选用随包默认图；之后按普通自定义壁纸处理。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<WallpaperImportProblem?> useDefault() async =>
      _install(await importDefaultWallpaper(ref.read(blobStoreProvider)));

  Future<WallpaperImportProblem?> _install(WallpaperImportResult result) async {
    final previous = state.value;
    final picked = result.wallpaper;
    if (picked == null) return result.problem;

    final next = previous == null
        ? picked
        : previous.replacedBy(
            path: picked.path,
            width: picked.width,
            height: picked.height,
            edge: picked.edge,
          );
    state = AsyncData(next);
    try {
      await _save(next);
    } on Object {
      state = AsyncData(previous);
      await deleteWallpaper(ref.read(blobStoreProvider), next.path);
      rethrow;
    }
    if (previous != null && previous.path != next.path) {
      await deleteWallpaper(ref.read(blobStoreProvider), previous.path);
    }
    return null;
  }

  // 用 / 不用这张壁纸（不用时保留文件）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<void> use(bool on) async {
    final wallpaper = state.value;
    if (wallpaper == null || wallpaper.on == on) return;
    await _update(wallpaper.copyWith(on: on));
  }

  Future<void> frame({
    required double zoom,
    required double alignX,
    required double alignY,
  }) async {
    final wallpaper = state.value;
    if (wallpaper == null) return;
    await _update(
      wallpaper.copyWith(zoom: zoom, alignX: alignX, alignY: alignY),
    );
  }

  Future<void> setBlur(double blur) async {
    final wallpaper = state.value;
    if (wallpaper == null || wallpaper.blur == blur) return;
    await _update(wallpaper.copyWith(blur: blur));
  }

  Future<void> setTone(Brightness brightness, double tone) async {
    final wallpaper = state.value;
    if (wallpaper == null) return;
    await _update(wallpaper.withTone(brightness, tone));
  }

  Future<void> _update(CustomWallpaper next) async {
    final previous = state.value;
    state = AsyncData(next);
    try {
      await _save(next);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> _save(CustomWallpaper wallpaper) async {
    final store = await ref.read(storageReadyProvider.future);
    await CustomWallpaper.save(store, wallpaper);
  }
}

final customWallpaperProvider =
    AsyncNotifierProvider<CustomWallpaperController, CustomWallpaper?>(
      CustomWallpaperController.new,
    );
