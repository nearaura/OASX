import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:oasx/dev/startup_report.dart';

void main() {
  group('StartupReport 解析', () {
    test('完整产物给出四段时长与光栅化增量', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFrameworkInitMicros': 120000,
          'timeToFirstFrameMicros': 480000,
          'timeToFirstFrameRasterizedMicros': 512000,
          'timeAfterFrameworkInitMicros': 360000,
        }),
      );

      expect(report.hasFirstFrame, isTrue);
      expect(report.engineToFrameworkInitMs, 120);
      expect(report.engineToFirstFrameMs, 480);
      expect(report.engineToFirstFrameRasterizedMs, 512);
      expect(report.frameworkInitToFirstFrameMs, 360);
      expect(report.rasterAfterBuildMs, 32);
      expect(report.problems, isEmpty);
      expect(report.summary, contains('engine_to_rasterized=512.0ms'));
    });

    test('旧版产物缺少框架初始化两字段时仍能给出首帧', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFirstFrameMicros': 480000,
          'timeToFirstFrameRasterizedMicros': 512000,
        }),
      );

      expect(report.hasFirstFrame, isTrue);
      expect(report.engineToFrameworkInitMs, isNull);
      expect(report.frameworkInitToFirstFrameMs, isNull);
      expect(report.engineToFirstFrameRasterizedMs, 512);
      expect(report.problems, isEmpty);
    });

    test('没有首帧的产物被标记为不可用而不是报错', () {
      final report = StartupReport.fromJson(
        _decode({'engineEnterTimestampMicros': 0}),
      );

      expect(report.hasFirstFrame, isFalse);
      expect(report.engineToFirstFrameMs, isNull);
      expect(report.problems, contains(contains('no first-frame data')));
      expect(report.summary, contains('engine_to_first_frame=unknown'));
    });

    test('首帧字段只出现一个时标记为不完整', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFirstFrameMicros': 480000,
        }),
      );

      expect(report.hasFirstFrame, isFalse);
      expect(
        report.problems,
        contains(contains('incomplete first-frame fields')),
      );
    });

    test('缺少引擎入口时拒绝解析', () {
      expect(
        () =>
            StartupReport.fromJson(_decode({'timeToFirstFrameMicros': 480000})),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('engineEnterTimestampMicros'),
          ),
        ),
      );
    });

    test('负时长拒绝解析', () {
      expect(
        () => StartupReport.fromJson(
          _decode({
            'engineEnterTimestampMicros': 0,
            'timeToFirstFrameMicros': -1,
          }),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('非整数拒绝解析', () {
      expect(
        () => StartupReport.fromJson(
          _decode({
            'engineEnterTimestampMicros': 0,
            'timeToFirstFrameMicros': '480000',
          }),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => StartupReport.fromJson(
          _decode({
            'engineEnterTimestampMicros': 0,
            'timeToFirstFrameMicros': 480000.5,
          }),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('未知字段被忽略，便于跟随 Flutter 版本演进', () {
      final report = StartupReport.fromJson(
        _decode({
          'engineEnterTimestampMicros': 0,
          'timeToFirstFrameMicros': 480000,
          'timeToFirstFrameRasterizedMicros': 512000,
          'someFutureField': 42,
        }),
      );

      expect(report.hasFirstFrame, isTrue);
      expect(report.problems, isEmpty);
    });
  });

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
