// 解析 `flutter run --profile --trace-startup` 产出的 `start_up_info.json`。字段与判定以 Flutter SDK 的 `flutter_tools/lib/src/tracing.dart` 的 `downloadStartupTrace` 为准：所有时长都相对**引擎入口**（engine enter），不含进程创建到引擎入口那一段。进程创建与 Dart `main` 的刻度不在这个文件里。 见 docs/openspec/changes/app-start/design.md
class StartupReport {
  const StartupReport({
    required this.engineEnterTimestampMicros,
    this.timeToFrameworkInitMicros,
    this.timeToFirstFrameMicros,
    this.timeToFirstFrameRasterizedMicros,
    this.timeAfterFrameworkInitMicros,
  });

  // 读取已解码的 JSON。缺引擎入口或出现负数/非整数时抛 [FormatException]；字段不完整或顺序不可能时不抛，交给 [problems] 标记为可疑。 见 docs/openspec/changes/app-start/design.md
  factory StartupReport.fromJson(Map<String, Object?> json) {
    final engineEnter = _requiredInt(json, 'engineEnterTimestampMicros');
    return StartupReport(
      engineEnterTimestampMicros: engineEnter,
      timeToFrameworkInitMicros: _optionalInt(
        json,
        'timeToFrameworkInitMicros',
      ),
      timeToFirstFrameMicros: _optionalInt(json, 'timeToFirstFrameMicros'),
      timeToFirstFrameRasterizedMicros: _optionalInt(
        json,
        'timeToFirstFrameRasterizedMicros',
      ),
      timeAfterFrameworkInitMicros: _optionalInt(
        json,
        'timeAfterFrameworkInitMicros',
      ),
    );
  }

  // 引擎入口的绝对时间戳（trace 时钟，微秒）。只用于与同一次 trace 内的 事件对齐，不与墙上时钟比较。 见 docs/openspec/changes/app-start/design.md
  final int engineEnterTimestampMicros;

  // 引擎入口 → 框架初始化；旧版 Flutter 可能没有。 见 docs/openspec/changes/app-start/design.md
  final int? timeToFrameworkInitMicros;

  // 引擎入口 → 首帧构建完成。 见 docs/openspec/changes/app-start/design.md
  final int? timeToFirstFrameMicros;

  // 引擎入口 → 首帧光栅化完成（GPU 画完）。这**不是**用户看：结果还在 GPU 缓冲里，窗口显示（上屏）是另一个节点 app-start 域的节点表。 见 docs/openspec/changes/app-start/design.md
  final int? timeToFirstFrameRasterizedMicros;

  // 框架初始化 → 首帧构建，首屏代码的净开销。 见 docs/openspec/changes/app-start/design.md
  final int? timeAfterFrameworkInitMicros;

  bool get hasFirstFrame =>
      timeToFirstFrameMicros != null &&
      timeToFirstFrameRasterizedMicros != null;

  double? get engineToFrameworkInitMs => _ms(timeToFrameworkInitMicros);

  double? get engineToFirstFrameMs => _ms(timeToFirstFrameMicros);

  double? get engineToFirstFrameRasterizedMs =>
      _ms(timeToFirstFrameRasterizedMicros);

  double? get frameworkInitToFirstFrameMs => _ms(timeAfterFrameworkInitMicros);

  // 光栅化比构建多出来的时间；缺一侧时为 null。 见 docs/openspec/changes/app-start/design.md
  double? get rasterAfterBuildMs {
    final built = timeToFirstFrameMicros;
    final raster = timeToFirstFrameRasterizedMicros;
    if (built == null || raster == null) return null;
    return (raster - built) / 1000;
  }

  // 该样本不能直接进基线的理由；空表示没发现问题。这里只做「同一文件内的自洽」检查，跨来源（进程创建、Dart main）的 校验属于测量脚本，不在本类。 见 docs/openspec/changes/app-start/design.md
  List<String> get problems {
    final found = <String>[];
    final built = timeToFirstFrameMicros;
    final raster = timeToFirstFrameRasterizedMicros;
    final frameworkInit = timeToFrameworkInitMicros;
    final afterInit = timeAfterFrameworkInitMicros;

    if (built == null && raster == null) {
      found.add(
        'no first-frame data: artifact cannot be used as a startup baseline',
      );
    } else if ((built == null) != (raster == null)) {
      found.add(
        'incomplete first-frame fields: build and raster are both required',
      );
    }
    if (built != null && raster != null && raster < built) {
      found.add('raster completed before build');
    }
    if (frameworkInit != null && built != null && frameworkInit > built) {
      found.add('framework initialization is later than first-frame build');
    }
    if (afterInit != null && frameworkInit == null) {
      found.add(
        'duration after framework initialization present without framework initialization time',
      );
    }
    if (afterInit != null && built != null && afterInit > built) {
      found.add(
        'duration after framework initialization exceeds total first-frame duration',
      );
    }
    return found;
  }

  // 报告一行摘要，便于贴进文档。缺失项输出 `unknown`。 见 docs/openspec/changes/app-start/design.md
  String get summary {
    String value(double? ms) =>
        ms == null ? 'unknown' : '${ms.toStringAsFixed(1)}ms';
    return '[startup-trace] engine_to_framework=${value(engineToFrameworkInitMs)} '
        'engine_to_first_frame=${value(engineToFirstFrameMs)} '
        'engine_to_rasterized=${value(engineToFirstFrameRasterizedMs)} '
        'framework_to_first_frame=${value(frameworkInitToFirstFrameMs)}';
  }

  static double? _ms(int? micros) => micros == null ? null : micros / 1000;

  static int _requiredInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) {
      throw FormatException(
        'missing $key: file is not a --trace-startup artifact',
      );
    }
    return _asMicros(key, value);
  }

  static int? _optionalInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    return _asMicros(key, value);
  }

  static int _asMicros(String key, Object value) {
    if (value is! int) {
      throw FormatException('$key is not an integer: ${value.runtimeType}');
    }
    if (value < 0) {
      throw FormatException('$key is negative: $value');
    }
    return value;
  }
}
