import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show compute;

import 'package:image/image.dart' as img;

/// Deterministic, on-device sketch reconstruction. No remote AI service is used.
enum TraceCleanup { light, balanced, precision }

/// Conservative geometry classification produced by deterministic contour fitting.
enum TraceGeometry { freeform, circle, ellipse, line }

/// Adaptive route selected from the uploaded artwork's visual structure.
/// These labels describe the detected input; uncertain artwork still retains
/// its untouched raster reference for manual refinement.
enum LogoTraceStrategy {
  monochromeSilhouette,
  multicolorArtwork,
  transparentArtwork,
  highDetailArtwork,
  strokeArtwork,
}

class TraceSettings {
  const TraceSettings({
    this.cleanup = TraceCleanup.precision,
    this.thresholdBias = 0,
    this.minimumComponentRatio = 0.000001,
    this.nodeLimit = 1200,
    this.preserveThinLines = true,
  });

  final TraceCleanup cleanup;
  final int thresholdBias;
  final double minimumComponentRatio;
  final int nodeLimit;
  final bool preserveThinLines;

  double get simplifyTolerance => switch (cleanup) {
    TraceCleanup.light => 0.0035,
    TraceCleanup.balanced => 0.0018,
    TraceCleanup.precision => 0.00045,
  };
  int get morphologyRadius => switch (cleanup) {
    TraceCleanup.light => 1,
    TraceCleanup.balanced => 0,
    TraceCleanup.precision => 0,
  };
}

class TraceElement {
  const TraceElement({
    required this.points,
    this.subpaths = const [],
    required this.isLine,
    required this.pixelArea,
    required this.bounds,
    required this.closed,
    required this.color,
  });

  /// Coordinates remain in the original image's normalized coordinate space.
  final List<Offset> points;
  /// Additional closed contours, including enclosed transparent counters.
  /// The renderer must use an even-odd fill rule for compound geometry.
  final List<List<Offset>> subpaths;
  final bool isLine;
  final int pixelArea;
  final Rect bounds;
  final bool closed;
  /// Representative source color for this independently editable region.
  final Color color;
}

class TraceAnalysis {
  const TraceAnalysis({
    required this.elements,
    required this.imageWidth,
    required this.imageHeight,
    required this.threshold,
    required this.ignoredComponents,
    required this.strategy,
    required this.detectedColorBuckets,
    required this.hasTransparency,
  });

  final List<TraceElement> elements;
  final int imageWidth;
  final int imageHeight;
  final int threshold;
  final int ignoredComponents;
  final LogoTraceStrategy strategy;
  final int detectedColorBuckets;
  final bool hasTransparency;
}

/// Raster-to-vector analysis stages: background estimation, Otsu threshold,
/// small-gap closing, connected-component separation, contour tracing and
/// polygon simplification. Each connected component stays independently editable.
class IntelligentTraceEngine {
  /// Runs CPU-heavy raster analysis away from Flutter's UI isolate.
  /// This prevents the editor from appearing frozen while a logo is traced.
  static Future<TraceAnalysis> analyze(
    Uint8List bytes, {
    TraceSettings settings = const TraceSettings(),
    int maximumDimension = 1536,
  }) {
    return compute(
      _analyzeTracePayload,
      <String, Object?>{
        'bytes': bytes,
        'cleanup': settings.cleanup.name,
        'thresholdBias': settings.thresholdBias,
        'minimumComponentRatio': settings.minimumComponentRatio,
        'nodeLimit': settings.nodeLimit,
        'preserveThinLines': settings.preserveThinLines,
        'maximumDimension': maximumDimension,
      },
      debugLabel: 'VELTRIX logo vector analysis',
    );
  }

