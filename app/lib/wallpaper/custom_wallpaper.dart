// 用户壁纸：一张静态图片，铺在除 root gate 外的所有页面后面。图片字节在 BlobStore 的 `wallpaper/` 下，取景与观感存在结构化存储的 `ui.wallpaper`（一条 JSON）。 取景（缩放 + 位置）按屏幕比例存成相对值，换屏幕尺寸、横竖屏都还对得上；模糊一份， 提亮（浅色）和压暗（深色）各一份。只支持静态图，导入时就把动图挡掉。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:convert';
import 'dart:ui';

import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';

// 用户壁纸，以及它怎么摆放。 见 docs/openspec/changes/add-wallpaper-background/design.md
class CustomWallpaper {
  const CustomWallpaper({
    required this.path,
    required this.width,
    required this.height,
    this.edge,
    this.zoom = 1,
    this.alignX = 0,
    this.alignY = 0,
    this.blur = defaultBlur,
    this.lighten = defaultLighten,
    this.dim = defaultDim,
    this.on = true,
  });

  // 图片在 BlobStore 里的目录。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const directory = 'wallpaper';

  // 超过这个大小就不收（和系统选择器的预算一致）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const maxBytes = 15 * 1024 * 1024;

  // 最多放大到五倍：屏幕上只看到图片的五分之一。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const maxZoom = 5.0;

  static const defaultBlur = 0.3;
  static const defaultLighten = 0.2;
  static const defaultDim = 0.2;

  // BlobStore 里的逻辑路径（`wallpaper/<文件名>`）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final String path;

  // 图片像素尺寸。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final int width;
  final int height;

  // 图片边缘的平均色（ARGB），导入时读一次，加载时先铺这个色。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final int? edge;

  // 1：图片刚好盖住屏幕；最大 [maxZoom]。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final double zoom;

  // 屏幕落在图片里的位置，-1（左 / 上边缘）到 1，和 [Alignment] 一致。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final double alignX;
  final double alignY;

  // 0–1：图片有多软。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final double blur;

  // 0–1：浅色模式下盖在图片上的页面色（[lighten]）与深色模式下的（[dim]）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final double lighten;
  final double dim;

  // 正在使用。关掉时回到主题渐变 / 主题包背景，但保留这张图以便再切回来。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final bool on;

  // [brightness] 下应该用的提亮 / 压暗值。 见 docs/openspec/changes/add-wallpaper-background/design.md
  double toneFor(Brightness brightness) =>
      brightness == Brightness.dark ? dim : lighten;

  // [screen] 形状的窗口能看到的图片区域（像素）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Rect window(Size screen) =>
      windowIn(Size(width.toDouble(), height.toDouble()), screen);

  // 同样的窗口，在 [picture] 大小的图片里（解码后的小图）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Rect windowIn(Size picture, Size screen) {
    if (picture.isEmpty || screen.isEmpty) return Offset.zero & picture;
    final cover =
        (picture.width / picture.height > screen.width / screen.height)
        ? Size(picture.height * screen.width / screen.height, picture.height)
        : Size(picture.width, picture.width * screen.height / screen.width);
    final z = zoom.clamp(1.0, maxZoom);
    final seen = Size(cover.width / z, cover.height / z);
    final spareX = picture.width - seen.width;
    final spareY = picture.height - seen.height;
    return Rect.fromLTWH(
      spareX / 2 * (1 + alignX.clamp(-1.0, 1.0)),
      spareY / 2 * (1 + alignY.clamp(-1.0, 1.0)),
      seen.width,
      seen.height,
    );
  }

  CustomWallpaper copyWith({
    double? zoom,
    double? alignX,
    double? alignY,
    double? blur,
    double? lighten,
    double? dim,
    bool? on,
  }) => CustomWallpaper(
    path: path,
    width: width,
    height: height,
    edge: edge,
    zoom: zoom ?? this.zoom,
    alignX: alignX ?? this.alignX,
    alignY: alignY ?? this.alignY,
    blur: blur ?? this.blur,
    lighten: lighten ?? this.lighten,
    dim: dim ?? this.dim,
    on: on ?? this.on,
  );

  // [tone] 作为 [brightness] 下的值。 见 docs/openspec/changes/add-wallpaper-background/design.md
  CustomWallpaper withTone(Brightness brightness, double tone) =>
      brightness == Brightness.dark
      ? copyWith(dim: tone)
      : copyWith(lighten: tone);

  // 换一张新图：取景从头开始，观感保留。 见 docs/openspec/changes/add-wallpaper-background/design.md
  CustomWallpaper replacedBy({
    required String path,
    required int width,
    required int height,
    int? edge,
  }) => CustomWallpaper(
    path: path,
    width: width,
    height: height,
    edge: edge,
    blur: blur,
    lighten: lighten,
    dim: dim,
  );

  Map<String, Object?> toJson() => {
    'path': path,
    'width': width,
    'height': height,
    'edge': ?edge,
    'zoom': zoom,
    'alignX': alignX,
    'alignY': alignY,
    'blur': blur,
    'lighten': lighten,
    'dim': dim,
    'on': on,
  };

  static CustomWallpaper? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final path = raw['path'];
    final width = raw['width'];
    final height = raw['height'];
    if (path is! String ||
        path.isEmpty ||
        width is! int ||
        height is! int ||
        width <= 0 ||
        height <= 0) {
      return null;
    }
    double unit(Object? v, double fallback, {double lo = 0, double hi = 1}) =>
        v is num && v.isFinite ? v.toDouble().clamp(lo, hi) : fallback;
    final edge = raw['edge'];
    return CustomWallpaper(
      path: path,
      width: width,
      height: height,
      edge: edge is int ? edge : null,
      zoom: unit(raw['zoom'], 1, lo: 1, hi: maxZoom),
      alignX: unit(raw['alignX'], 0, lo: -1),
      alignY: unit(raw['alignY'], 0, lo: -1),
      blur: unit(raw['blur'], defaultBlur),
      lighten: unit(raw['lighten'], defaultLighten),
      dim: unit(raw['dim'], defaultDim),
      on: raw['on'] != false,
    );
  }

  // 存着的壁纸（在用或不在用）；没有、读不出、文件已丢都返回 null。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static Future<CustomWallpaper?> load(
    StructuredStore store,
    BlobStore blobs,
  ) async {
    final record = await store.read(AppearancePreferences.wallpaper);
    if (record == null) return null;
    // 存坏的记录当作没有壁纸；数据库本身的失败照常抛给调用方。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final Object? decoded;
    try {
      decoded = jsonDecode(record.valueJson);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final wallpaper = fromJson(decoded);
    if (wallpaper == null) return null;
    final files = await blobs.list(directory);
    if (!files.any((entry) => entry.path == wallpaper.path)) return null;
    return wallpaper;
  }

  static Future<void> save(StructuredStore store, CustomWallpaper wallpaper) {
    return store.write(
      AppearancePreferences.wallpaper,
      jsonEncode(wallpaper.toJson()),
      domain: AppearancePreferences.domain,
      destroyKey: AppearancePreferences.version,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomWallpaper &&
      other.path == path &&
      other.width == width &&
      other.height == height &&
      other.edge == edge &&
      other.zoom == zoom &&
      other.alignX == alignX &&
      other.alignY == alignY &&
      other.blur == blur &&
      other.lighten == lighten &&
      other.dim == dim &&
      other.on == on;

  @override
  int get hashCode => Object.hash(
    path,
    width,
    height,
    edge,
    zoom,
    alignX,
    alignY,
    blur,
    lighten,
    dim,
    on,
  );
}
