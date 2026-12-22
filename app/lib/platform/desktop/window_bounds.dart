// 窗口位置与大小记录的格式与校验。 见 docs/openspec/changes/app-start/design.md$10
import 'dart:convert';
import 'dart:ui' show Rect, Size;

const windowBoundsKey = 'window.bounds';
const windowBoundsDomain = 'window';
const windowBoundsVersion = 1;
const defaultWindowSize = Size(1200, 800);
const minimumWindowSize = Size(320, 240);

class WindowBounds {
  const WindowBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.maximized = false,
  });

  factory WindowBounds.fromRect(Rect rect, {bool maximized = false}) =>
      WindowBounds(
        x: rect.left,
        y: rect.top,
        width: rect.width,
        height: rect.height,
        maximized: maximized,
      );

  final double x;
  final double y;
  final double width;
  final double height;
  final bool maximized;

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  bool get isUsable =>
      x.isFinite &&
      y.isFinite &&
      width.isFinite &&
      height.isFinite &&
      width >= minimumWindowSize.width &&
      height >= minimumWindowSize.height;

  String encode() => jsonEncode({
    'version': windowBoundsVersion,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'maximized': maximized,
  });

  static WindowBounds? decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['version'] != windowBoundsVersion) return null;
      final x = decoded['x'];
      final y = decoded['y'];
      final width = decoded['width'];
      final height = decoded['height'];
      final maximized = decoded['maximized'];
      if (x is! num || y is! num || width is! num || height is! num) {
        return null;
      }
      if (maximized != null && maximized is! bool) return null;
      final bounds = WindowBounds(
        x: x.toDouble(),
        y: y.toDouble(),
        width: width.toDouble(),
        height: height.toDouble(),
        maximized: maximized == true,
      );
      return bounds.isUsable ? bounds : null;
    } on FormatException {
      return null;
    }
  }
}

WindowBounds? fitWindowBounds(WindowBounds saved, List<Rect> workAreas) {
  if (!saved.isUsable) return null;
  final areas = workAreas
      .where((area) => area.width > 0 && area.height > 0)
      .toList(growable: false);
  if (areas.isEmpty) return null;

  final savedRect = saved.rect;
  Rect? target;
  var bestOverlap = -1.0;
  for (final area in areas) {
    final overlap = savedRect.intersect(area);
    final overlapArea = overlap.width > 0 && overlap.height > 0
        ? overlap.width * overlap.height
        : 0.0;
    if (overlapArea > bestOverlap) {
      bestOverlap = overlapArea;
      target = area;
    }
  }
  if (bestOverlap <= 0) {
    var bestDistance = double.infinity;
    for (final area in areas) {
      final dx = savedRect.left > area.right
          ? savedRect.left - area.right
          : savedRect.right < area.left
          ? area.left - savedRect.right
          : 0.0;
      final dy = savedRect.top > area.bottom
          ? savedRect.top - area.bottom
          : savedRect.bottom < area.top
          ? area.top - savedRect.bottom
          : 0.0;
      final distance = dx * dx + dy * dy;
      if (distance < bestDistance) {
        bestDistance = distance;
        target = area;
      }
    }
  }

  final area = target!;
  final width = saved.width > area.width ? area.width : saved.width;
  final height = saved.height > area.height ? area.height : saved.height;
  return WindowBounds(
    x: _clamp(saved.x, area.left, area.right - width),
    y: _clamp(saved.y, area.top, area.bottom - height),
    width: width,
    height: height,
    maximized: saved.maximized,
  );
}

double _clamp(double value, double min, double max) =>
    max <= min ? min : value.clamp(min, max).toDouble();
