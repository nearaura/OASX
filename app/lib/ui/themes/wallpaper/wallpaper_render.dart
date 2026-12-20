// 壁纸烘焙：解码一次（按屏幕需要的尺寸）→ 取景、模糊画进一张位图 → 叠上页面色的提亮 / 压暗，得到最终一张图。 每帧只画这一张图：没有实时 BackdropFilter，也不再解码。玻璃库只对背景做一次采样， 背景本身是静态的，滚动、开合弹层都不会让它重新渲染。越模糊烘得越小（模糊本来就不需要 细节），最高每 dp 两个像素，再按模糊程度往下减。 见 docs/openspec/changes/add-wallpaper-background/design.md

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'package:oasx/ui/themes/wallpaper/wallpaper_look.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';

// 读一个 BlobStore 路径的字节。 见 docs/openspec/changes/add-wallpaper-background/design.md
typedef WallpaperBytes = Future<Uint8List> Function(String path);

// 一屏、一种模式：壁纸为它烘焙。 见 docs/openspec/changes/add-wallpaper-background/design.md
@immutable
class WallpaperFrame {
  const WallpaperFrame({
    required this.size,
    required this.pixelRatio,
    required this.look,
  });

  // 屏幕，单位 dp。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final Size size;
  final double pixelRatio;
  final WallpaperLook look;

  @override
  bool operator ==(Object other) =>
      other is WallpaperFrame &&
      other.size == size &&
      other.pixelRatio == pixelRatio &&
      other.look == look;

  @override
  int get hashCode => Object.hash(size, pixelRatio, look);
}

// 一次烘焙的数字。 见 docs/openspec/changes/add-wallpaper-background/design.md
abstract final class WallpaperBake {
  // 滑块最软时的模糊（σ，dp）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const maxSigma = 36.0;

  // 每 dp 最多几个像素。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const maxDensity = 2.0;

  // 滑块拉满时盖在图片上的页面色最多多少。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const maxTone = 0.8;

  // 图片解码后长边不超过这个值。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static const decodeSide = 4096;

  // 模糊设置对应的 σ（dp）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static double sigmaFor(double blur) => blur.clamp(0.0, 1.0) * maxSigma;

  // 模糊设置对应的 σ（dp）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static double sigmaOf(CustomWallpaper w) => sigmaFor(w.blur);

  // [frame] 在模糊 [sigma] 下每 dp 几个像素。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static double densityFor(WallpaperFrame frame, double sigma) {
    final k = math.min(frame.pixelRatio, maxDensity);
    return densityAt(k, sigma);
  }

  // [k] 像素每 dp；模糊超过 σ 6 后图片不再需要那么多细节，烘小一点，最低 0.75。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static double densityAt(double k, double sigma) =>
      sigma <= 6 ? k : math.min(k, math.max(0.75, k * 6 / sigma));
}

// 一次只烘一张，缓存上一张解码结果给下一次用。 见 docs/openspec/changes/add-wallpaper-background/design.md
class WallpaperRenderer {
  WallpaperRenderer(this.read);

  // 从 BlobStore 读图片字节。 见 docs/openspec/changes/add-wallpaper-background/design.md
  final WallpaperBytes read;

  _Decoded? _source;
  Future<void> _queue = Future<void>.value();

  // 解码次数与烘焙次数（测试用）。 见 docs/openspec/changes/add-wallpaper-background/design.md
  @visibleForTesting
  int decodes = 0;
  @visibleForTesting
  int bakes = 0;

