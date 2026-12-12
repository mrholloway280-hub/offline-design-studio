import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;

/// Deterministic, on-device sketch reconstruction. No remote AI service is used.
enum TraceCleanup { light, balanced, precision }

class TraceSettings {
  const TraceSettings({
    this.cleanup = TraceCleanup.balanced,
    this.thresholdBias = 0,
    this.minimumComponentRatio = 0.000025,
    this.nodeLimit = 180,
    this.preserveThinLines = true,
  });

  final TraceCleanup cleanup;
  final int thresholdBias;
  final double minimumComponentRatio;
  final int nodeLimit;
  final bool preserveThinLines;

  double get simplifyTolerance => switch (cleanup) {
    TraceCleanup.light => 0.0018,
    TraceCleanup.balanced => 0.0035,
    TraceCleanup.precision => 0.006,
  };
  int get morphologyRadius => switch (cleanup) {
    TraceCleanup.light => 0,
    TraceCleanup.balanced => 1,
    TraceCleanup.precision => 1,
  };
}

class TraceElement {
  const TraceElement({
    required this.points,
    required this.isLine,
    required this.pixelArea,
    required this.bounds,
    required this.closed,
  });

  /// Coordinates remain in the original image's normalized coordinate space.
  final List<Offset> points;
  final bool isLine;
  final int pixelArea;
  final Rect bounds;
  final bool closed;
}

class TraceAnalysis {
  const TraceAnalysis({
    required this.elements,
    required this.imageWidth,
    required this.imageHeight,
    required this.threshold,
    required this.ignoredComponents,
  });

  final List<TraceElement> elements;
  final int imageWidth;
  final int imageHeight;
  final int threshold;
  final int ignoredComponents;
}

