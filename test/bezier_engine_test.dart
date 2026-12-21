import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix_studio/bezier_engine.dart';

void main() {
  test('Bezier nodes serialize handles and corner constraints', () {
    const node = BezierNode(anchor: Offset(.2, .3), inHandle: Offset(-.1, 0),
      outHandle: Offset(.1, 0), type: BezierNodeType.smooth, cornerLocked: true);
    final restored = BezierNode.fromJson(node.toJson());
    expect(restored.anchor, node.anchor);
    expect(restored.inHandle, node.inHandle);
    expect(restored.outHandle, node.outHandle);
    expect(restored.cornerLocked, isTrue);
  });

  test('legacy anchors migrate to smooth tangent handles', () {
    final nodes = BezierEngine.migrateAnchors(const [Offset(0, .5), Offset(.5, 0), Offset(1, .5)]);
    expect(nodes, hasLength(3));
    expect(nodes[1].type, BezierNodeType.smooth);
    expect(nodes[1].outHandle.distance, greaterThan(0));
  });

  test('closed paths produce a vector path', () {
    final nodes = BezierEngine.migrateAnchors(const [Offset(.1, .1), Offset(.9, .1), Offset(.5, .9)]);
    final path = BezierEngine.buildPath(nodes, const Size(100, 100), closed: true);
    expect(path.computeMetrics().isNotEmpty, isTrue);
  });

  test('optimization preserves endpoints and locked corners', () {
    const nodes = [
      BezierNode(anchor: Offset(0, 0)),
      BezierNode(anchor: Offset(.5, .001)),
      BezierNode(anchor: Offset(1, 0), cornerLocked: true),
      BezierNode(anchor: Offset(1, 1)),
    ];
    final optimized = BezierEngine.optimize(nodes);
    expect(optimized.first.anchor, nodes.first.anchor);
    expect(optimized.last.anchor, nodes.last.anchor);
    expect(optimized.any((n) => n.cornerLocked), isTrue);
  });

  test('trace reconstruction preserves sharp corners and smooths arcs', () {
    final nodes = BezierEngine.reconstructNodes(
      const [Offset(.1, .1), Offset(.9, .1), Offset(.9, .9), Offset(.1, .9)],
      closed: true,
    );
    expect(nodes, hasLength(4));
    expect(nodes.every((node) => node.type == BezierNodeType.corner), isTrue);
    final arc = BezierEngine.reconstructNodes(
      const [
        Offset(.5, .05), Offset(.82, .18), Offset(.95, .5), Offset(.82, .82),
        Offset(.5, .95), Offset(.18, .82), Offset(.05, .5), Offset(.18, .18),
      ],
      closed: true,
    );
    expect(arc.any((node) => node.type == BezierNodeType.smooth), isTrue);
  });

  test('linked handle edits keep opposite tangents aligned', () {
    const node = BezierNode(
      anchor: Offset(.5, .5),
      type: BezierNodeType.smooth,
      handlesLinked: true,
    );
    final moved = BezierEngine.moveHandle(
      node,
      incoming: false,
      vector: const Offset(.12, .04),
    );
    expect(moved.outHandle, const Offset(.12, .04));
    expect(moved.inHandle, const Offset(-.12, -.04));
  });
  test('reconstruction removes duplicate samples and keeps finite handles', () {
    final nodes = BezierEngine.reconstructNodes(
      const [
        Offset(.1, .5), Offset(.1, .5), Offset(.11, .49),
        Offset(.9, .5), Offset(.9, .5), Offset(.5, .9),
      ],
      closed: true,
    );
    expect(nodes.length, lessThan(6));
    expect(nodes.every((node) =>
      node.anchor.dx.isFinite && node.anchor.dy.isFinite &&
      node.inHandle.dx.isFinite && node.inHandle.dy.isFinite &&
      node.outHandle.dx.isFinite && node.outHandle.dy.isFinite), isTrue);
  });

  test('invalid geometry is rejected instead of producing a broken path', () {
    const nodes = [
      BezierNode(anchor: Offset(.1, .1)),
      BezierNode(anchor: Offset(double.nan, .5)),
      BezierNode(anchor: Offset(.9, .9)),
    ];
    final path = BezierEngine.buildPath(nodes, const Size(100, 100), closed: true);
    expect(path.computeMetrics().isEmpty, isTrue);
  });

}
