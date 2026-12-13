import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix_studio/creative_intelligence.dart';
import 'package:veltrix_studio/creative_intelligence_engines.dart';

void main() {
  const sample = <CreativeObjectSnapshot>[
    CreativeObjectSnapshot(
      id: 1, name: 'Headline', kind: 'text',
      left: .1, top: .1, width: .4, height: .12,
      colorArgb: 0xFF111111, text: 'Headline', fontSize: 64,
    ),
    CreativeObjectSnapshot(
      id: 2, name: 'Photo', kind: 'image',
      left: .55, top: .4, width: .3, height: .3,
      colorArgb: 0xFF336699,
    ),
    CreativeObjectSnapshot(
      id: 3, name: 'Caption', kind: 'text',
      left: .12, top: .78, width: .3, height: .08,
      colorArgb: 0xFF222222, text: 'Caption', fontSize: 20,
    ),
  ];

  test('Design Echo returns three non-destructive editable layouts', () {
    final variants = const DesignEchoEngine().generate(sample);
    expect(variants, hasLength(3));
    expect(variants.every((v) => v.objects.length == sample.length), isTrue);
    expect(sample.first.left, .1);
    expect(variants.first.objects.first.left, inInclusiveRange(0, 1));
  });

  test('Void Architect finds the full artboard as empty when no objects exist', () {
    final report = const VoidArchitectEngine().analyze(const []);
    expect(report.occupiedRatio, 0);
    expect(report.regions, isNotEmpty);
    expect(report.regions.first.area, 1);
  });

  test('Formula Zero gesture simplification preserves endpoints', () {
    const points = [
      OffsetPoint(0, 0), OffsetPoint(.2, .001), OffsetPoint(.4, .002),
      OffsetPoint(.6, .003), OffsetPoint(1, 0),
    ];
    final result = const FormulaZeroEngine().simplifyGesture(points, tolerance: .01);
    expect(result.first.x, 0);
    expect(result.last.x, 1);
    expect(result.length, lessThan(points.length));
  });

  test('Object DNA identifies close objects and isolated objects', () {
    const objects = [
      CreativeObjectSnapshot(id: 1, name: 'A', kind: 'shape',
        left: .1, top: .1, width: .2, height: .2, colorArgb: 0xFF000000),
      CreativeObjectSnapshot(id: 2, name: 'B', kind: 'text',
        left: .11, top: .5, width: .2, height: .1, colorArgb: 0xFFFFFFFF),
      CreativeObjectSnapshot(id: 3, name: 'C', kind: 'image',
        left: .8, top: .8, width: .1, height: .1, colorArgb: 0xFF888888),
    ];
    final report = const ObjectDnaEngine().analyze(objects);
    expect(report.relationships, isNotEmpty);
    expect(report.isolatedObjectIds, contains(3));
  });

  test('Focus Path ranks visible objects and ignores hidden layers', () {
    final report = const FocusPathEngine().analyze([
      ...sample,
      const CreativeObjectSnapshot(id: 4, name: 'Hidden', kind: 'text',
        left: .4, top: .4, width: .4, height: .4,
        colorArgb: 0xFF000000, visible: false),
    ]);
    expect(report.targets, hasLength(3));
    expect(report.targets.first.score, greaterThanOrEqualTo(report.targets.last.score));
  });
}
