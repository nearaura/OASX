import 'dart:convert';
import 'dart:io';

import 'package:oasx/dev/startup_report.dart';

// 把 `--trace-startup` 的产物读成一行摘要，可选写出规范化的 JSON。用法：dart run tool/perf_report.dart [文件] [--write] 默认文件是 `build/start_up_info.json`（`flutter run -d <device> --profile --trace-startup` 的输出）。`--write` 时额外写一份到 `build/performance/startup-<时间戳>.json`，字段 本域 design。 见 docs/openspec/changes/performance-measurement/design.md
Future<void> main(List<String> args) async {
  final path =
      args.where((arg) => !arg.startsWith('--')).firstOrNull ??
      'build/start_up_info.json';
  final write = args.contains('--write');

  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('找不到 $path');
    stderr.writeln('先跑：flutter run -d <device> --profile --trace-startup');
    exitCode = 2;
    return;
  }

  final StartupReport report;
  try {
    report = StartupReport.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    );
  } on FormatException catch (error) {
    stderr.writeln('解析失败：${error.message}');
    exitCode = 3;
    return;
  }

  stdout.writeln(report.summary);
  for (final problem in report.problems) {
    stdout.writeln('  ! $problem');
  }

  if (!write) return;

  final output = File(_outputPath());
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'kind': 'startup',
      'mode': 'profile',
      'platform': Platform.operatingSystem,
      'capturedAt': DateTime.now().toUtc().toIso8601String(),
      'source': path,
      'engineEnterTimestampMicros': report.engineEnterTimestampMicros,
      'durationsMs': <String, double?>{
        'toFrameworkInit': report.engineToFrameworkInitMs,
        'toFirstFrame': report.engineToFirstFrameMs,
        'toRasterized': report.engineToFirstFrameRasterizedMs,
        'frameworkInitToFirstFrame': report.frameworkInitToFirstFrameMs,
      },
      'problems': report.problems,
    }),
  );
  stdout.writeln('已写出：${output.path}');
}

String _outputPath() {
  final now = DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final stamp =
      '${now.year}${two(now.month)}${two(now.day)}-'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  return 'build/performance/startup-$stamp.json';
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
