import 'dart:math' as math;
import 'dart:typed_data';

// 两帧是否「变了」的判据。逐像素比较 RGBA：任一通道差超过 [channelThreshold] 记为变化像素；变化像素占全图的比值超过 [changeRatio] 才认为这一帧真的变了。阈值只写在这里，报告生成器与测试都从这里取，避免两处各说各话。 见 docs/openspec/changes/performance-measurement/design.md
class FrameDiffConfig {
  const FrameDiffConfig({this.channelThreshold = 8, this.changeRatio = 0.0005});

  // 单通道允许的最大差值；低于它视为抗锯齿/抖动噪声。 见 docs/openspec/changes/performance-measurement/design.md
  final int channelThreshold;

  // 变化像素占比的判定线，例如 0.0005 = 0.05%。 见 docs/openspec/changes/performance-measurement/design.md
  final double changeRatio;
}

// 一次两帧比较的结果。[left]、[top] 为变化区域左上角，[right]、[bottom] 为右下角**开区间**，即区域宽 `right - left`；没有变化时四个值都是 `null`。 见 docs/openspec/changes/performance-measurement/design.md
class FrameDiff {
  const FrameDiff({
    required this.changedPixels,
    required this.totalPixels,
    required this.meanDelta,
    this.left,
    this.top,
    this.right,
    this.bottom,
  });

  factory FrameDiff.identical(int totalPixels) =>
      FrameDiff(changedPixels: 0, totalPixels: totalPixels, meanDelta: 0);

  final int changedPixels;
  final int totalPixels;

  // 变化像素上最大通道差的平均值；没有变化时为 0。 见 docs/openspec/changes/performance-measurement/design.md
  final double meanDelta;

  final int? left;
  final int? top;
  final int? right;
  final int? bottom;

  double get ratio => totalPixels == 0 ? 0 : changedPixels / totalPixels;

  bool changedWithin(FrameDiffConfig config) => ratio > config.changeRatio;

  String get bbox => left == null ? '—' : '($left,$top)-($right,$bottom)';

  int? get width => right == null || left == null ? null : right! - left!;

  int? get height => bottom == null || top == null ? null : bottom! - top!;
}

// 比较两张同尺寸的 RGBA 缓冲区（`width * height * 4` 字节）。 见 docs/openspec/changes/performance-measurement/design.md
FrameDiff diffRgba(
  Uint8List previous,
  Uint8List current,
  int width,
  int height, {
  FrameDiffConfig config = const FrameDiffConfig(),
}) {
  final total = width * height;
  if (previous.length != total * 4 || current.length != total * 4) {
    throw ArgumentError(
      'RGBA buffer length mismatch: expected ${total * 4}, got ${previous.length}/${current.length}',
    );
  }

  var changed = 0;
  var deltaSum = 0;
  int? left;
  int? top;
  int? right;
  int? bottom;

  for (var y = 0; y < height; y++) {
    final row = y * width * 4;
    for (var x = 0; x < width; x++) {
      final i = row + x * 4;
      final dr = (previous[i] - current[i]).abs();
      final dg = (previous[i + 1] - current[i + 1]).abs();
      final db = (previous[i + 2] - current[i + 2]).abs();
      final da = (previous[i + 3] - current[i + 3]).abs();
      final delta = math.max(math.max(dr, dg), math.max(db, da));
      if (delta <= config.channelThreshold) continue;
      changed++;
      deltaSum += delta;
      left = left == null ? x : math.min(left, x);
      top = top == null ? y : math.min(top, y);
      right = right == null ? x + 1 : math.max(right, x + 1);
      bottom = bottom == null ? y + 1 : math.max(bottom, y + 1);
    }
  }

  if (changed == 0) return FrameDiff.identical(total);
  return FrameDiff(
    changedPixels: changed,
    totalPixels: total,
    meanDelta: deltaSum / changed,
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );
}
