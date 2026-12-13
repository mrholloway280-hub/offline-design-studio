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


  test('recognizes a clean circular sketch as editable circle geometry', () async {
    final source = img.Image(width: 128, height: 128);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 0; y < 128; y++) {
      for (var x = 0; x < 128; x++) {
        final dx = x - 64, dy = y - 64;
        if (dx * dx + dy * dy <= 34 * 34) {
          source.setPixel(x, y, img.ColorRgb8(12, 12, 12));
        }
      }
    }
    final result = await IntelligentTraceEngine.analyze(
      Uint8List.fromList(img.encodePng(source)),
      settings: const TraceSettings(cleanup: TraceCleanup.precision),
    );
    expect(result.elements, isNotEmpty);
    expect(result.elements.first.geometry, TraceGeometry.circle);
    expect(result.elements.first.points.length, 64);
  });

  test('does not force an intentionally asymmetric contour into an ellipse', () async {
    final source = img.Image(width: 120, height: 100);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    for (var y = 15; y < 85; y++) {
      for (var x = 18; x < 100; x++) {
        final dx = (x - 58) / 40, dy = (y - 50) / 34;
        if (dx * dx + dy * dy < 1 && !(x > 68 && y < 42)) {
          source.setPixel(x, y, img.ColorRgb8(10, 10, 10));
        }
      }
    }
    final result = await IntelligentTraceEngine.analyze(
      Uint8List.fromList(img.encodePng(source)),
      settings: const TraceSettings(cleanup: TraceCleanup.precision),
    );
    expect(result.elements, isNotEmpty);
    expect(result.elements.first.geometry, TraceGeometry.freeform);
  });

}