  /// Synchronous worker implementation. Only called inside compute().
  static TraceAnalysis _analyzeSync(
    Uint8List bytes, {
    required TraceSettings settings,
    required int maximumDimension,
  }) {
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

    final borderR = <int>[], borderG = <int>[], borderB = <int>[];
    for (var x = 0; x < w; x += math.max(1, w ~/ 64)) {
      for (final p in [source.getPixel(x, 0), source.getPixel(x, h - 1)]) {
        borderR.add(p.r.toInt()); borderG.add(p.g.toInt()); borderB.add(p.b.toInt());
      }
    }
    for (var y = 0; y < h; y += math.max(1, h ~/ 64)) {
      for (final p in [source.getPixel(0, y), source.getPixel(w - 1, y)]) {
        borderR.add(p.r.toInt()); borderG.add(p.g.toInt()); borderB.add(p.b.toInt());
      }
    }
    int median(List<int> values) { values.sort(); return values[values.length ~/ 2]; }
    final backgroundR = median(borderR), backgroundG = median(borderG), backgroundB = median(borderB);

    final values = List<int>.filled(count, 0);
    final histogram = List<int>.filled(256, 0);
    final colorBuckets = <int>{};
    var hasTransparency = false;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = source.getPixel(x, y);
        final alpha = p.a.toDouble();
        if (alpha < 250) hasTransparency = true;
        final dr = p.r.toDouble() - backgroundR;
        final dg = p.g.toDouble() - backgroundG;
        final db = p.b.toDouble() - backgroundB;
        final distance = math.sqrt(dr * dr + dg * dg + db * db) / math.sqrt(3);
        final v = (alpha < 16 ? 0 : distance).round().clamp(0, 255);
        values[y * w + x] = v;
        if (alpha >= 16) {
          histogram[v]++;
          colorBuckets.add(((p.r.toInt() >> 3) << 10) | ((p.g.toInt() >> 3) << 5) | (p.b.toInt() >> 3));
        }
      }
    }
    final threshold = (_otsu(histogram) + settings.thresholdBias).clamp(8, 180);
    var mask = List<bool>.generate(count, (i) => values[i] >= threshold);
    if (settings.morphologyRadius > 0) {
      mask = _closeSmallGaps(mask, w, h);
    }

    // Segment by both foreground coverage and source colour. A single
    // silhouette mask merges touching red/blue/letter regions into one path;
    // colour-aware connected components keep those regions independently editable.
    final labels = List<int>.filled(count, 0);
    final colorKeys = List<int>.filled(count, -1);
    for (var i = 0; i < count; i++) {
      if (!mask[i]) continue;
      final pixel = source.getPixel(i % w, i ~/ w);
      if (pixel.a < 16) continue;
      // 4 bits/channel suppresses tiny antialiasing noise while preserving
      // distinct logo fills and outlines as separate trace regions.
      colorKeys[i] = ((pixel.r.toInt() >> 4) << 8) |
          ((pixel.g.toInt() >> 4) << 4) | (pixel.b.toInt() >> 4);
    }
    final components = <List<int>>[];
    var label = 0;
    final queue = <int>[];
    for (var i = 0; i < count; i++) {
      if (colorKeys[i] < 0 || labels[i] != 0) continue;
      label++;
      final component = <int>[];
      queue..clear()..add(i);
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
            if (labels[next] == 0 && colorKeys[next] == colorKeys[current]) {
              labels[next] = label;
              queue.add(next);
            }
          }
        }
      }
      components.add(component);
    }

    // Keep every detected region. Sorting affects layer order only; it must
    // never discard logo details or disconnected elements.
    components.sort((a, b) => b.length.compareTo(a.length));
    final minArea = math.max(3, (count * settings.minimumComponentRatio).round());
    final backgroundBucket = ((backgroundR >> 3) << 10) |
        ((backgroundG >> 3) << 5) | (backgroundB >> 3);
    final foregroundColorCount = colorBuckets.where((bucket) => bucket != backgroundBucket).length;
    final strategy = hasTransparency
        ? LogoTraceStrategy.transparentArtwork
        : foregroundColorCount > 1
            ? LogoTraceStrategy.multicolorArtwork
            : LogoTraceStrategy.monochromeSilhouette;
    final elements = <TraceElement>[];
    // Reuse full-image work buffers across components. Allocating these for
    // every colour region caused large transient memory spikes on detailed logos.
    final holeLabels = List<int>.filled(count, 0);
    final holeVisited = Uint8List(count);
    var ignored = 0;
    for (var c = 0; c < components.length; c++) {
      final pixels = components[c];
      if (pixels.length < minArea) {
        ignored++;
        continue;
      }
      // Components are sorted by area after labeling, so their list index no longer
      // matches the original connected-component label stored in `labels`.
      // Use a pixel's preserved label or every sorted component traces as empty.
      final contour = _traceContour(labels, labels[pixels.first], w, h, pixels);
      if (contour.length < 3) {
        ignored++;
        continue;
      }
      // Recover enclosed negative-space islands (letter counters and symbol
      // cutouts) as additional contours instead of silently filling them.
      var componentMinX = w, componentMinY = h, componentMaxX = 0, componentMaxY = 0;
      for (final pixel in pixels) {
        final px = pixel % w, py = pixel ~/ w;
        componentMinX = math.min(componentMinX, px);
        componentMinY = math.min(componentMinY, py);
        componentMaxX = math.max(componentMaxX, px);
        componentMaxY = math.max(componentMaxY, py);
      }
      final holeContours = <List<Offset>>[];
      final visitedBackground = <int>[];
      for (var hy = componentMinY; hy <= componentMaxY; hy++) {
        for (var hx = componentMinX; hx <= componentMaxX; hx++) {
          final seed = hy * w + hx;
          if (mask[seed] || holeVisited[seed] != 0) continue;
          final holePixels = <int>[];
          final pending = <int>[seed];
          holeVisited[seed] = 1;
          visitedBackground.add(seed);
          var touchesBounds = false;
          for (var head = 0; head < pending.length; head++) {
            final current = pending[head];
            holePixels.add(current);
            final x = current % w, y = current ~/ w;
            if (x == componentMinX || x == componentMaxX ||
                y == componentMinY || y == componentMaxY) touchesBounds = true;
            for (final d in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
              final nx = x + d.$1, ny = y + d.$2;
              if (nx < componentMinX || nx > componentMaxX ||
                  ny < componentMinY || ny > componentMaxY) continue;
              final next = ny * w + nx;
              if (!mask[next] && holeVisited[next] == 0) {
                holeVisited[next] = 1;
                visitedBackground.add(next);
                pending.add(next);
              }
            }
          }
          if (!touchesBounds && holePixels.length >= 2) {
            for (final pixel in holePixels) holeLabels[pixel] = 1;
            final hole = _traceContour(holeLabels, 1, w, h, holePixels);
            if (hole.length >= 3) {
              holeContours.add(_simplifyClosed(
                hole, settings.simplifyTolerance * math.max(w, h)));
            }
            for (final pixel in holePixels) holeLabels[pixel] = 0;
          }
        }
      }
      // Clear only pixels visited for this component so overlapping bounds in
      // later components are still analysed independently.
      for (final pixel in visitedBackground) {
        holeVisited[pixel] = 0;
      }
      final simplified = _simplifyClosed(contour, settings.simplifyTolerance * math.max(w, h));
      final limited = _limitNodes(simplified, settings.nodeLimit);
      if (limited.length < 3) {
        ignored++;
        continue;
      }
      // Replace a hand-drawn oval only when the entire contour strongly
      // agrees with an ellipse. Ambiguous and intentionally asymmetric marks
      // remain untouched as freeform Bezier geometry.
      final lineFit = _recognizeStraightLine(pixels, w);
      final geometryFit = _recognizeGeometry(limited);
      final vectorPoints = lineFit?.points ?? geometryFit.points;
      var minX = w.toDouble(), minY = h.toDouble(), maxX = 0.0, maxY = 0.0;
      for (final p in vectorPoints) {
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
      var red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0;
      for (final pixel in pixels) {
        final sourcePixel = source.getPixel(pixel % w, pixel ~/ w);
        red += sourcePixel.r; green += sourcePixel.g; blue += sourcePixel.b; alpha += sourcePixel.a;
      }
      final averageColor = Color.fromARGB(
        (alpha / pixels.length).round().clamp(0, 255),
        (red / pixels.length).round().clamp(0, 255),
        (green / pixels.length).round().clamp(0, 255),
        (blue / pixels.length).round().clamp(0, 255),
      );
      final isLine = settings.preserveThinLines && lineFit != null;
      final lineStrokeWidth = lineFit == null
          ? 2.4
          : (lineFit.thickness * fitScale * 180).clamp(1.2, 18.0).toDouble();
      elements.add(TraceElement(
        points: vectorPoints.map((p) => Offset(
          offsetX + p.dx * fitScale,
          offsetY + p.dy * fitScale,
        )).toList(growable: false),
        subpaths: holeContours.map((path) => path.map((p) => Offset(
          offsetX + p.dx * fitScale,
          offsetY + p.dy * fitScale,
        )).toList(growable: false)).toList(growable: false),
        isLine: isLine,
        pixelArea: pixels.length,
        bounds: bounds,
        // Raster strokes are traced as closed filled silhouettes so their
        // original thickness is retained instead of dropping one contour side.
        closed: true,
        color: averageColor,
      ));
    }
    elements.sort((a, b) => b.pixelArea.compareTo(a.pixelArea));
    return TraceAnalysis(
      elements: elements,
      imageWidth: w,
      imageHeight: h,
      threshold: threshold,
      ignoredComponents: ignored,
      strategy: strategy,
      detectedColorBuckets: colorBuckets.length,
      hasTransparency: hasTransparency,
    );
  }

  /// Fits only clearly elongated, nearly straight connected components.
  /// Curved or ambiguous thin artwork remains a full closed contour.
  static ({List<Offset> points, double thickness})? _recognizeStraightLine(
    List<int> pixels,
    int width,
  ) {
    if (pixels.length < 5) return null;
    var meanX = 0.0, meanY = 0.0;
    for (final pixel in pixels) {
      meanX += pixel % width;
      meanY += pixel ~/ width;
    }
    meanX /= pixels.length;
    meanY /= pixels.length;
    var xx = 0.0, yy = 0.0, xy = 0.0;
    for (final pixel in pixels) {
      final dx = pixel % width - meanX;
      final dy = pixel ~/ width - meanY;
      xx += dx * dx;
      yy += dy * dy;
      xy += dx * dy;
    }
    xx /= pixels.length;
    yy /= pixels.length;
    xy /= pixels.length;
    final angle = .5 * math.atan2(2 * xy, xx - yy);
    final ux = math.cos(angle), uy = math.sin(angle);
    final vx = -uy, vy = ux;
    var minAlong = double.infinity, maxAlong = -double.infinity;
    var minAcross = double.infinity, maxAcross = -double.infinity;
    var acrossSquared = 0.0;
    for (final pixel in pixels) {
      final dx = pixel % width - meanX;
      final dy = pixel ~/ width - meanY;
      final along = dx * ux + dy * uy;
      final across = dx * vx + dy * vy;
      minAlong = math.min(minAlong, along);
      maxAlong = math.max(maxAlong, along);
      minAcross = math.min(minAcross, across);
      maxAcross = math.max(maxAcross, across);
      acrossSquared += across * across;
    }
    final length = maxAlong - minAlong;
    final thickness = maxAcross - minAcross + 1;
    final rmsAcross = math.sqrt(acrossSquared / pixels.length);
    if (length < 8 || length / math.max(1, thickness) < 5 ||
        rmsAcross > math.max(1.25, thickness * .24)) {
      return null;
    }
    return (
      points: <Offset>[
        Offset(meanX + ux * minAlong, meanY + uy * minAlong),
        Offset(meanX + ux * maxAlong, meanY + uy * maxAlong),
      ],
      thickness: thickness,
    );
  }

  /// Fits circles/ellipses conservatively using normalized radial residual.
  /// A low residual is required so asymmetric logos are never forced into
  /// symmetric geometry merely to make them look cleaner.
  static ({List<Offset> points, TraceGeometry geometry}) _recognizeGeometry(
    List<Offset> contour,
  ) {
    if (contour.length < 12) {
      return (points: contour, geometry: TraceGeometry.freeform);
    }
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final point in contour) {
      minX = math.min(minX, point.dx);
      minY = math.min(minY, point.dy);
      maxX = math.max(maxX, point.dx);
      maxY = math.max(maxY, point.dy);
    }
    final rx = (maxX - minX) / 2, ry = (maxY - minY) / 2;
    if (rx < 2 || ry < 2) {
      return (points: contour, geometry: TraceGeometry.freeform);
    }
    final center = Offset((minX + maxX) / 2, (minY + maxY) / 2);
    var totalError = 0.0, maximumError = 0.0;
    for (final point in contour) {
      final nx = (point.dx - center.dx) / rx;
      final ny = (point.dy - center.dy) / ry;
      final error = (math.sqrt(nx * nx + ny * ny) - 1).abs();
      totalError += error;
      maximumError = math.max(maximumError, error);
    }
    final meanError = totalError / contour.length;
    if (meanError > .035 || maximumError > .105) {
      return (points: contour, geometry: TraceGeometry.freeform);
    }
    final isCircle = (rx - ry).abs() / math.max(rx, ry) < .035;
    final points = List<Offset>.generate(64, (index) {
      final angle = index * math.pi * 2 / 64;
      return Offset(
        center.dx + rx * math.cos(angle),
        center.dy + ry * math.sin(angle),
      );
    }, growable: false);
    return (
      points: points,
      geometry: isCircle ? TraceGeometry.circle : TraceGeometry.ellipse,
    );
  }

  static int _otsu(List<int> histogram) {
    final total = histogram.fold<int>(0, (a, b) => a + b);
    if (total == 0) return 24;
    var sum = 0.0;
    for (var i = 0; i < 256; i++) { 
      sum += i * histogram[i];
    }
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
      if (contour.length > componentPixels.length * 2 + 16) break;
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
    final simplifiedFirst = _rdp(firstHalf, tolerance);
    final simplifiedSecond = _rdp(secondHalf, tolerance);
    final merged = <Offset>[
      ...simplifiedFirst,
      ...simplifiedSecond.skip(1).take(math.max(0, simplifiedSecond.length - 2)),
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

/// Top-level isolate entry point: the message contains only sendable values.
TraceAnalysis _analyzeTracePayload(Map<String, Object?> payload) {
  final cleanupName = payload['cleanup'] as String? ?? TraceCleanup.balanced.name;
  final cleanup = TraceCleanup.values.firstWhere(
    (value) => value.name == cleanupName,
    orElse: () => TraceCleanup.balanced,
  );
  final settings = TraceSettings(
    cleanup: cleanup,
    thresholdBias: payload['thresholdBias'] as int? ?? 0,
    minimumComponentRatio:
        (payload['minimumComponentRatio'] as num?)?.toDouble() ?? 0.000001,
    nodeLimit: payload['nodeLimit'] as int? ?? 1200,
    preserveThinLines: payload['preserveThinLines'] as bool? ?? true,
  );
  return IntelligentTraceEngine._analyzeSync(
    payload['bytes'] as Uint8List,
    settings: settings,
    maximumDimension: payload['maximumDimension'] as int? ?? 1536,
  );
}
