// 自定义壁纸：用户选的一张图片，铺在首页、对话和抽屉后面。文件在 App 私有目录 （`<support>/wallpaper/`），设置存在结构化存储的 `ui.wallpaper`（一条 JSON）。取景（缩放 + 位置）按屏幕比例存成相对值，换屏幕尺寸、横竖屏都还对得上；模糊一份，提亮（浅色）和压暗（深色）各一份。「自动保证文字清晰」可以关掉，关掉后画面完全按这三个值来。动图记下是动图，可以选择播放还是只用第一帧。 见 docs/openspec/changes/theme/design.md

import 'dart:convert';
import 'dart:ui';

import 'package:oasx/store/store.dart';
import 'package:oasx/themes/appearance_preferences.dart';
import 'package:oasx/themes/theme_assets.dart';

// The user's wallpaper and how it sits. 见 docs/openspec/changes/theme/design.md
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
    this.guard = true,
    this.animated = false,
    this.play = true,
    this.on = true,
  });

  // Files over this are refused (the system picker's budget, too). 见 docs/openspec/changes/theme/design.md
  static const maxBytes = 15 * 1024 * 1024;

  // The closest it zooms in: a fifth of the picture across the screen. 见 docs/openspec/changes/theme/design.md
  static const maxZoom = 5.0;

  static const defaultBlur = 0.3;
  static const defaultLighten = 0.2;
  static const defaultDim = 0.2;

  // The copy in the app's own storage. 见 docs/openspec/changes/theme/design.md
  final String path;

  // Pixel size of the picture (its first frame). 见 docs/openspec/changes/theme/design.md
  final int width;
  final int height;

  // The colour along the picture's edges (ARGB), read on import; drawn while it loads. 见 docs/openspec/changes/theme/design.md
  final int? edge;

  // 1: the picture just covers the screen; up to [maxZoom]. 见 docs/openspec/changes/theme/design.md
  final double zoom;

  // Where the screen sits in the picture, -1 (left / top edge) to 1, like an [Alignment]. 见 docs/openspec/changes/theme/design.md
  final double alignX;
  final double alignY;

  // 0–1: how soft the picture is ([WallpaperLook.blurSigma]). 见 docs/openspec/changes/theme/design.md
  final double blur;

  // 0–1: the page's own colour laid over the picture, in light mode ([lighten]) and in dark mode ([dim]). With [guard], text keeps its contrast whatever these say ([WallpaperLook]). 见 docs/openspec/changes/theme/design.md
  final double lighten;
  final double dim;

  // The picture is calmed wherever text would lose contrast, and faint text colours move for it. Off: [blur], [lighten] and [dim] are all that happens to it; at 0, the picture itself. 见 docs/openspec/changes/theme/design.md
  final bool guard;

  // More than one frame (a GIF, an animated WebP or PNG), as read on import. 见 docs/openspec/changes/theme/design.md
  final bool animated;

  // An [animated] picture plays; off, its first frame. 见 docs/openspec/changes/theme/design.md
  final bool play;

  // In use. Off: the default backdrop, with this one kept to switch back to. 见 docs/openspec/changes/theme/design.md
  final bool on;

  // [lighten] or [dim], for a page in [brightness]. 见 docs/openspec/changes/theme/design.md
  double toneFor(Brightness brightness) =>
      brightness == Brightness.dark ? dim : lighten;

  // The part of the picture (its pixels) a [screen]-shaped window shows. 见 docs/openspec/changes/theme/design.md
  Rect window(Size screen) =>
      windowIn(Size(width.toDouble(), height.toDouble()), screen);

  // The same window in a picture [picture] large (a downscaled decode of it). 见 docs/openspec/changes/theme/design.md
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
    bool? guard,
    bool? play,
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
    guard: guard ?? this.guard,
    animated: animated,
    play: play ?? this.play,
    on: on ?? this.on,
  );

  // [tone] as the value for [brightness]. 见 docs/openspec/changes/theme/design.md
  CustomWallpaper withTone(Brightness brightness, double tone) =>
      brightness == Brightness.dark
      ? copyWith(dim: tone)
      : copyWith(lighten: tone);

  // A new picture in place of this one: how it sits starts over, the look is kept. 见 docs/openspec/changes/theme/design.md
  CustomWallpaper replacedBy({
    required String path,
    required int width,
    required int height,
    int? edge,
    bool animated = false,
  }) => CustomWallpaper(
    path: path,
    width: width,
    height: height,
    edge: edge,
    blur: blur,
    lighten: lighten,
    dim: dim,
    guard: guard,
    animated: animated,
    play: play,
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
    'guard': guard,
    'animated': animated,
    'play': play,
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
      guard: raw['guard'] != false,
      animated: raw['animated'] == true,
      play: raw['play'] != false,
      on: raw['on'] != false,
    );
  }

  // The stored wallpaper (in use or not), or null (none, unreadable, or its file is gone). 见 docs/openspec/changes/theme/design.md
  static Future<CustomWallpaper?> load(StructuredStore store) async {
    final record = await store.read(AppearancePreferences.wallpaper);
    if (record == null) return null;
    // 存坏的记录当作没有壁纸；数据库本身的失败照常抛给调用方。 见 docs/openspec/changes/theme/design.md
    final Object? decoded;
    try {
      decoded = jsonDecode(record.valueJson);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final wallpaper = fromJson(decoded);
    if (wallpaper == null || !await themeAssetExists(wallpaper.path)) {
      return null;
    }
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
      other.guard == guard &&
      other.animated == animated &&
      other.play == play &&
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
    guard,
    animated,
    play,
    on,
  );
}
