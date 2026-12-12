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
      final previous = anchors[math.max(0, i - 1)];
      final next = anchors[math.min(anchors.length - 1, i + 1)];
      final tangent = (next - previous) / 6;
      return BezierNode(anchor: anchors[i], inHandle: -tangent,
        outHandle: tangent, type: BezierNodeType.smooth);
    });
  }

  static Path buildPath(List<BezierNode> nodes, Size size, {bool closed = false}) {
    final path = Path();
    if (nodes.isEmpty) return path;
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
