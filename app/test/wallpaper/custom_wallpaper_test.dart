import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/store/store.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_look.dart';
import 'package:oasx/ui/themes/wallpaper/wallpaper_render.dart';
import 'package:oasx/wallpaper/custom_wallpaper.dart';

import '../ui/skeleton/gate_test_support.dart';

void main() {
  test('JSON 往返保留取景与观感，坏记录给 null', () {
    const wallpaper = CustomWallpaper(
      path: 'wallpaper/a.png',
      width: 3000,
      height: 2000,
      edge: 0xFF102030,
      zoom: 2.5,
      alignX: -0.4,
      alignY: 0.7,
      blur: 0.6,
      lighten: 0.4,
      dim: 0.8,
      on: false,
    );
    expect(CustomWallpaper.fromJson(wallpaper.toJson()), wallpaper);
    expect(CustomWallpaper.fromJson(null), isNull);
    expect(
      CustomWallpaper.fromJson({'path': 'wallpaper/a.png', 'width': 0}),
      isNull,
    );
  });

  test('旧记录缺省观感时用默认值，越界的取景被夹住', () {
    final wall = CustomWallpaper.fromJson({
      'path': 'wallpaper/a.jpg',
      'width': 100,
      'height': 200,
      'zoom': 99,
      'alignX': -8,
      'guard': true,
      'animated': true,
      'play': false,
    });
    expect(wall?.zoom, CustomWallpaper.maxZoom);
    expect(wall?.alignX, -1);
    expect(wall?.alignY, 0);
    expect(wall?.blur, CustomWallpaper.defaultBlur);
    expect(wall?.on, isTrue);
  });

  test('取景是图片里的一块，缩放越大看到的越少', () {
    const wall = CustomWallpaper(
      path: 'wallpaper/a.png',
      width: 2000,
      height: 1000,
      zoom: 2,
      alignX: 1,
      alignY: 0,
    );
    final window = wall.window(const Size(1000, 1000));
    expect(window.width, 500);
    expect(window.height, 500);
    expect(window.left, 1500);
    expect(window.top, 250);
  });

  test('存着的记录在 Blob 丢了以后算没有壁纸', () async {
    final store = GateTestStore();
    final blobs = _Blobs();
    const wall = CustomWallpaper(
      path: 'wallpaper/a.png',
      width: 20,
      height: 10,
    );
    await CustomWallpaper.save(store, wall);
    expect(await CustomWallpaper.load(store, blobs), isNull);
    blobs.files['wallpaper/a.png'] = Uint8List(1);
    expect(await CustomWallpaper.load(store, blobs), wall);
  });

  test('模糊越软烘得越小，最多每 dp 两个像素', () {
    expect(WallpaperBake.sigmaFor(0), 0);
    expect(WallpaperBake.sigmaFor(2), WallpaperBake.maxSigma);
    expect(WallpaperBake.densityAt(3, 0), 3);
    expect(WallpaperBake.densityAt(2, 12), 1);
    expect(WallpaperBake.densityAt(1, 36), 0.75);
  });

  test('模糊值会把壁纸的硬边抹开', () async {
    final bytes = await _stripePng();
    final renderer = WallpaperRenderer((path) async => bytes);
    const look = WallpaperLook(
      brightness: Brightness.light,
      veilTop: Color(0xFFF0F4FD),
      veilBottom: Color(0xFFE3EBFA),
    );
    const frame = WallpaperFrame(size: Size(64, 64), pixelRatio: 1, look: look);

    Future<Image> bake(double blur) async {
      final image = await renderer.bake(
        CustomWallpaper(
          path: 'wallpaper/stripe.png',
          width: 64,
          height: 64,
          blur: blur,
          lighten: 0,
        ),
        frame,
      );
      expect(image, isNotNull);
      return image!;
    }

    final sharp = await bake(0);
    final soft = await bake(1);
    final sharpContrast = await _edgeContrast(sharp);
    final softContrast = await _edgeContrast(soft);
    sharp.dispose();
    soft.dispose();

    expect(sharpContrast, greaterThan(40));
    expect(softContrast, lessThan(sharpContrast * 0.5));
  });

  test('全透明壁纸开启模糊时也能烘出图片', () async {
    final image = await createTestImage(width: 16, height: 16);
    final png = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    expect(png, isNotNull);
    final renderer = WallpaperRenderer(
      (path) async => png!.buffer.asUint8List(),
    );
    const look = WallpaperLook(
      brightness: Brightness.light,
      veilTop: Color(0xFFF0F4FD),
      veilBottom: Color(0xFFE3EBFA),
    );

    final baked = await renderer.bake(
      const CustomWallpaper(
        path: 'wallpaper/transparent.png',
        width: 16,
        height: 16,
        blur: 1,
      ),
      const WallpaperFrame(size: Size(16, 16), pixelRatio: 1, look: look),
    );

    expect(baked, isNotNull);
    baked!.dispose();
  });
}

Future<Uint8List> _stripePng() async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 32, 64),
    Paint()..color = const Color(0xFF000000),
  );
  canvas.drawRect(
    const Rect.fromLTWH(32, 0, 32, 64),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(64, 64);
  picture.dispose();
  final data = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

Future<double> _edgeContrast(Image image) async {
  final data = await image.toByteData(format: ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  int luminance(int x, int y) {
    final i = (y * image.width + x) * 4;
    return (0.2126 * bytes[i] + 0.7152 * bytes[i + 1] + 0.0722 * bytes[i + 2])
        .round();
  }

  final left = luminance((image.width * 0.35).floor(), image.height ~/ 2);
  final right = luminance((image.width * 0.65).floor(), image.height ~/ 2);
  return (left - right).abs().toDouble();
}

final class _Blobs implements BlobStore {
  final files = <String, Uint8List>{};

  @override
  Future<List<BlobEntry>> list(String dir) async => [
    for (final entry in files.entries)
      if (entry.key.startsWith('$dir/'))
        BlobEntry(path: entry.key, size: entry.value.length),
  ];

  @override
  Future<Uint8List> read(String path) async {
    final bytes = files[path];
    if (bytes == null) throw BlobMissing(path);
    return bytes;
  }

  @override
  Future<void> writeAtomic(String path, Uint8List bytes) async {
    files[path] = Uint8List.fromList(bytes);
  }

  @override
  Future<void> writeFolder(String dir, Map<String, Uint8List> files) async {
    final prefix = '$dir/';
    this.files.removeWhere((key, _) => key.startsWith(prefix));
    for (final entry in files.entries) {
      this.files['$prefix${entry.key}'] = Uint8List.fromList(entry.value);
    }
  }

  @override
  Future<void> delete(String path) async => files.remove(path);

  @override
  Future<({int used, int? quota})> usage() async => (
    used: files.values.fold(0, (sum, bytes) => sum + bytes.length),
    quota: null,
  );
}
