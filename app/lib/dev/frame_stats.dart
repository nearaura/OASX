import 'dart:ui' show FrameTiming;

// 一帧的构建与光栅化耗时（毫秒）。 见 docs/openspec/changes/performance-measurement/design.md
class FrameSample {
  const FrameSample({required this.buildMs, required this.rasterMs});

  factory FrameSample.fromTiming(FrameTiming timing) => FrameSample(
    buildMs: timing.buildDuration.inMicroseconds / 1000,
    rasterMs: timing.rasterDuration.inMicroseconds / 1000,
  );

  final double buildMs;
  final double rasterMs;

  double get totalMs => buildMs + rasterMs;
}

// 一组帧的汇总。卡顿判定：单帧 `build + raster` **严格大于** [budgetMs]。预算按设备刷新率 取（60 Hz 16.7 ms，144 Hz 6.9 ms），而不是固定 16.7，否则高刷设备上的 卡顿会被算成流畅。 见 docs/openspec/changes/performance-measurement/design.md
class FrameReport {
  FrameReport._({
    required List<double> totals,
    required this.jankCount,
    required this.budgetMs,
  }) : _sorted = totals..sort();

  factory FrameReport.fromSamples(
    Iterable<FrameSample> samples, {
    double budgetMs = defaultBudgetMs,
  }) {
    final totals = <double>[];
    var jank = 0;
    for (final sample in samples) {
      final total = sample.totalMs;
      totals.add(total);
      if (total > budgetMs) jank++;
    }
    if (totals.isEmpty) {
      throw ArgumentError.value(
        samples,
        'samples',
        'no frame samples to summarize',
      );
    }
    return FrameReport._(totals: totals, jankCount: jank, budgetMs: budgetMs);
  }

  factory FrameReport.fromTimings(
    Iterable<FrameTiming> timings, {
    double budgetMs = defaultBudgetMs,
  }) => FrameReport.fromSamples(
    timings.map(FrameSample.fromTiming),
    budgetMs: budgetMs,
  );

  // 60 Hz 的帧预算。 见 docs/openspec/changes/performance-measurement/design.md
  static const double defaultBudgetMs = 1000 / 60;

  // 少于这个样本数时，分位数只作参考。 见 docs/openspec/changes/performance-measurement/design.md
  static const int minSamplesForQuantiles = 5;

  final double budgetMs;
  final int jankCount;
  final List<double> _sorted;

  int get frameCount => _sorted.length;

  double get jankRatio => jankCount / frameCount;

  bool get hasQuantiles => frameCount >= minSamplesForQuantiles;

  // 中位数，按最近秩取（偶数个样本时取靠前的中位，不做两值平均）。 见 docs/openspec/changes/performance-measurement/design.md
  double get medianMs => _percentile(0.5);

  double get p95Ms => _percentile(0.95);

  double get worstMs => _sorted.last;

  double get meanMs => _sorted.reduce((a, b) => a + b) / frameCount;

  String get summary =>
      '[perf] kind=frames count=$frameCount '
      'jank=$jankCount/$frameCount (${(jankRatio * 100).toStringAsFixed(1)}%) '
      'median=${medianMs.toStringAsFixed(1)}ms '
      'p95=${p95Ms.toStringAsFixed(1)}ms '
      'worst=${worstMs.toStringAsFixed(1)}ms '
      'budget=${budgetMs.toStringAsFixed(1)}ms';

  double _percentile(double p) {
    final rank = (p * frameCount).ceil().clamp(1, frameCount);
    return _sorted[rank - 1];
  }
}
