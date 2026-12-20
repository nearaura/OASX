import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:oasx/dev/frame_diff.dart';
import 'package:path/path.dart' as p;

// 把 `build/frame-trace/latest/` 里的帧序列做成：- 逐帧差分图（只在有变化时生成） - `changes.jsonl`：给 agent 读的结构化变化清单 - `summary.json`：帧数、跳过数、阈值、启动中位 - `report.html`：给人看的报告，同时复制一份到 docs 用法（在 app/ 下）：dart run tool/frame_trace_report.dart dart run tool/frame_trace_report.dart --dir build/frame-trace/latest --docs ../docs/assets/performance。 见 docs/openspec/changes/performance-measurement/design.md
void main(List<String> argv) {
  final dirPath = _arg(argv, '--dir', 'build/frame-trace/latest');
  final docsPath = _arg(argv, '--docs', '../docs/assets/performance');
  final startupPath = _arg(
    argv,
    '--startup-latest',
    '../docs/assets/performance/startup-latest.json',
  );
  final config = FrameDiffConfig(
    channelThreshold: int.tryParse(_arg(argv, '--channel-threshold', '8')) ?? 8,
    changeRatio:
        double.tryParse(_arg(argv, '--change-ratio', '0.0005')) ?? 0.0005,
  );

  final dir = Directory(dirPath);
  if (!dir.existsSync()) {
    stderr.writeln('没有帧目录：${dir.absolute.path}');
    exitCode = 2;
    return;
  }

  final frames = _readFrames(dir);
  final run = _readJson(File(p.join(dir.path, 'run.json')));
  if (frames.isEmpty) {
    stderr.writeln('没有帧：${p.join(dir.path, 'frames.jsonl')} 为空或不存在');
    exitCode = 2;
    return;
  }

  final thumbsDir = Directory(p.join(dir.path, 'thumbs'));
  if (thumbsDir.existsSync()) thumbsDir.deleteSync(recursive: true);
  thumbsDir.createSync(recursive: true);
  final diffDir = Directory(p.join(dir.path, 'diff'));
  if (diffDir.existsSync()) diffDir.deleteSync(recursive: true);
  diffDir.createSync(recursive: true);

  final changes = <_Change>[];
  Uint8List? previousRgba;
  _Frame? previous;
  var width = 0;
  var height = 0;

  for (final frame in frames) {
    final decoded = _loadFrame(dir, frame);
    if (decoded == null) continue;
    width = decoded.width;
    height = decoded.height;
    final rgba = decoded.getBytes(order: img.ChannelOrder.rgba);

    final thumb = img.copyResize(decoded, width: 180);
    File(p.join(thumbsDir.path, 'thumb-${_pad(frame.index)}.png'))
        .writeAsBytesSync(img.encodePng(thumb, level: 1));

    if (previousRgba != null && previous != null) {
      final diff = diffRgba(previousRgba, rgba, width, height, config: config);
      if (diff.changedWithin(config)) {
        final diffName = 'diff-${_pad(frame.index)}.png';
        final diffImage = _renderDiff(
          previousRgba,
          rgba,
          width,
          height,
          diff,
          config,
        );
        File(p.join(diffDir.path, diffName))
            .writeAsBytesSync(img.encodePng(diffImage));
        File(p.join(thumbsDir.path, 'thumb-$diffName')).writeAsBytesSync(
          img.encodePng(img.copyResize(diffImage, width: 180)),
        );
        changes.add(
          _Change(
            frame: frame.index,
            previous: previous.index,
            offsetMs: frame.vsyncMs,
            diff: diff,
            diffPng: diffName,
          ),
        );
      }
    }
    previousRgba = rgba;
    previous = frame;
  }

  final changesFile = File(p.join(dir.path, 'changes.jsonl'));
  changesFile.writeAsStringSync(
    changes.map((change) => jsonEncode(change.toJson())).join('\n') +
        (changes.isEmpty ? '' : '\n'),
  );

  final startup = _readJson(File(startupPath));
  final startupSamples = startup?['samples'] as List?;
  final lastSample = startupSamples != null && startupSamples.isNotEmpty
      ? startupSamples.last as Map<String, Object?>
      : null;
  final summary = <String, Object?>{
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'frames': frames.length,
    'rendered': run?['rendered'],
    'skipped': run?['skipped'] ?? 0,
    'durationMs': run?['durationMs'] ?? 0,
    'pixelRatio': run?['pixelRatio'] ?? 1,
    'readbackMs': _median(frames.map((frame) => frame.readbackMs).toList()),
    'size': [width, height],
    'threshold': {
      'channel': config.channelThreshold,
      'ratio': config.changeRatio,
    },
    'changedFrames': changes.length,
    'startupMedian': startup?['median'],
    'startupMeta': startup?['meta'],
    'windowOuter': lastSample?['windowOuter'],
    'windowClient': lastSample?['windowClient'],
    'changes': changes.map((change) => change.toJson()).toList(),
  };
  File(p.join(dir.path, 'summary.json'))
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(summary));

  final html = _renderHtml(
    frames: frames,
    changes: changes,
    summary: summary,
    assetPrefix: '',
  );
  File(p.join(dir.path, 'report.html')).writeAsStringSync(html);

  final docsDir = Directory(docsPath);
  if (docsPath.isNotEmpty) {
    if (!docsDir.existsSync()) docsDir.createSync(recursive: true);
    final prefix = p
        .relative(dir.absolute.path, from: docsDir.absolute.path)
        .replaceAll(r'\', '/');
    final docsHtml = _renderHtml(
      frames: frames,
      changes: changes,
      summary: summary,
      assetPrefix: '$prefix/',
    );
    File(p.join(docsDir.path, 'frame-trace.html')).writeAsStringSync(docsHtml);
    File(p.join(docsDir.path, 'frame-trace.json'))
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(summary));
    stdout.writeln('docs: ${p.join(docsDir.path, 'frame-trace.html')}');
  }

  stdout.writeln(
    '[frame-trace] frames=${frames.length} changed=${changes.length} '
    'size=${width}x$height skipped=${run?['skipped'] ?? 0}',
  );
  stdout.writeln('report: ${p.join(dir.absolute.path, 'report.html')}');
}

