import 'dart:math' as math;

import 'creative_intelligence.dart';

class DesignEchoVariant {
  const DesignEchoVariant(this.name, this.description, this.objects);
  final String name;
  final String description;
  final List<CreativeObjectSnapshot> objects;
}

class DesignEchoEngine {
  const DesignEchoEngine();

  List<DesignEchoVariant> generate(List<CreativeObjectSnapshot> source) {
    final visible = source.where((o) => o.visible).toList();
    if (visible.isEmpty) return const [];
    final sorted = [...visible]..sort((a, b) => b.area.compareTo(a.area));
    final byTop = [...visible]..sort((a, b) => a.top.compareTo(b.top));
    final centered = <CreativeObjectSnapshot>[];
    for (var i = 0; i < sorted.length; i++) {
      final o = sorted[i];
      final y = sorted.length == 1 ? .5 : (.18 + i * (.64 / math.max(1, sorted.length - 1))).clamp(.12, .88).toDouble();
      centered.add(_move(o, .5, y));
    }
    final editorial = <CreativeObjectSnapshot>[];
    for (var i = 0; i < byTop.length; i++) {
      final o = byTop[i];
      editorial.add(_move(o, byTop.length == 1 ? .5 : .12 + o.width / 2,
        (byTop.length == 1 ? .5 : .16 + i * (.68 / (byTop.length - 1))).clamp(.08, .92).toDouble()));
    }
    final balanced = <CreativeObjectSnapshot>[];
    for (var i = 0; i < visible.length; i++) {
      final o = visible[i];
      final column = i.isEven ? .34 : .66;
      final row = (i ~/ 2);
      balanced.add(_move(o, visible.length == 1 ? .5 : column,
        (visible.length == 1 ? .5 : .22 + row * .25).clamp(.1, .9).toDouble()));
    }
    return [
      DesignEchoVariant('Centered hierarchy', 'Prioritizes the largest object and builds a centered vertical reading stack.', List.unmodifiable(centered)),
      DesignEchoVariant('Editorial alignment', 'Creates a left-aligned editorial column with consistent outer margins.', List.unmodifiable(editorial)),
      DesignEchoVariant('Balanced columns', 'Distributes objects across two visual columns while preserving their scale.', List.unmodifiable(balanced)),
    ];
  }

  CreativeObjectSnapshot _move(CreativeObjectSnapshot o, double centerX, double centerY) =>
      CreativeObjectSnapshot(
        id: o.id, name: o.name, kind: o.kind,
        left: (centerX - o.width / 2).clamp(0.0, 1.0 - o.width).toDouble(),
        top: (centerY - o.height / 2).clamp(0.0, 1.0 - o.height).toDouble(),
        width: o.width, height: o.height, colorArgb: o.colorArgb,
        text: o.text, fontSize: o.fontSize, visible: o.visible, locked: o.locked,
      );
}

class VoidRegion {
  const VoidRegion({required this.left, required this.top, required this.width, required this.height});
  final double left;
  final double top;
  final double width;
  final double height;
  double get area => width * height;
}

class VoidArchitectReport {
  const VoidArchitectReport(this.regions, this.occupiedRatio);
  final List<VoidRegion> regions;
  final double occupiedRatio;
}

class VoidArchitectEngine {
  const VoidArchitectEngine();

