import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:veltrix_studio/intelligent_trace_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('intelligent trace separates disconnected logo elements', () async {
    final source = img.Image(width: 120, height: 80);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 12; y < 42; y++) {
      for (var x = 10; x < 45; x++) {
        source.setPixel(x, y, img.ColorRgb8(12, 12, 12));
      }
    }
    for (var y = 20; y < 60; y++) {
      for (var x = 75; x < 108; x++) {
        source.setPixel(x, y, img.ColorRgb8(12, 12, 12));
      }
    }
    final bytes = Uint8List.fromList(img.encodePng(source));
    final result = await IntelligentTraceEngine.analyze(
      bytes,
      settings: const TraceSettings(cleanup: TraceCleanup.light),
    );
    expect(result.elements.length, 2);
    expect(result.elements.first.points.length, greaterThanOrEqualTo(3));
    expect(result.elements.last.points.length, greaterThanOrEqualTo(3));
    final ordered = [...result.elements]..sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
    expect(ordered.first.bounds.left, lessThan(ordered.last.bounds.left));
  });

  test('separates differently colored logo regions and preserves their colors', () async {
    final source = img.Image(width: 100, height: 70);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 12; y < 48; y++) {
      for (var x = 8; x < 42; x++) {
        source.setPixel(x, y, img.ColorRgb8(220, 25, 35));
      }
    }
    for (var y = 18; y < 54; y++) {
      for (var x = 60; x < 92; x++) {
        source.setPixel(x, y, img.ColorRgb8(20, 70, 220));
      }
    }
    final result = await IntelligentTraceEngine.analyze(
      Uint8List.fromList(img.encodePng(source)),
      settings: const TraceSettings(cleanup: TraceCleanup.light),
    );
    expect(result.elements.length, 2);
    expect(result.strategy, LogoTraceStrategy.multicolorArtwork);
    final colors = result.elements.map((e) => e.color).toList();
    expect(colors.any((c) => c.red > c.blue * 2), isTrue);
    expect(colors.any((c) => c.blue > c.red * 2), isTrue);
  });

  test('invalid image bytes fail with a useful format exception', () async {
    expect(
      () => IntelligentTraceEngine.analyze(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<FormatException>()),
    );
  });

  test('precision preset preserves more contour detail than balanced and light', () {
    const light = TraceSettings(cleanup: TraceCleanup.light);
    const balanced = TraceSettings(cleanup: TraceCleanup.balanced);
    const precision = TraceSettings(cleanup: TraceCleanup.precision);
    expect(precision.simplifyTolerance, lessThan(balanced.simplifyTolerance));
    expect(balanced.simplifyTolerance, lessThan(light.simplifyTolerance));
  });
  test('keeps touching differently colored logo regions as separate vectors', () async {
    final source = img.Image(width: 100, height: 70);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 15; y < 55; y++) {
      for (var x = 10; x < 50; x++) {
        source.setPixel(x, y, img.ColorRgb8(220, 20, 30));
      }
      for (var x = 50; x < 90; x++) {
        source.setPixel(x, y, img.ColorRgb8(20, 40, 220));
      }
    }
    final result = await IntelligentTraceEngine.analyze(
      Uint8List.fromList(img.encodePng(source)),
      settings: const TraceSettings(cleanup: TraceCleanup.light),
    );
    expect(result.elements.length, 2);
    expect(result.elements.any((e) => e.color.red > e.color.blue * 2), isTrue);
    expect(result.elements.any((e) => e.color.blue > e.color.red * 2), isTrue);
  });

  test('preserves enclosed negative-space counters as compound subpaths', () async {
    final source = img.Image(width: 80, height: 80);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 10; y < 70; y++) {
      for (var x = 10; x < 70; x++) {
        if (x < 22 || x >= 58 || y < 22 || y >= 58) {
          source.setPixel(x, y, img.ColorRgb8(10, 10, 10));
        }
      }
    }
    final result = await IntelligentTraceEngine.analyze(
      Uint8List.fromList(img.encodePng(source)),
      settings: const TraceSettings(cleanup: TraceCleanup.precision),
    );
    expect(result.elements, isNotEmpty);
    expect(result.elements.first.subpaths, isNotEmpty);
  });


  test('preserves full-resolution contour nodes beyond the former 1200-node cap', () async {, () async {
  final source = img.Image(width: 900, height: 30);
  img.fill(source, color: img.ColorRgb8(255, 255, 255));
  for (var y = 5; y < 25; y++) {
    for (var x = 5; x < 895; x++) {
      source.setPixel(x, y, img.ColorRgb8(10, 10, 10));
    }
  }
  final result = await IntelligentTraceEngine.analyze(
    Uint8List.fromList(img.encodePng(source)),
    settings: const TraceSettings(cleanup: TraceCleanup.precision),
  );
  expect(result.imageWidth, 900);
  expect(result.imageHeight, 30);
  expect(result.elements, isNotEmpty);
  expect(result.elements.first.points.length, greaterThan(1200));
  expect(result.elements.first.nodes.length, greaterThan(1200));
  });

}