String _arg(List<String> argv, String name, String fallback) {
  final index = argv.indexOf(name);
  if (index == -1 || index + 1 >= argv.length) return fallback;
  return argv[index + 1];
}

String _pad(int index) => index.toString().padLeft(4, '0');

Map<String, Object?>? _readJson(File file) {
  if (!file.existsSync()) return null;
  final decoded = jsonDecode(file.readAsStringSync());
  return decoded is Map<String, Object?> ? decoded : null;
}

List<_Frame> _readFrames(Directory dir) {
  final file = File(p.join(dir.path, 'frames.jsonl'));
  if (!file.existsSync()) return const [];
  final frames = <_Frame>[];
  for (final line in file.readAsLinesSync()) {
    if (line.trim().isEmpty) continue;
    final decoded = jsonDecode(line);
    if (decoded is! Map<String, Object?>) continue;
    frames.add(_Frame.fromJson(decoded));
  }
  frames.sort((a, b) => a.index.compareTo(b.index));
  return frames;
}

// 灰底 + 放大差异 + 青色包围盒，便于人眼定位。 见 docs/openspec/changes/performance-measurement/design.md
img.Image _renderDiff(
  Uint8List previous,
  Uint8List current,
  int width,
  int height,
  FrameDiff diff,
  FrameDiffConfig config,
) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    final row = y * width * 4;
    for (var x = 0; x < width; x++) {
      final i = row + x * 4;
      final dr = (previous[i] - current[i]).abs();
      final dg = (previous[i + 1] - current[i + 1]).abs();
      final db = (previous[i + 2] - current[i + 2]).abs();
      final delta = dr > dg ? (dr > db ? dr : db) : (dg > db ? dg : db);
      if (delta > config.channelThreshold) {
        final value = (60 + delta * 2).clamp(0, 255);
        image.setPixelRgb(x, y, value, 40, 40);
      } else {
        final base =
            (((current[i] + current[i + 1] + current[i + 2]) / 3) * 0.25 + 24)
                .round()
                .clamp(0, 255);
        image.setPixelRgb(x, y, base, base, base);
      }
    }
  }
  final left = diff.left ?? 0;
  final top = diff.top ?? 0;
  final right = (diff.right ?? 0) - 1;
  final bottom = (diff.bottom ?? 0) - 1;
  if (right >= left && bottom >= top) {
    img.drawRect(
      image,
      x1: left,
      y1: top,
      x2: right,
      y2: bottom,
      color: img.ColorRgb8(0, 220, 255),
    );
  }
  return image;
}

