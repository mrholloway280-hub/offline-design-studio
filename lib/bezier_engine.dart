import 'dart:math' as math;
import 'dart:ui';

enum BezierNodeType { corner, smooth, symmetric }

/// Handles are vectors relative to the anchor, stored in normalized canvas space.
class BezierNode {
  const BezierNode({required this.anchor, this.inHandle = Offset.zero,
    this.outHandle = Offset.zero, this.type = BezierNodeType.corner,
    this.handlesLinked = true, this.cornerLocked = false});
  final Offset anchor;
  final Offset inHandle;
  final Offset outHandle;
  final BezierNodeType type;
  final bool handlesLinked;
  final bool cornerLocked;

  Map<String, Object> toJson() => {
    'x': anchor.dx, 'y': anchor.dy,
    'inX': inHandle.dx, 'inY': inHandle.dy,
    'outX': outHandle.dx, 'outY': outHandle.dy,
    'type': type.name, 'linked': handlesLinked, 'cornerLocked': cornerLocked,
  };

  factory BezierNode.fromJson(Map<String, dynamic> json) => BezierNode(
    anchor: Offset((json['x'] as num).toDouble(), (json['y'] as num).toDouble()),
    inHandle: Offset((json['inX'] as num?)?.toDouble() ?? 0, (json['inY'] as num?)?.toDouble() ?? 0),
    outHandle: Offset((json['outX'] as num?)?.toDouble() ?? 0, (json['outY'] as num?)?.toDouble() ?? 0),
    type: BezierNodeType.values.firstWhere((v) => v.name == json['type'], orElse: () => BezierNodeType.corner),
    handlesLinked: json['linked'] as bool? ?? true,
    cornerLocked: json['cornerLocked'] as bool? ?? false,
  );

  BezierNode copyWith({Offset? anchor, Offset? inHandle, Offset? outHandle,
    BezierNodeType? type, bool? handlesLinked, bool? cornerLocked}) => BezierNode(
      anchor: anchor ?? this.anchor, inHandle: inHandle ?? this.inHandle,
      outHandle: outHandle ?? this.outHandle, type: type ?? this.type,
      handlesLinked: handlesLinked ?? this.handlesLinked,
      cornerLocked: cornerLocked ?? this.cornerLocked);
}

class BezierEngine {
  static List<BezierNode> migrateAnchors(List<Offset> anchors) {
    if (anchors.length < 3) return anchors.map((p) => BezierNode(anchor: p)).toList();
    return List.generate(anchors.length, (i) {
      final previous = anchors[i == 0 ? 0 : i - 1];
      final next = anchors[i == anchors.length - 1 ? i : i + 1];
      final tangent = (next - previous) / 6;
      return BezierNode(anchor: anchors[i], inHandle: -tangent,
        outHandle: tangent, type: BezierNodeType.smooth);
    });
  }

  /// Converts traced contour samples into fewer editable nodes while
  /// preserving detected corners and generating tangent handles for smooth arcs.
  static List<BezierNode> reconstructNodes(
    List<Offset> anchors, {
    bool closed = true,
    double tension = 1 / 6,
    double cornerAngleDegrees = 120,
  }) {
    // Reject non-finite samples and collapse consecutive duplicate pixels
    // before fitting. Duplicate samples otherwise create zero-length tangents,
    // unstable handles and tiny loops in the exported path.
    final clean = <Offset>[];
    for (final point in anchors) {
      if (!point.dx.isFinite || !point.dy.isFinite) continue;
      if (clean.isEmpty || (point - clean.last).distance > 1e-9) {
        clean.add(point);
      }
    }
    if (closed && clean.length > 1 &&
        (clean.first - clean.last).distance <= 1e-9) {
      clean.removeLast();
    }
    if (clean.length < 3) {
      return clean.map((point) => BezierNode(anchor: point)).toList();
    }
    final result = <BezierNode>[];
    for (var i = 0; i < clean.length; i++) {
      if (!closed && (i == 0 || i == anchors.length - 1)) {
        result.add(BezierNode(anchor: clean[i], type: BezierNodeType.corner));
        continue;
      }
      final previous = clean[(i - 1 + clean.length) % clean.length];
      final current = clean[i];
      final next = clean[(i + 1) % clean.length];
      final incoming = previous - current;
      final outgoing = next - current;
      final denominator = incoming.distance * outgoing.distance;
      final cosine = denominator == 0
          ? -1.0
          : ((incoming.dx * outgoing.dx + incoming.dy * outgoing.dy) / denominator)
              .clamp(-1.0, 1.0);
      final angle = math.acos(cosine) * 180 / math.pi;
      if (angle < cornerAngleDegrees) {
        result.add(BezierNode(anchor: current, type: BezierNodeType.corner));
      } else {
        // Use a unit tangent and cap each handle by the shorter adjacent
        // chord. This avoids overshoot on unevenly sampled contours while
        // keeping opposing handles collinear for C1 tangent continuity.
        final direction = next - previous;
        final directionLength = direction.distance;
        final handleLength = math.min(incoming.distance, outgoing.distance) *
            tension;
        final tangent = directionLength <= 1e-12
            ? Offset.zero
            : direction / directionLength * handleLength;
        result.add(BezierNode(
          anchor: current,
          inHandle: -tangent,
          outHandle: tangent,
          type: BezierNodeType.smooth,
        ));
      }
    }
    return result;
  }