  VoidArchitectReport analyze(List<CreativeObjectSnapshot> objects) {
    final visible = objects.where((o) => o.visible && o.width > 0 && o.height > 0).toList();
    final occupied = visible.fold<double>(0, (sum, o) => sum + o.area).clamp(0.0, 1.0).toDouble();
    final xs = <double>{0, 1};
    final ys = <double>{0, 1};
    for (final o in visible) {
      xs.add(o.left.clamp(0.0, 1.0).toDouble());
      xs.add(o.right.clamp(0.0, 1.0).toDouble());
      ys.add(o.top.clamp(0.0, 1.0).toDouble());
      ys.add(o.bottom.clamp(0.0, 1.0).toDouble());
    }
    final x = xs.toList()..sort();
    final y = ys.toList()..sort();
    final candidates = <VoidRegion>[];
    // Sweep every pair of horizontal boundaries, then find the vertical gaps
    // not occupied by any object crossing that span. This is O(n^3 log n),
    // rather than enumerating every possible four-edge rectangle (O(n^4)).
    for (var l = 0; l < x.length - 1; l++) {
      for (var r = l + 1; r < x.length; r++) {
        final left = x[l], right = x[r];
        if (right - left < .02) continue;
        final blockers = visible.where((o) =>
          o.left < right - 1e-9 && o.right > left + 1e-9).toList()
          ..sort((a, b) => a.top.compareTo(b.top));
        var cursor = 0.0;
        for (final blocker in blockers) {
          final top = blocker.top.clamp(0.0, 1.0).toDouble();
          final bottom = blocker.bottom.clamp(0.0, 1.0).toDouble();
          if (top > cursor) {
            final region = VoidRegion(left: left, top: cursor,
              width: right - left, height: top - cursor);
            if (region.area >= .008) candidates.add(region);
          }
          if (bottom > cursor) cursor = bottom;
          if (cursor >= 1) break;
        }
        if (cursor < 1) {
          final region = VoidRegion(left: left, top: cursor,
            width: right - left, height: 1 - cursor);
          if (region.area >= .008) candidates.add(region);
        }
      }
    }
    candidates.sort((a, b) => b.area.compareTo(a.area));
    final chosen = <VoidRegion>[];
    for (final candidate in candidates) {
      final overlaps = chosen.any((r) =>
        candidate.left < r.left + r.width && candidate.left + candidate.width > r.left &&
        candidate.top < r.top + r.height && candidate.top + candidate.height > r.top);
      if (!overlaps) chosen.add(candidate);
      if (chosen.length == 6) break;
    }
    return VoidArchitectReport(List.unmodifiable(chosen), occupied);
  }
}

class FormulaZeroEngine {
  const FormulaZeroEngine();