class _Frame {
  _Frame({
    required this.index,
    required this.png,
    required this.file,
    required this.width,
    required this.height,
    required this.vsyncMs,
    required this.captureMs,
    required this.readbackMs,
    required this.bytes,
  });

  factory _Frame.fromJson(Map<String, Object?> json) => _Frame(
    index: (json['index'] as num?)?.toInt() ?? 0,
    png: json['png'] as String?,
    file: json['file'] as String? ?? '',
    width: (json['width'] as num?)?.toInt() ?? 0,
    height: (json['height'] as num?)?.toInt() ?? 0,
    vsyncMs: (json['vsyncMs'] as num?)?.toDouble() ?? 0,
    captureMs: (json['captureMs'] as num?)?.toDouble() ?? 0,
    readbackMs: (json['readbackMs'] as num?)?.toDouble() ?? 0,
    bytes: (json['bytes'] as num?)?.toInt() ?? 0,
  );

  final int index;

  // 旧格式：抓帧直接写 PNG。新格式为 `file` 指向原始 RGBA。 见 docs/openspec/changes/performance-measurement/design.md
  final String? png;
  final String file;
  final int width;
  final int height;
  final double vsyncMs;
  final double captureMs;
  final double readbackMs;
  final int bytes;
}

double? _median(List<double> values) {
  final sorted = values.where((value) => value > 0).toList()..sort();
  if (sorted.isEmpty) return null;
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

// 读一帧：优先已转换的 PNG，其次原始 RGBA；原始帧转成 PNG 后删掉，控制磁盘占用。 见 docs/openspec/changes/performance-measurement/design.md
img.Image? _loadFrame(Directory dir, _Frame frame) {
  final pngFile = frame.png == null ? null : File(p.join(dir.path, frame.png!));
  if (pngFile != null && pngFile.existsSync()) {
    return img.decodePng(pngFile.readAsBytesSync());
  }
  final converted = File(p.join(dir.path, 'frame-${_pad(frame.index)}.png'));
  if (converted.existsSync()) {
    final decoded = img.decodePng(converted.readAsBytesSync());
    if (decoded != null) return decoded;
  }
  final rawFile = File(p.join(dir.path, frame.file));
  if (!rawFile.existsSync()) return null;
  final raw = rawFile.readAsBytesSync();
  final decoded = img.Image.fromBytes(
    width: frame.width,
    height: frame.height,
    bytes: raw.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  converted.writeAsBytesSync(img.encodePng(decoded, level: 1));
  rawFile.deleteSync();
  return decoded;
}

class _Change {
  _Change({
    required this.frame,
    required this.previous,
    required this.offsetMs,
    required this.diff,
    required this.diffPng,
  });

  final int frame;
  final int previous;
  final double offsetMs;
  final FrameDiff diff;
  final String diffPng;

  Map<String, Object?> toJson() => {
    'frame': frame,
    'previous': previous,
    'offsetMs': double.parse(offsetMs.toStringAsFixed(1)),
    'changedPixels': diff.changedPixels,
    'ratio': double.parse((diff.ratio * 100).toStringAsFixed(3)),
    'meanDelta': double.parse(diff.meanDelta.toStringAsFixed(2)),
    'bbox': diff.left == null
        ? null
        : [diff.left, diff.top, diff.right, diff.bottom],
    'diffPng': diffPng,
  };
}

String _esc(Object? value) => (value ?? '')
    .toString()
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _ms(Object? value) {
  if (value is num) return '${value.toStringAsFixed(0)} ms';
  return '—';
}

String _renderHtml({
  required List<_Frame> frames,
  required List<_Change> changes,
  required Map<String, Object?> summary,
  required String assetPrefix,
}) {
  final buffer = StringBuffer();
  final duration = (summary['durationMs'] as num?)?.toDouble() ?? 0;
  final changedIndexes = changes.map((change) => change.frame).toSet();
  final changeByFrame = {for (final change in changes) change.frame: change};
  final startup = summary['startupMedian'] as Map<String, Object?>?;

  buffer
    ..writeln('<!doctype html><html lang="zh"><meta charset="utf-8">')
    ..writeln('<title>首帧后逐帧报告</title>')
    ..writeln('<style>')
    ..writeln(
      'body{font:14px/1.6 system-ui,"Segoe UI",sans-serif;margin:28px auto;'
      'max-width:1180px;color:#1d1f24;background:#fbfbfc}',
    )
    ..writeln('h1{font-size:22px;margin:0 0 2px}')
    ..writeln('.sub{color:#666;margin:0 0 16px}')
    ..writeln(
      '.meta{display:grid;grid-template-columns:auto 1fr auto 1fr;gap:4px 12px;'
      'background:#fff;border:1px solid #e6e8ec;border-radius:8px;padding:12px 14px;'
      'font-size:13px;margin-bottom:16px}',
    )
    ..writeln('.meta b{font-weight:600;color:#333}')
    ..writeln(
      '.axis{position:relative;height:22px;margin:18px 0 4px;'
      'border-bottom:1px solid #d5d8de}',
    )
    ..writeln(
      '.axis span{position:absolute;top:0;transform:translateX(-50%);'
      'font-size:11px;color:#777}',
    )
    ..writeln(
      '.timeline{position:relative;height:26px;margin-bottom:6px;'
      'background:#eef0f4;border-radius:4px}',
    )
    ..writeln(
      '.mark{position:absolute;top:0;width:3px;height:26px;'
      'background:#c0392b;transform:translateX(-1px)}',
    )
    ..writeln('.film{display:flex;flex-wrap:wrap;gap:8px;margin:6px 0 18px}')
    ..writeln(
      '.film figure{margin:0;padding:4px;border:2px solid transparent;'
      'border-radius:6px;background:#fff}',
    )
    ..writeln('.film figure.changed{border-color:#c0392b;background:#fff6f5}')
    ..writeln(
      '.film img{display:block;width:150px;height:auto;border-radius:3px}',
    )
    ..writeln('.film figcaption{font-size:11px;color:#666;text-align:center}')
    ..writeln('.badge{color:#c0392b;font-weight:600}')
    ..writeln('table{border-collapse:collapse;width:100%;font-size:13px}')
    ..writeln(
      'th,td{border-bottom:1px solid #e6e8ec;padding:6px 8px;text-align:left}',
    )
    ..writeln('th{background:#f4f5f7;font-weight:600}')
    ..writeln('td.num{text-align:right}')
    ..writeln('.note{color:#666;font-size:12px;margin-top:14px}')
    ..writeln('</style>')
    ..writeln('<h1>首帧后逐帧报告</h1>')
    ..writeln(
      '<p class="sub">从首帧开始连抓 '
      '${_esc(summary['durationMs'])} ms；变化判据：单通道差 &gt; '
      '${_esc((summary['threshold'] as Map?)?['channel'])}、变化像素占比 &gt; '
      '${_esc(((summary['threshold'] as Map?)?['ratio'] as num?)?.toStringAsFixed(4))}</p>',
    );

  buffer
    ..writeln('<div class="meta">')
    ..writeln('<b>帧数</b><span>${_esc(summary['frames'])}</span>')
    ..writeln(
      '<b>抓到 / 渲染</b><span>${_esc(summary['frames'])} / ${_esc(summary['rendered'] ?? '—')}</span>',
    )
    ..writeln(
      '<b>分辨率</b><span>${_esc((summary['size'] as List?)?.join('×'))}</span>',
    )
    ..writeln(
      '<b>窗口外框</b><span>${_esc((summary['windowOuter'] as List?)?.join('×') ?? '—')}</span>',
    )
    ..writeln('<b>缩放</b><span>${_esc(summary['pixelRatio'])}×</span>')
    ..writeln('<b>单帧回读</b><span>${_ms(summary['readbackMs'])}</span>')
    ..writeln('<b>有变化</b><span>${_esc(summary['changedFrames'])} 帧</span>')
    ..writeln(
      '<b>进程创建 → 窗口显示</b><span>${_ms(startup?['processToVisible'])}</span>',
    )
    ..writeln(
      '<b>main() → 首帧构建</b><span>${_ms(startup?['mainToFirstFrame'])}</span>',
    );
  final startupMeta = summary['startupMeta'] as Map<String, Object?>?;
  if (startupMeta != null) {
    buffer
      ..writeln('<b>采集时间</b><span>${_esc(startupMeta['collectedAt'])}</span>')
      ..writeln(
        '<b>机器</b><span>${_esc(startupMeta['host'])} · ${_esc(startupMeta['cpu'])}</span>',
      )
      ..writeln('<b>系统</b><span>${_esc(startupMeta['os'])}</span>')
      ..writeln(
        '<b>仓库</b><span>${_esc(startupMeta['commit'])}'
        '${startupMeta['dirty'] == true ? '（有未提交改动）' : ''}</span>',
      )
      ..writeln(
        '<b>构建</b><span>${_esc(startupMeta['mode'])} · ${_esc(startupMeta['exe'])}</span>',
      )
      ..writeln('<b>Flutter</b><span>${_esc(startupMeta['flutter'])}</span>');
  }
  buffer.writeln('</div>');

  buffer.writeln(
    '<div class="axis">'
    '${_ticks(duration).map((tick) => '<span style="left:${tick.value}%">${tick.label}</span>').join()}'
    '</div>',
  );
  buffer.writeln(
    '<p class="note" style="margin:2px 0 10px">'
    '横轴：毫秒，0 = 首帧；红竖线 = 检测到变化的时刻</p>',
  );
  buffer.writeln('<div class="timeline">');
  for (final change in changes) {
    final left = duration == 0 ? 0 : change.offsetMs / duration * 100;
    buffer.writeln(
      '<div class="mark" style="left:${left.toStringAsFixed(2)}%" '
      'title="第 ${change.frame} 帧 ${change.offsetMs.toStringAsFixed(0)} ms"></div>',
    );
  }
  buffer.writeln('</div>');

  buffer.writeln('<div class="film">');
  for (final frame in frames) {
    final change = changeByFrame[frame.index];
    final changed = changedIndexes.contains(frame.index);
    final href = frame.png == null
        ? 'frame-${_pad(frame.index)}.png'
        : frame.png!;
    buffer
      ..writeln('<figure class="${changed ? 'changed' : ''}">')
      ..writeln(
        '<a href="$assetPrefix$href">'
        '<img loading="lazy" src="${assetPrefix}thumbs/thumb-${_pad(frame.index)}.png" '
        'alt="第 ${frame.index} 帧"></a>',
      )
      ..writeln(
        '<figcaption>#${frame.index} · ${frame.vsyncMs.toStringAsFixed(0)} ms'
        '${changed ? '<br><span class="badge">变化 ${(change!.diff.ratio * 100).toStringAsFixed(2)}%</span>' : ''}'
        '</figcaption>',
      )
      ..writeln('</figure>');
  }
  buffer.writeln('</div>');

  if (changes.isEmpty) {
    buffer.writeln('<p>整段没有检测到变化：所有帧与前一帧的差异都在阈值内。</p>');
  } else {
    buffer
      ..writeln('<h2 style="font-size:16px">有变化的帧</h2>')
      ..writeln(
        '<table><tr><th>帧</th><th>距首帧</th><th>变化像素</th>'
        '<th>占比</th><th>平均差</th><th>包围盒</th><th>差分</th><th>原图</th></tr>',
      );
    for (final change in changes) {
      buffer
        ..writeln('<tr>')
        ..writeln('<td>#${change.frame}</td>')
        ..writeln(
          '<td class="num">${change.offsetMs.toStringAsFixed(0)} ms</td>',
        )
        ..writeln('<td class="num">${change.diff.changedPixels}</td>')
        ..writeln(
          '<td class="num">${(change.diff.ratio * 100).toStringAsFixed(2)}%</td>',
        )
        ..writeln(
          '<td class="num">${change.diff.meanDelta.toStringAsFixed(1)}</td>',
        )
        ..writeln('<td>${change.diff.bbox}</td>')
        ..writeln(
          '<td><a href="${assetPrefix}diff/${change.diffPng}">差分图</a></td>',
        )
        ..writeln(
          '<td><a href="${assetPrefix}frame-${_pad(change.frame)}.png">原图</a></td>',
        )
        ..writeln('</tr>');
    }
    buffer.writeln('</table>');
  }

  buffer
    ..writeln(
      '<p class="note">抓帧会在每帧做一次 GPU 回读，帧率会低于正常渲染；'
      '「抓到 / 渲染」分开写，没抓到的帧不补。'
      '图像只落在 build/ 下，报告里只放链接，不进仓库。</p>',
    )
    ..writeln('</html>');
  return buffer.toString();
}

class _Tick {
  const _Tick(this.value, this.label);
  final double value;
  final String label;
}

List<_Tick> _ticks(double durationMs) {
  const step = 500.0;
  final ticks = <_Tick>[];
  for (var value = 0.0; value <= durationMs; value += step) {
    ticks.add(
      _Tick(durationMs == 0 ? 0 : value / durationMs * 100, '${value.toInt()}'),
    );
  }
  return ticks;
}