  static BezierNode moveAnchor(BezierNode node, Offset nextAnchor) =>
      node.copyWith(anchor: nextAnchor);

  static BezierNode moveHandle(
    BezierNode node, {
    required bool incoming,
    required Offset vector,
  }) {
    if (!node.handlesLinked || node.type == BezierNodeType.corner) {
      return incoming
          ? node.copyWith(inHandle: vector)
          : node.copyWith(outHandle: vector);
    }
    final opposite = -vector;
    return incoming
        ? node.copyWith(inHandle: vector, outHandle: opposite)
        : node.copyWith(outHandle: vector, inHandle: opposite);
  }

  static Path buildPath(List<BezierNode> nodes, Size size, {bool closed = false}) {
    final path = Path();
    if (nodes.isEmpty || !size.width.isFinite || !size.height.isFinite ||
        size.width <= 0 || size.height <= 0) return path;
    // Never hand NaN/Infinity to dart:ui Path: one corrupt anchor or handle
    // can poison the entire contour and leave a broken partial outline.
    bool finite(Offset p) => p.dx.isFinite && p.dy.isFinite;
    if (nodes.any((node) => !finite(node.anchor) ||
        !finite(node.inHandle) || !finite(node.outHandle))) return path;
    Offset scale(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final first = scale(nodes.first.anchor);
    path.moveTo(first.dx, first.dy);
    final segments = closed ? nodes.length : nodes.length - 1;
    for (var i = 0; i < segments; i++) {
      final a = nodes[i];
      final b = nodes[(i + 1) % nodes.length];
      final c1 = scale(a.anchor + a.outHandle);
      final c2 = scale(b.anchor + b.inHandle);
      final end = scale(b.anchor);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    }
    if (closed && nodes.length > 2) path.close();
    return path;
  }

  static List<BezierNode> mirror(List<BezierNode> nodes, {required bool horizontal,
    double axis = .5}) => nodes.map((n) {
      Offset flip(Offset p) => horizontal ? Offset(2 * axis - p.dx, p.dy) : Offset(p.dx, 2 * axis - p.dy);
      Offset flipVector(Offset p) => horizontal ? Offset(-p.dx, p.dy) : Offset(p.dx, -p.dy);
      return n.copyWith(anchor: flip(n.anchor), inHandle: flipVector(n.inHandle), outHandle: flipVector(n.outHandle));
    }).toList();

  static List<BezierNode> reverse(List<BezierNode> nodes) => nodes.reversed.map((n) =>
    n.copyWith(inHandle: n.outHandle, outHandle: n.inHandle)).toList();

  /// Removes near-collinear, unlocked anchors while retaining endpoints and corners.
  static List<BezierNode> optimize(List<BezierNode> nodes, {double tolerance = .012}) {
    if (nodes.length < 3) return List.of(nodes);
    final result = <BezierNode>[nodes.first];
    for (var i = 1; i < nodes.length - 1; i++) {
      final a = result.last.anchor, b = nodes[i].anchor, c = nodes[i + 1].anchor;
      final ab = b - a, ac = c - a;
      final cross = (ab.dx * ac.dy - ab.dy * ac.dx).abs();
      final distance = ac.distance == 0 ? 0 : cross / ac.distance;
      if (nodes[i].cornerLocked || nodes[i].type == BezierNodeType.corner || distance > tolerance) result.add(nodes[i]);
    }
    result.add(nodes.last);
    return result;
  }
}
