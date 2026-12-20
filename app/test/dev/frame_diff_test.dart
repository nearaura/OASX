import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/dev/frame_diff.dart';

// 生成一张纯色 RGBA 图。 见 docs/architecture.md
Uint8List _solid(int width, int height, int r, int g, int b, [int a = 255]) {
  final bytes = Uint8List(width * height * 4);
  for (var i = 0; i < width * height; i++) {
    bytes[i * 4] = r;
    bytes[i * 4 + 1] = g;
    bytes[i * 4 + 2] = b;
    bytes[i * 4 + 3] = a;
  }
  return bytes;
}

void _pixel(Uint8List bytes, int width, int x, int y, int r, int g, int b) {
  final i = (y * width + x) * 4;
  bytes[i] = r;
  bytes[i + 1] = g;
  bytes[i + 2] = b;
}

void main() {
  test('完全相同的两帧没有变化', () {
    final frame = _solid(4, 4, 10, 20, 30);
    final diff = diffRgba(frame, Uint8List.fromList(frame), 4, 4);
    expect(diff.changedPixels, 0);
    expect(diff.ratio, 0);
    expect(diff.bbox, '—');
    expect(diff.changedWithin(const FrameDiffConfig()), isFalse);
  });

  test('单像素变化给出准确比例与包围盒', () {
    final before = _solid(4, 4, 10, 20, 30);
    final after = Uint8List.fromList(before);
    _pixel(after, 4, 2, 1, 200, 20, 30);
    final diff = diffRgba(before, after, 4, 4);
    expect(diff.changedPixels, 1);
    expect(diff.totalPixels, 16);
    expect(diff.ratio, closeTo(1 / 16, 1e-9));
    expect(diff.bbox, '(2,1)-(3,2)');
    expect(diff.width, 1);
    expect(diff.height, 1);
    expect(diff.meanDelta, 190);
  });

  test('低于通道阈值的差异被当作噪声', () {
    final before = _solid(4, 4, 10, 20, 30);
    final after = Uint8List.fromList(before);
    // 差 8，等于阈值。 见 docs/architecture.md
    _pixel(after, 4, 0, 0, 18, 20, 30);
    final diff = diffRgba(before, after, 4, 4);
    expect(diff.changedPixels, 0);

    // 差 9。 见 docs/architecture.md
    _pixel(after, 4, 0, 0, 19, 20, 30);
    expect(diffRgba(before, after, 4, 4).changedPixels, 1);
  });

  test('阈值可配置，且只影响判定不影响像素数', () {
    final before = _solid(4, 4, 0, 0, 0);
    final after = Uint8List.fromList(before);
    for (var i = 0; i < 8; i++) {
      _pixel(after, 4, i % 4, i ~/ 4, 20, 0, 0);
    }
    final diff = diffRgba(before, after, 4, 4);
    expect(diff.changedPixels, 8);
    expect(diff.ratio, 0.5);
    expect(diff.changedWithin(const FrameDiffConfig(changeRatio: 0.4)), isTrue);
    expect(
      diff.changedWithin(const FrameDiffConfig(changeRatio: 0.5)),
      isFalse,
    );
    expect(
      diffRgba(
        before,
        after,
        4,
        4,
        config: const FrameDiffConfig(channelThreshold: 30),
      ).changedPixels,
      0,
    );
  });

  test('包围盒按最大外接矩形合并', () {
    final before = _solid(8, 8, 0, 0, 0);
    final after = Uint8List.fromList(before);
    _pixel(after, 8, 1, 1, 255, 0, 0);
    _pixel(after, 8, 6, 5, 0, 255, 0);
    final diff = diffRgba(before, after, 8, 8);
    expect(diff.changedPixels, 2);
    expect(diff.bbox, '(1,1)-(7,6)');
    expect(diff.width, 6);
    expect(diff.height, 5);
  });

  test('缓冲区尺寸不符时抛 ArgumentError', () {
    expect(
      () => diffRgba(Uint8List(4), Uint8List(8), 2, 2),
      throwsArgumentError,
    );
  });
}
