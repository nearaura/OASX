// 壁纸导入：系统选择器 → 只认静态 PNG / JPEG / WebP → 读尺寸与边缘色 → 写进 BlobStore。 动图（GIF、动态 WebP / PNG）一律不收：壁纸是烘一张静态位图铺在玻璃后面，动图既没有 播放通路，也会让玻璃库每帧重新采样。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:oasx/store/store.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';
import 'package:oasx/wallpaper/default_wallpaper.dart';

// 导入没成的原因，界面据此给一句话。 见 docs/openspec/changes/add-wallpaper-background/design.md
enum WallpaperImportProblem {
  cancelled,
  unavailable,
  tooLarge,
  unsupported,
  unreadable,
}

// 导入结果：[wallpaper] 与 [problem] 只会有一个非空。 见 docs/openspec/changes/add-wallpaper-background/design.md
typedef WallpaperImportResult = ({
  CustomWallpaper? wallpaper,
  WallpaperImportProblem? problem,
});

// 让用户挑一张图，验证后写进 [blobs] 的 `wallpaper/`。 见 docs/openspec/changes/add-wallpaper-background/design.md
Future<WallpaperImportResult> importWallpaper(BlobStore blobs) async {
  final List<PlatformFile> picked;
  try {
    picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
  } on Object catch (error) {
    debugPrint('wallpaper: picker unavailable: $error');
    return (wallpaper: null, problem: WallpaperImportProblem.unavailable);
  }
  if (picked.isEmpty) {
    return (wallpaper: null, problem: WallpaperImportProblem.cancelled);
  }
  final file = picked.first;

  final int? length;
  try {
    length = await file.length();
  } on Object {
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  if (length != null && length > CustomWallpaper.maxBytes) {
    return (wallpaper: null, problem: WallpaperImportProblem.tooLarge);
  }

  final Uint8List bytes;
  try {
    bytes = await file.readAsBytes();
  } on Object {
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  if (bytes.length > CustomWallpaper.maxBytes) {
    return (wallpaper: null, problem: WallpaperImportProblem.tooLarge);
  }
  final format = _sniff(bytes);
  if (format == null) {
    return (wallpaper: null, problem: WallpaperImportProblem.unsupported);
  }

  final look = await _look(bytes);
  if (look == null) {
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  if (look.frames > 1) {
    return (wallpaper: null, problem: WallpaperImportProblem.unsupported);
  }

  final path =
      '${CustomWallpaper.directory}/wallpaper-'
      '${DateTime.now().microsecondsSinceEpoch}.${format.extension}';
  try {
    await blobs.writeAtomic(path, bytes);
  } on Object catch (error) {
    debugPrint('wallpaper: write failed: $error');
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  return (
    wallpaper: CustomWallpaper(
      path: path,
      width: look.width,
      height: look.height,
      edge: look.edge,
    ),
    problem: null,
  );
}

// 随包默认图按普通导入写进 [blobs] 的 `wallpaper/`；之后就是一条常规自定义壁纸。 见 docs/openspec/changes/add-wallpaper-background/design.md
Future<WallpaperImportResult> importDefaultWallpaper(BlobStore blobs) async {
  final Uint8List bytes;
  try {
    final data = await rootBundle.load(defaultWallpaperAsset);
    bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } on Object catch (error) {
    debugPrint('wallpaper: default asset unreadable: $error');
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  final format = _sniff(bytes);
  if (format == null) {
    return (wallpaper: null, problem: WallpaperImportProblem.unsupported);
  }
  final look = await _look(bytes);
  if (look == null || look.frames > 1) {
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  final path =
      '${CustomWallpaper.directory}/wallpaper-'
      '${DateTime.now().microsecondsSinceEpoch}.${format.extension}';
  try {
    await blobs.writeAtomic(path, bytes);
  } on Object catch (error) {
    debugPrint('wallpaper: write failed: $error');
    return (wallpaper: null, problem: WallpaperImportProblem.unreadable);
  }
  return (
    wallpaper: CustomWallpaper(
      path: path,
      width: look.width,
      height: look.height,
      edge: look.edge,
      blur: defaultWallpaper.blur,
      lighten: defaultWallpaper.lighten,
      dim: defaultWallpaper.dim,
    ),
    problem: null,
  );
}

// 删掉一张不再用的壁纸；文件已经不在也算成功。 见 docs/openspec/changes/add-wallpaper-background/design.md
Future<void> deleteWallpaper(BlobStore blobs, String path) async {
  try {
    await blobs.delete(path);
  } on Object catch (error) {
    debugPrint('wallpaper: delete failed: $error');
  }
}

enum _Format {
  png('png'),
  jpeg('jpg'),
  webp('webp');

  const _Format(this.extension);

  final String extension;
}

// 按文件头认格式；GIF 明确拒绝，扩展名不作数。 见 docs/openspec/changes/add-wallpaper-background/design.md
_Format? _sniff(Uint8List bytes) {
  bool at(int i, List<int> magic) {
    if (bytes.length < i + magic.length) return false;
    for (var j = 0; j < magic.length; j++) {
      if (bytes[i + j] != magic[j]) return false;
    }
    return true;
  }

  if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return _Format.png;
  if (at(0, const [0xFF, 0xD8, 0xFF])) return _Format.jpeg;
  if (at(0, const [0x52, 0x49, 0x46, 0x46]) &&
      at(8, const [0x57, 0x45, 0x42, 0x50])) {
    return _Format.webp;
  }
  return null;
}

// 导入时读一次：尺寸、帧数和边缘平均色。 见 docs/openspec/changes/add-wallpaper-background/design.md
class _Look {
  const _Look({
    required this.width,
    required this.height,
    required this.frames,
    this.edge,
  });

  final int width;
  final int height;
  final int frames;
  final int? edge;
}

Future<_Look?> _look(Uint8List bytes) async {
  ui.Codec? codec;
  ui.Image? image;
  var width = 0;
  var height = 0;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        width = w;
        height = h;
        final scale = math.min(1.0, 64 / math.max(w, h));
        return ui.TargetImageSize(
          width: math.max(1, (w * scale).round()),
          height: math.max(1, (h * scale).round()),
        );
      },
    );
    if (width <= 0 || height <= 0 || width > 16384 || height > 16384) {
      return null;
    }
    final frames = codec.frameCount;
    image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) return null;
    final edge = _edgeColour(
      data.buffer.asUint8List(),
      image.width,
      image.height,
    );
    return _Look(width: width, height: height, frames: frames, edge: edge);
  } on Object catch (error) {
    debugPrint('wallpaper: unreadable: $error');
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}

// 最外一圈像素的平均色（ARGB）；外圈大多透明时返回 null。 见 docs/openspec/changes/add-wallpaper-background/design.md
int? _edgeColour(Uint8List rgba, int w, int h) {
  var r = 0, g = 0, b = 0, n = 0, all = 0;
  void take(int x, int y) {
    final i = (y * w + x) * 4;
    all++;
    if (rgba[i + 3] < 230) return;
    r += rgba[i];
    g += rgba[i + 1];
    b += rgba[i + 2];
    n++;
  }

  for (var x = 0; x < w; x++) {
    take(x, 0);
    if (h > 1) take(x, h - 1);
  }
  for (var y = 1; y < h - 1; y++) {
    take(0, y);
    if (w > 1) take(w - 1, y);
  }
  if (all == 0 || n < all * 0.6) return null;
  return 0xFF000000 | ((r ~/ n) << 16) | ((g ~/ n) << 8) | (b ~/ n);
}