  // [wallpaper] 按 [frame] 烘一张图（[density] 为每 dp 像素，缺省按屏幕密度与模糊算）； 读不出图片时返回 null。调用方拥有返回的图片。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<ui.Image?> bake(
    CustomWallpaper wallpaper,
    WallpaperFrame frame, {
    double? density,
  }) {
    bakes++;
    final done = Completer<ui.Image?>();
    _queue = _queue.then((_) async {
      try {
        done.complete(await _bake(wallpaper, frame, density));
      } on Object catch (error) {
        debugPrint('wallpaper: bake failed: $error');
        done.complete(null);
      }
    });
    return done.future;
  }

  // 丢掉缓存的解码图片。 见 docs/openspec/changes/add-wallpaper-background/design.md
  void release() {
    _source?.image.dispose();
    _source = null;
  }

  Future<ui.Image?> _bake(
    CustomWallpaper w,
    WallpaperFrame frame,
    double? density,
  ) async {
    if (frame.size.isEmpty) return null;
    final sigma = WallpaperBake.sigmaOf(w);
    final k = density ?? WallpaperBake.densityFor(frame, sigma);
    final outW = math.max(1, (frame.size.width * k).round());
    final outH = math.max(1, (frame.size.height * k).round());
    final source = await _decode(w, frame, outW);
    if (source == null) return null;
    final tone =
        w.toneFor(frame.look.brightness).clamp(0.0, 1.0) *
        WallpaperBake.maxTone;
    return _soften(source, w, frame, outW, outH, sigma * k, tone: tone);
  }

  // 图片的第一帧，只解码到屏幕需要的宽度。 见 docs/openspec/changes/add-wallpaper-background/design.md
  Future<ui.Image?> _decode(
    CustomWallpaper w,
    WallpaperFrame frame,
    int outW,
  ) async {
    int target(int iw, int ih) {
      final window = w.windowIn(Size(iw.toDouble(), ih.toDouble()), frame.size);
      final scale = math.min(
        1.0,
        math.min(
          outW / window.width,
          WallpaperBake.decodeSide / math.max(iw, ih),
        ),
      );
      return math.max(1, (iw * scale).round());
    }

    final cached = _source;
    if (cached != null && cached.path == w.path) {
      if (cached.image.width + 1 >=
          target(cached.intrinsicWidth, cached.intrinsicHeight)) {
        return cached.image;
      }
    }
    ui.Codec? codec;
    try {
      final bytes = await read(w.path);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      var iw = 0, ih = 0;
      codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          iw = width;
          ih = height;
          final tw = target(width, height);
          return ui.TargetImageSize(
            width: tw,
            height: math.max(1, (height * tw / width).round()),
          );
        },
      );
      final image = (await codec.getNextFrame()).image;
      decodes++;
      release();
      _source = _Decoded(w.path, image, iw, ih);
      return image;
    } on Object catch (error) {
      debugPrint('wallpaper: unreadable: $error');
      return null;
    } finally {
      codec?.dispose();
    }
  }

  // [source] 里屏幕的那一块，模糊到 [sigmaPx]，铺在页面自己的渐变上（半透明图能看见页面 而不是黑色），再均匀盖上 [tone] 的页面色。 见 docs/openspec/changes/add-wallpaper-background/design.md
  static Future<ui.Image> _soften(
    ui.Image source,
    CustomWallpaper w,
    WallpaperFrame frame,
    int outW,
    int outH,
    double sigmaPx, {
    double tone = 0,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final out = Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble());
    canvas.drawRect(out, Paint()..shader = _veilShader(frame.look, out));
    final bounds = Rect.fromLTWH(
      0,
      0,
      source.width.toDouble(),
      source.height.toDouble(),
    );
    final window = w.windowIn(bounds.size, frame.size);
    final scale = outW / window.width;
    // 屏幕边缘之外，模糊取图片自己的像素，那里还有更多图。 见 docs/openspec/changes/add-wallpaper-background/design.md
    final src = sigmaPx > 0
        ? window.inflate(3 * sigmaPx / scale).intersect(bounds)
        : window;
    final dst = Rect.fromLTRB(
      (src.left - window.left) * scale,
      (src.top - window.top) * scale,
      (src.right - window.left) * scale,
      (src.bottom - window.top) * scale,
    );
    final paint = Paint()..filterQuality = FilterQuality.high;
    if (sigmaPx > 0) {
      paint.imageFilter = ui.ImageFilter.blur(sigmaX: sigmaPx, sigmaY: sigmaPx);
    }
    canvas.drawImageRect(source, src, dst, paint);
    if (tone > 0) {
      canvas.drawRect(
        out,
        Paint()
          ..shader = _veilShader(frame.look, out)
          ..color = Color.fromRGBO(0, 0, 0, tone),
      );
    }
    final recording = recorder.endRecording();
    try {
      return await recording.toImage(outW, outH);
    } finally {
      recording.dispose();
    }
  }

  static Shader _veilShader(WallpaperLook look, Rect out) => ui.Gradient.linear(
    out.topLeft,
    out.bottomLeft,
    [look.veilTop, look.veilBottom],
  );
}

class _Decoded {
  _Decoded(this.path, this.image, this.intrinsicWidth, this.intrinsicHeight);

  final String path;
  final ui.Image image;
  final int intrinsicWidth;
  final int intrinsicHeight;
}
