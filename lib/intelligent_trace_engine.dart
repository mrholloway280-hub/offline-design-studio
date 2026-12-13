import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show compute;

import 'package:image/image.dart' as img;
import 'bezier_engine.dart';

/// Deterministic, on-device sketch reconstruction. No remote AI service is used.
enum TraceCleanup { light, balanced, precision }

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
    this.nodeLimit = 1 << 30,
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
    required this.nodes,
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
  /// Full-detail editable anchors reconstructed on the tracing worker isolate.
  final List<BezierNode> nodes;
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
    int maximumDimension = 0,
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
    final source = maximumDimension > 0 && math.max(decoded.width, decoded.height) > maximumDimension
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

    // Sketch tracing follows the drawing's actual foreground silhouette.
    // Do not split antialiased pencil/ink strokes into thousands of tiny
    // colour-bucket fragments: that is slow and creates false vector pieces.
    // Adjacent foreground pixels form one connected drawing region regardless
    // of their slightly different sampled RGB values. Source colours are still
    // measured per region below for editable vector styling.
    final labels = List<int>.filled(count, 0);
    final components = <List<int>>[];
    var label = 0;
    for (var i = 0; i < count; i++) {
      if (!mask[i] || labels[i] != 0) continue;
      label++;
      // Reuse the component list as the BFS queue to avoid duplicate memory.
      // Connectivity is colour-aware: touching red and blue artwork must remain
      // two independently editable vectors. Compare each candidate to the
      // component's seed colour (not only its neighbour) so gradual antialiasing
      // cannot drift across a colour boundary and merge separate logo regions.
      final seedPixel = source.getPixel(i % w, i ~/ w);
      final seedR = seedPixel.r.toDouble();
      final seedG = seedPixel.g.toDouble();
      final seedB = seedPixel.b.toDouble();
      const colorDistanceLimitSquared = 125 * 125;
      final component = <int>[i];
      labels[i] = label;
      var head = 0;
      while (head < component.length) {
        final current = component[head++];
        final x = current % w, y = current ~/ w;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = x + dx, ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
            final next = ny * w + nx;
            if (labels[next] != 0 || !mask[next]) continue;
            final candidate = source.getPixel(nx, ny);
            final dr = candidate.r.toDouble() - seedR;
            final dg = candidate.g.toDouble() - seedG;
            final db = candidate.b.toDouble() - seedB;
            if (dr * dr + dg * dg + db * db <= colorDistanceLimitSquared) {
              labels[next] = label;
              component.add(next);
            }
          }
        }
      }
      components.add(component);
    }

    // Keep every detected stroke/region, including tiny disconnected sketch
    // marks. No minimum-area pruning is applied to source drawing details.
    components.sort((a, b) => b.length.compareTo(a.length));
    final minArea = 1;
    final backgroundBucket = ((backgroundR >> 3) << 10) |
        ((backgroundG >> 3) << 5) | (backgroundB >> 3);
    final foregroundColorCount = colorBuckets.where((bucket) => bucket != backgroundBucket).length;
    final strategy = hasTransparency
        ? LogoTraceStrategy.transparentArtwork
        : foregroundColorCount > 1
            ? LogoTraceStrategy.multicolorArtwork
            : LogoTraceStrategy.monochromeSilhouette;
    // Find enclosed negative-space regions once for the whole image.
    // The old implementation rescanned each component's entire bounding box;
    // on multicolour/high-detail logos this became O(component-count * image-area).
    // A single global flood fill is O(image-area), regardless of component count.
    final holesByLabel = <int, List<List<Offset>>>{};
    final holeVisited = Uint8List(count);
    final holeLabels = List<int>.filled(count, 0);
    for (var seed = 0; seed < count; seed++) {
      if (mask[seed] || holeVisited[seed] != 0) continue;
      final holePixels = <int>[seed];
      holeVisited[seed] = 1;
      var touchesImageEdge = false;
      final boundaryCounts = <int, int>{};
      for (var head = 0; head < holePixels.length; head++) {
        final current = holePixels[head];
        final x = current % w, y = current ~/ w;
        if (x == 0 || y == 0 || x == w - 1 || y == h - 1) {
          touchesImageEdge = true;
        }
        for (final d in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
          final nx = x + d.$1, ny = y + d.$2;
          if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
          final next = ny * w + nx;
          if (mask[next]) {
            final adjacentLabel = labels[next];
            if (adjacentLabel > 0) {
              boundaryCounts[adjacentLabel] =
                  (boundaryCounts[adjacentLabel] ?? 0) + 1;
            }
          } else if (holeVisited[next] == 0) {
            holeVisited[next] = 1;
            holePixels.add(next);
          }
        }
      }
      if (!touchesImageEdge && holePixels.length >= 2 && boundaryCounts.isNotEmpty) {
        var ownerLabel = 0;
        var strongestBoundary = -1;
        for (final entry in boundaryCounts.entries) {
          if (entry.value > strongestBoundary) {
            ownerLabel = entry.key;
            strongestBoundary = entry.value;
          }
        }
        for (final pixel in holePixels) {
          holeLabels[pixel] = 1;
        }
        final hole = _traceContour(holeLabels, 1, w, h, holePixels);
        if (hole.length >= 3) {
          holesByLabel.putIfAbsent(ownerLabel, () => <List<Offset>>[]).add(hole);
        }
        for (final pixel in holePixels) {
          holeLabels[pixel] = 0;
        }
      }
    }

    final elements = <TraceElement>[];
    var ignored = 0;
    for (var c = 0; c < components.length; c++) {
      final pixels = components[c];
      if (pixels.length < minArea) {
        ignored++;
        continue;
      }
      // Sorting changes list order, not the original pixel label.
      final componentLabel = labels[pixels.first];
      final contour = _traceContour(labels, componentLabel, w, h, pixels);
      if (contour.length < 3) {
        ignored++;
        continue;
      }
      final holeContours = holesByLabel[componentLabel] ?? const <List<Offset>>[];
      final fullContour = contour;
      if (fullContour.length < 3) {
        ignored++;
        continue;
      }
      var minX = w.toDouble(), minY = h.toDouble(), maxX = 0.0, maxY = 0.0;
      for (final p in fullContour) {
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
      final aspect = (maxX - minX + 1) / math.max(1, maxY - minY + 1);
      final isLine = settings.preserveThinLines &&
          (aspect > 7 || aspect < 1 / 7 || pixels.length < (maxX - minX + maxY - minY) * 1.8);
      final normalizedPoints = fullContour.map((p) => Offset(
        offsetX + p.dx * fitScale,
        offsetY + p.dy * fitScale,
      )).toList(growable: false);
      elements.add(TraceElement(
        points: normalizedPoints,
        nodes: BezierEngine.reconstructNodes(normalizedPoints, closed: true),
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
    nodeLimit: payload['nodeLimit'] as int? ?? (1 << 30),
    preserveThinLines: payload['preserveThinLines'] as bool? ?? true,
  );
  return IntelligentTraceEngine._analyzeSync(
    payload['bytes'] as Uint8List,
    settings: settings,
    maximumDimension: payload['maximumDimension'] as int? ?? 0,
  );
}
