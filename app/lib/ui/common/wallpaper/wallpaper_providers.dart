import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';

/// 壁纸烘焙器：从 BlobStore 读字节，一次只烘一张。
final wallpaperRendererProvider = Provider<WallpaperRenderer>((ref) {
  final blobs = ref.watch(blobStoreProvider);
  final renderer = WallpaperRenderer(blobs.read);
  ref.onDispose(renderer.release);
  return renderer;
});