/// Raster-to-vector analysis stages: background estimation, Otsu threshold,
/// small-gap closing, connected-component separation, contour tracing and
/// polygon simplification. Each connected component stays independently editable.
class IntelligentTraceEngine {
  static Future<TraceAnalysis> analyze(
    Uint8List bytes, {
    TraceSettings settings = const TraceSettings(),
    int maximumDimension = 768,
  }) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Unsupported or damaged image.');
    final source = math.max(decoded.width, decoded.height) > maximumDimension
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height
                ? maximumDimension
                : null,
            height: decoded.height > decoded.width
                ? maximumDimension
                : null,
            interpolation: img.Interpolation.average,
          )
        : decoded;
    final w = source.width, h = source.height, count = w * h;
    if (count == 0) throw const FormatException('The image is empty.');

    final border = <int>[];
    for (var x = 0; x < w; x += math.max(1, w ~/ 64)) {
      border.add(_luma(source.getPixel(x, 0)));
      border.add(_luma(source.getPixel(x, h - 1)));
    }
    for (var y = 0; y < h; y += math.max(1, h ~/ 64)) {
      border.add(_luma(source.getPixel(0, y)));
      border.add(_luma(source.getPixel(w - 1, y)));
    }
    border.sort();
    final background = border[border.length ~/ 2];

    final values = List<int>.filled(count, 0);
    final histogram = List<int>.filled(256, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = source.getPixel(x, y);
        final alpha = p.a.toDouble();
        final distance = ( _luma(p) - background ).abs();
        final v = (alpha < 16 ? 0 : distance).round().clamp(0, 255);
        values[y * w + x] = v;
        if (alpha >= 16) histogram[v]++;
      }
    }
    final threshold = (_otsu(histogram) + settings.thresholdBias).clamp(8, 180);
    var mask = List<bool>.generate(count, (i) => values[i] >= threshold);
    if (settings.morphologyRadius > 0) {
      mask = _closeSmallGaps(mask, w, h);
    }

    final labels = List<int>.filled(count, 0);
    final components = <List<int>>[];
    var label = 0;
    final queue = <int>[];
    for (var i = 0; i < count; i++) {
      if (!mask[i] || labels[i] != 0) continue;
      label++;
      final component = <int>[];
      queue
        ..clear()
        ..add(i);
      labels[i] = label;
      var head = 0;
      while (head < queue.length) {
        final current = queue[head++];
        component.add(current);
        final x = current % w, y = current ~/ w;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = x + dx, ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
            final next = ny * w + nx;
            if (mask[next] && labels[next] == 0) {
              labels[next] = label;
              queue.add(next);
            }
          }
        }
      }
      components.add(component);
    }

    final minArea = math.max(3, (count * settings.minimumComponentRatio).round());
    final elements = <TraceElement>[];
    var ignored = 0;
    for (var c = 0; c < components.length; c++) {
      final pixels = components[c];
      if (pixels.length < minArea) {
        ignored++;
        continue;
      }
      final contour = _traceContour(labels, c + 1, w, h, pixels);
      if (contour.length < 3) {
        ignored++;
        continue;
      }
      final simplified = _simplifyClosed(contour, settings.simplifyTolerance * math.max(w, h));
      final limited = _limitNodes(simplified, settings.nodeLimit);
      if (limited.length < 3) {
        ignored++;
        continue;
      }
      var minX = w.toDouble(), minY = h.toDouble(), maxX = 0.0, maxY = 0.0;
      for (final p in limited) {
        minX = math.min(minX, p.dx);
        minY = math.min(minY, p.dy);
        maxX = math.max(maxX, p.dx);
        maxY = math.max(maxY, p.dy);
      }
      // Fit the full source image into the square Bezier layer without
      // distorting its aspect ratio; disconnected paths share this transform.
      final fitScale = math.min(.88 / w, .88 / h);
      final offsetX = (1 - w * fitScale) / 2;
      final offsetY = (1 - h * fitScale) / 2;
      final bounds = Rect.fromLTRB(
        offsetX + minX * fitScale,
        offsetY + minY * fitScale,
        offsetX + maxX * fitScale,
        offsetY + maxY * fitScale,
      );
      final aspect = (maxX - minX + 1) / math.max(1, maxY - minY + 1);
      final isLine = settings.preserveThinLines &&
          (aspect > 7 || aspect < 1 / 7 || pixels.length < (maxX - minX + maxY - minY) * 1.8);
      elements.add(TraceElement(
        points: limited.map((p) => Offset(
          offsetX + p.dx * fitScale,
          offsetY + p.dy * fitScale,
        )).toList(growable: false),
        isLine: isLine,
        pixelArea: pixels.length,
        bounds: bounds,
        // Raster strokes are traced as closed filled silhouettes so their
        // original thickness is retained instead of dropping one contour side.
        closed: true,
      ));
    }
    elements.sort((a, b) => b.pixelArea.compareTo(a.pixelArea));
    return TraceAnalysis(
      elements: elements,
      imageWidth: w,
      imageHeight: h,
      threshold: threshold,
      ignoredComponents: ignored,
    );
  }

  static int _luma(img.Pixel p) =>
      (0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b).round().clamp(0, 255);

  static int _otsu(List<int> histogram) {
    final total = histogram.fold<int>(0, (a, b) => a + b);
    if (total == 0) return 24;
    var sum = 0.0;
    for (var i = 0; i < 256; i++) sum += i * histogram[i];
    var backgroundWeight = 0, backgroundSum = 0.0, best = -1.0, threshold = 24;
    for (var i = 0; i < 256; i++) {
      backgroundWeight += histogram[i];
      if (backgroundWeight == 0) continue;
      final foregroundWeight = total - backgroundWeight;
      if (foregroundWeight == 0) break;
      backgroundSum += i * histogram[i];
      final meanA = backgroundSum / backgroundWeight;
      final meanB = (sum - backgroundSum) / foregroundWeight;
      final variance = backgroundWeight * foregroundWeight * math.pow(meanA - meanB, 2);
      if (variance > best) {
        best = variance.toDouble();
        threshold = i;
      }
    }
    return (threshold * .82).round();
  }

  static List<bool> _closeSmallGaps(List<bool> source, int w, int h) {
    final dilated = List<bool>.filled(source.length, false);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var hit = false;
        for (var dy = -1; dy <= 1 && !hit; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final nx = x + dx, ny = y + dy;
            if (nx >= 0 && ny >= 0 && nx < w && ny < h && source[ny * w + nx]) {
              hit = true;
              break;
            }
          }
        }
        dilated[y * w + x] = hit;
      }
    }
    final result = List<bool>.filled(source.length, false);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var all = true;
        for (var dy = -1; dy <= 1 && all; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final nx = x + dx, ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= w || ny >= h || !dilated[ny * w + nx]) {
              all = false;
              break;
            }
          }
        }
        result[y * w + x] = all;
      }
    }
    return result;
  }

  static List<Offset> _traceContour(List<int> labels, int target, int w, int h, List<int> componentPixels) {
    const dirs = <Offset>[
      Offset(0, -1), Offset(1, -1), Offset(1, 0), Offset(1, 1),
      Offset(0, 1), Offset(-1, 1), Offset(-1, 0), Offset(-1, -1),
    ];
    bool inside(int x, int y) =>
        x >= 0 && y >= 0 && x < w && y < h && labels[y * w + x] == target;
    var start = -1;
    var startX = w, startY = h;
    for (final pixel in componentPixels) {
      final x = pixel % w, y = pixel ~/ w;
      if (y < startY || (y == startY && x < startX)) {
        start = pixel;
        startX = x;
        startY = y;
      }
    }
    if (start < 0 || !inside(startX, startY)) return const [];
    var current = Offset((start % w).toDouble(), (start ~/ w).toDouble());
    var back = Offset(current.dx - 1, current.dy);
    final first = current;
    final contour = <Offset>[];
    var guard = 0;
    do {
      contour.add(current);
      final bx = back.dx.toInt() - current.dx.toInt();
      final by = back.dy.toInt() - current.dy.toInt();
      var backIndex = dirs.indexWhere((d) => d.dx.toInt() == bx && d.dy.toInt() == by);
      if (backIndex < 0) backIndex = 6;
      var found = false;
      for (var step = 1; step <= 8; step++) {
        final index = (backIndex + step) % 8;
        final d = dirs[index];
        final nx = current.dx.toInt() + d.dx.toInt();
        final ny = current.dy.toInt() + d.dy.toInt();
        if (inside(nx, ny)) {
          final previous = dirs[(index + 7) % 8];
          back = Offset(current.dx + previous.dx, current.dy + previous.dy);
          current = Offset(nx.toDouble(), ny.toDouble());
          found = true;
          break;
        }
      }
      if (!found) break;
      guard++;
    } while (!(current == first && guard > 1) && guard < labels.length);
    return contour;
  }

  static List<Offset> _simplifyClosed(List<Offset> points, double tolerance) {
    if (points.length <= 4) return points;
    var farthest = 1, maxDistance = -1.0;
    for (var i = 1; i < points.length; i++) {
      final d = (points[i] - points.first).distanceSquared;
      if (d > maxDistance) {
        maxDistance = d;
        farthest = i;
      }
    }
    final firstHalf = points.sublist(0, farthest + 1);
    final secondHalf = <Offset>[...points.sublist(farthest), points.first];
    final merged = <Offset>[
      ..._rdp(firstHalf, tolerance),
      ..._rdp(secondHalf, tolerance).skip(1).take(math.max(0, _rdp(secondHalf, tolerance).length - 2)),
    ];
    return merged.length < 3 ? points : merged;
  }

  static List<Offset> _rdp(List<Offset> points, double epsilon) {
    if (points.length < 3) return points;
    var maxDistance = 0.0, index = 0;
    final a = points.first, b = points.last;
    for (var i = 1; i < points.length - 1; i++) {
      final distance = _distanceToSegment(points[i], a, b);
      if (distance > maxDistance) {
        maxDistance = distance;
        index = i;
      }
    }
    if (maxDistance <= epsilon) return [a, b];
    final left = _rdp(points.sublist(0, index + 1), epsilon);
    final right = _rdp(points.sublist(index), epsilon);
    return [...left.take(left.length - 1), ...right];
  }

  static double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final length = ab.distanceSquared;
    if (length == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / length).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  static List<Offset> _limitNodes(List<Offset> points, int limit) {
    if (points.length <= limit || limit < 4) return points;
    final stride = points.length / limit;
    return List.generate(limit, (i) => points[(i * stride).floor()]);
  }
}