  List<OffsetPoint> simplifyGesture(List<OffsetPoint> points, {double tolerance = .012}) {
    if (points.length < 3) return List.unmodifiable(points);
    final keep = List<bool>.filled(points.length, false);
    keep[0] = true;
    keep[points.length - 1] = true;
    void simplify(int start, int end) {
      if (end <= start + 1) return;
      final a = points[start], b = points[end];
      final dx = b.x - a.x, dy = b.y - a.y;
      final lengthSquared = dx * dx + dy * dy;
      var maxDistance = -1.0;
      var index = -1;
      for (var i = start + 1; i < end; i++) {
        final p = points[i];
        final t = lengthSquared == 0 ? 0.0 : (((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared).clamp(0.0, 1.0);
        final px = a.x + t * dx, py = a.y + t * dy;
        final distance = math.sqrt(math.pow(p.x - px, 2) + math.pow(p.y - py, 2));
        if (distance > maxDistance) { maxDistance = distance; index = i; }
      }
      if (maxDistance > tolerance && index > start) {
        keep[index] = true;
        simplify(start, index);
        simplify(index, end);
      }
    }
    simplify(0, points.length - 1);
    return List.unmodifiable([for (var i = 0; i < points.length; i++) if (keep[i]) points[i]]);
  }
}

class OffsetPoint {
  const OffsetPoint(this.x, this.y);
  final double x;
  final double y;
}

class ObjectRelationship {
  const ObjectRelationship(this.firstId, this.secondId, this.type, this.strength);
  final int firstId;
  final int secondId;
  final String type;
  final double strength;
}

class ObjectDnaReport {
  const ObjectDnaReport(this.relationships, this.isolatedObjectIds);
  final List<ObjectRelationship> relationships;
  final List<int> isolatedObjectIds;
}

class ObjectDnaEngine {
  const ObjectDnaEngine();

  ObjectDnaReport analyze(List<CreativeObjectSnapshot> objects) {
    final visible = objects.where((o) => o.visible).toList();
    final relations = <ObjectRelationship>[];
    final connected = <int>{};
    for (var i = 0; i < visible.length; i++) {
      for (var j = i + 1; j < visible.length; j++) {
        final a = visible[i], b = visible[j];
        final dx = ((a.left + a.width / 2) - (b.left + b.width / 2)).abs();
        final dy = ((a.top + a.height / 2) - (b.top + b.height / 2)).abs();
        final overlapW = math.max(0.0, math.min(a.right, b.right) - math.max(a.left, b.left));
        final overlapH = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
        final overlap = overlapW * overlapH;
        String? type;
        double strength = 0;
        if (overlap > .002) { type = 'Overlap / stack'; strength = (overlap / math.max(.001, math.min(a.area, b.area))).clamp(0.0, 1.0).toDouble(); }
        else if (dx < .025) { type = 'Shared vertical axis'; strength = (1 - dx / .025).toDouble(); }
        else if (dy < .025) { type = 'Shared horizontal axis'; strength = (1 - dy / .025).toDouble(); }
        else if (math.sqrt(dx * dx + dy * dy) < .24) { type = 'Spatial group'; strength = (1 - math.sqrt(dx * dx + dy * dy) / .24).toDouble(); }
        if (type != null) {
          relations.add(ObjectRelationship(a.id, b.id, type, strength));
          connected..add(a.id)..add(b.id);
        }
      }
    }
    relations.sort((a, b) => b.strength.compareTo(a.strength));
    return ObjectDnaReport(List.unmodifiable(relations), List.unmodifiable(visible.where((o) => !connected.contains(o.id)).map((o) => o.id)));
  }
}

class FocusTarget {
  const FocusTarget(this.objectId, this.name, this.score, this.centerX, this.centerY, this.reason);
  final int objectId;
  final String name;
  final double score;
  final double centerX;
  final double centerY;
  final String reason;
}

class FocusPathReport {
  const FocusPathReport(this.targets);
  final List<FocusTarget> targets;
}

class FocusPathEngine {
  const FocusPathEngine();

  FocusPathReport analyze(List<CreativeObjectSnapshot> objects, {int backgroundArgb = 0xFFFFFFFF}) {
    final visible = objects.where((o) => o.visible).toList();
    double luminance(int argb) {
      double channel(int value) {
        final c = value / 255;
        return c <= .04045 ? c / 12.92 : math.pow((c + .055) / 1.055, 2.4).toDouble();
      }
      return .2126 * channel((argb >> 16) & 255) + .7152 * channel((argb >> 8) & 255) + .0722 * channel(argb & 255);
    }
    final bg = luminance(backgroundArgb);
    final targets = visible.map((o) {
      final area = o.area.clamp(0.0, 1.0).toDouble();
      final cx = o.left + o.width / 2, cy = o.top + o.height / 2;
      final centrality = (1 - math.sqrt(math.pow(cx - .5, 2) + math.pow(cy - .5, 2)) / .7071).clamp(0.0, 1.0).toDouble();
      final contrast = (luminance(o.colorArgb) - bg).abs().clamp(0.0, 1.0).toDouble();
      final textSignal = o.kind == 'text' && o.text.trim().isNotEmpty ? .18 : 0.0;
      final score = (area * .42 + centrality * .25 + contrast * .18 + textSignal).clamp(0.0, 1.0).toDouble();
      final reason = textSignal > 0 ? 'Text signal, size and position' :
        area > .12 ? 'Large visual area and position' : 'Contrast and central placement';
      return FocusTarget(o.id, o.name, score, cx, cy, reason);
    }).toList()..sort((a, b) => b.score.compareTo(a.score));
    return FocusPathReport(List.unmodifiable(targets));
  }
}
