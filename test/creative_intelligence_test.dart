import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix_studio/creative_intelligence.dart';

void main() {
  const analyzer = DesignDnaAnalyzer();

  test('reports objects outside the canvas with a measurable technical issue', () {
    final report = analyzer.analyze(
      canvasWidth: 1080,
      canvasHeight: 1080,
      objects: const [
        CreativeObjectSnapshot(
          id: 7, name: 'Headline', kind: 'text',
          left: .82, top: .2, width: .3, height: .15,
          colorArgb: 0xFF111111, text: 'Offer', fontSize: 72,
        ),
      ],
    );

    expect(report.visibleObjectCount, 1);
    expect(report.issues.any((issue) =>
      issue.category == DesignDnaCategory.technical &&
      issue.objectId == 7), isTrue);
    expect(report.overallScore, lessThan(100));
  });

  test('ignores hidden objects and returns a stable clean score', () {
    final report = analyzer.analyze(
      canvasWidth: 1080,
      canvasHeight: 1080,
      objects: const [
        CreativeObjectSnapshot(
          id: 1, name: 'Hidden', kind: 'shape',
          left: 1.2, top: 1.2, width: .5, height: .5,
          colorArgb: 0xFF000000, visible: false,
        ),
      ],
    );

    expect(report.visibleObjectCount, 0);
    expect(report.issues, isEmpty);
    expect(report.overallScore, 100);
  });

  test('flags overlapping bounds without modifying input objects', () {
    const first = CreativeObjectSnapshot(
      id: 1, name: 'Photo', kind: 'image',
      left: .1, top: .1, width: .5, height: .5,
      colorArgb: 0xFF000000,
    );
    const second = CreativeObjectSnapshot(
      id: 2, name: 'Label', kind: 'text',
      left: .3, top: .3, width: .3, height: .2,
      colorArgb: 0xFFFFFFFF, text: 'Label', fontSize: 30,
    );
    final report = analyzer.analyze(
      canvasWidth: 1080, canvasHeight: 1080,
      objects: const [first, second],
    );

    expect(report.issues.any((issue) =>
      issue.category == DesignDnaCategory.composition), isTrue);
    expect(first.left, .1);
    expect(second.left, .3);
  });

  test('rejects invalid canvas dimensions', () {
    expect(() => analyzer.analyze(
      canvasWidth: 0, canvasHeight: 1080, objects: const [],
    ), throwsArgumentError);
  });
}
