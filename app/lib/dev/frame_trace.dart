import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

// 抓帧只在显式打开且非 release 时生效：`--dart-define=OASX_FRAME_TRACE=true`。抓的是根 `RepaintBoundary` 的图层，不是屏幕像素，因此窗口被压到最底层、被别的窗口盖住也能抓到 Flutter 自己渲染出来的内容。 见 docs/openspec/changes/performance-measurement/design.md
const bool frameTraceEnabled =
    !kReleaseMode && bool.fromEnvironment('OASX_FRAME_TRACE');

// 首帧之后抓多久，默认 2000 ms。 见 docs/openspec/changes/performance-measurement/design.md
const int frameTraceDurationMs = int.fromEnvironment(
  'OASX_FRAME_TRACE_MS',
  defaultValue: 2000,
);

// 抓帧缩放，百分比；100 = 原始像素。 见 docs/openspec/changes/performance-measurement/design.md
const int _scalePercent = int.fromEnvironment(
  'OASX_FRAME_TRACE_SCALE',
  defaultValue: 100,
);

const String _outputDir = String.fromEnvironment(
  'OASX_FRAME_TRACE_DIR',
  defaultValue: 'build/frame-trace/latest',
);

// 首帧之后逐帧留图。抓帧比渲染慢时**跳过**抓不过来的帧并计数，不会排队补抓——补抓出来的 时间戳是假的，报告里失去意义。skip 数写进 `run.json`，报告必须显示。 见 docs/openspec/changes/performance-measurement/design.md
class FrameTrace {
  FrameTrace._();

  // 包在应用最外层的 `RepaintBoundary` 的 key。 见 docs/openspec/changes/performance-measurement/design.md
  static final GlobalKey boundaryKey = GlobalKey(debugLabel: 'frame-trace');

  static Directory? _dir;
  static IOSink? _sink;
  static Stopwatch? _watch;
  static final List<Future<void>> _writes = [];
  static int _index = 0;
  static int _rendered = 0;
  static bool _busy = false;
  static bool _finished = false;
  static DateTime? _startedAt;
  static Duration? _origin;
  static int _width = 0;
  static int _height = 0;

  static void install() {
    if (!frameTraceEnabled) return;
    SchedulerBinding.instance.addPostFrameCallback(_begin);
  }

  static void _begin(Duration timestamp) {
    if (_finished) return;
    _origin = timestamp;
    _watch = Stopwatch()..start();
    _startedAt = DateTime.now().toUtc();
    final dir = Directory(_outputDir);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    _dir = dir;
    _sink = File('${dir.path}/frames.jsonl').openWrite();
    // 记录这段窗口里实际渲染了多少帧，用来算「抓到 / 渲染」而不是假装全抓到。 见 docs/openspec/changes/performance-measurement/design.md
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _rendered++);
    _scheduleNext();
  }

  static void _scheduleNext() {
    SchedulerBinding.instance.scheduleFrame();
    SchedulerBinding.instance.addPostFrameCallback(_onFrame);
  }

  static void _onFrame(Duration timestamp) {
    if (_finished) return;
    final watch = _watch;
    if (watch == null) return;
    if (watch.elapsedMilliseconds >= frameTraceDurationMs) {
      unawaited(_finish());
      return;
    }
    if (_busy) {
      // 回读还没结束的这一帧直接放弃，但不插队、不补抓。 见 docs/openspec/changes/performance-measurement/design.md
      _scheduleNext();
      return;
    }
    _busy = true;
    unawaited(_grab(timestamp).whenComplete(() => _busy = false));
    // 先把下一帧排上：让渲染和回读重叠，否则每帧都要多等一个 vsync。 见 docs/openspec/changes/performance-measurement/design.md
    _scheduleNext();
  }

  static Future<void> _grab(Duration timestamp) async {
    final dir = _dir;
    final sink = _sink;
    if (dir == null || sink == null) return;
    final render = boundaryKey.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary) return;

    final watch = Stopwatch()..start();
    final wall = DateTime.now().toUtc();
    ui.Image? image;
    try {
      image = await render.toImage(pixelRatio: _scalePercent / 100);
      _width = image.width;
      _height = image.height;
      // 只做 GPU 回读并原样落盘，PNG 编码交给 tool/frame_trace_report.dart。在应用进程里编码 PNG 会把帧率压到十分之一（实测 2 s 只有 22 帧）。 见 docs/openspec/changes/performance-measurement/design.md
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return;
      final readbackMs = watch.elapsedMicroseconds / 1000;
      final bytes = data.buffer.asUint8List();
      _index++;
      final name = 'frame-${_index.toString().padLeft(4, '0')}.rgba';
      // 落盘不进入关键路径：写 3.7 MB 也要十几毫秒，排队等它写完会白白少抓几帧。 见 docs/openspec/changes/performance-measurement/design.md
      _writes.add(File('${dir.path}/$name').writeAsBytes(bytes));
      sink.writeln(
        jsonEncode({
          'index': _index,
          'file': name,
          'format': 'rgba',
          'width': image.width,
          'height': image.height,
          'bytes': bytes.length,
          'vsyncMs': (timestamp - (_origin ?? timestamp)).inMicroseconds / 1000,
          'wall': wall.toIso8601String(),
          'readbackMs': readbackMs,
          'captureMs': watch.elapsedMicroseconds / 1000,
        }),
      );
    } finally {
      image?.dispose();
    }
  }

  static Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _watch?.stop();
    await Future.wait(_writes);
    _writes.clear();
    await _sink?.flush();
    await _sink?.close();
    _sink = null;
    final dir = _dir;
    if (dir == null) return;
    await File('${dir.path}/run.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'enabled': true,
        'durationMs': frameTraceDurationMs,
        'format': 'rgba',
        'pixelRatio': _scalePercent / 100,
        'frames': _index,
        'rendered': _rendered,
        'skipped': _rendered > _index ? _rendered - _index : 0,
        'width': _width,
        'height': _height,
        'startedAt': _startedAt?.toIso8601String(),
        'endedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
    debugPrint(
      '[frame-trace] frames=$_index rendered=$_rendered size=${_width}x$_height',
    );
  }
}
