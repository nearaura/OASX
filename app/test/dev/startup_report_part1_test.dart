import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/dev/startup_report.dart';

void main() {
  group('StartupReport 自洽检查', () {
    test('光栅化早于构建被标记', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFirstFrameMicros': 512000,
          'timeToFirstFrameRasterizedMicros': 480000,
        }),
      );
      expect(report.hasFirstFrame, isTrue);
      expect(
        report.problems,
        contains(contains('raster completed before build')),
      );
    });
    test('框架初始化晚于首帧构建被标记', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFrameworkInitMicros': 500000,
          'timeToFirstFrameMicros': 480000,
          'timeToFirstFrameRasterizedMicros': 512000,
        }),
      );
      expect(
        report.problems,
        contains(
          contains('framework initialization is later than first-frame build'),
        ),
      );
    });
    test('有「框架初始化之后」却没有框架初始化时刻被标记', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFirstFrameMicros': 480000,
          'timeToFirstFrameRasterizedMicros': 512000,
          'timeAfterFrameworkInitMicros': 360000,
        }),
      );
      expect(
        report.problems,
        contains(
          contains(
            'duration after framework initialization present without framework initialization time',
          ),
        ),
      );
    });
  });
}

Map<String, Object?> _decode(Map<String, Object?> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, Object?>;
