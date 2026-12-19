import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/dev/frame_stats.dart';

void main() {
  FrameSample frame(double build, double raster) =>
      FrameSample(buildMs: build, rasterMs: raster);

  group('FrameReport 卡顿判定', () {
    test('60 Hz 下不超预算的帧不算卡顿', () {
      final report = FrameReport.fromSamples(
        List.generate(10, (_) => frame(10, 6)),
      );

      expect(report.frameCount, 10);
      expect(report.jankCount, 0);
      expect(report.jankRatio, 0);
      expect(report.medianMs, 16);
      expect(report.p95Ms, 16);
      expect(report.worstMs, 16);
    });

    test('恰好等于预算不算卡顿（严格大于）', () {
      final report = FrameReport.fromSamples([frame(10, 6)], budgetMs: 16);

      expect(report.jankCount, 0);
    });

    test('超过预算计入卡顿并给出比例', () {
      final samples = [
        ...List.generate(18, (_) => frame(10, 6)),
        frame(12, 13),
        frame(8, 10),
      ];
      final report = FrameReport.fromSamples(samples);

      expect(report.frameCount, 20);
      expect(report.jankCount, 2);
      expect(report.jankRatio, 0.1);
      expect(report.worstMs, 25);
    });

    test('高刷预算让同一帧更容易被判为卡顿', () {
      final report = FrameReport.fromSamples(
        List.generate(6, (_) => frame(10, 6)),
        budgetMs: 6.94,
      );

      expect(report.jankCount, 6);
      expect(report.jankRatio, 1);
    });

    test('空样本拒绝汇总', () {
      expect(() => FrameReport.fromSamples(const []), throwsArgumentError);
    });
  });

  group('FrameReport 分位与摘要', () {
    test('p95 用最近秩：20 个样本取第 19 个', () {
      final samples = List.generate(20, (i) => frame(i + 1.0, 0));
      final report = FrameReport.fromSamples(samples);

      expect(report.medianMs, 10);
      expect(report.p95Ms, 19);
      expect(report.worstMs, 20);
    });

    test('样本不足 5 个时分位数只作参考', () {
      final four = FrameReport.fromSamples(
        List.generate(4, (_) => frame(10, 6)),
      );
      final five = FrameReport.fromSamples(
        List.generate(5, (_) => frame(10, 6)),
      );

      expect(four.hasQuantiles, isFalse);
      expect(five.hasQuantiles, isTrue);
    });

    test('摘要含帧数、卡顿与预算', () {
      final report = FrameReport.fromSamples([
        frame(20, 10),
        frame(5, 3),
        frame(5, 3),
      ]);

      expect(report.summary, contains('count=3'));
      expect(report.summary, contains('jank=1/3'));
      expect(report.summary, contains('budget=16.7ms'));
    });
  });
}
