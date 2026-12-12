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

  test('invalid image bytes fail with a useful format exception', () async {
    expect(
      () => IntelligentTraceEngine.analyze(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<FormatException>()),
    );
  });

  test('cleanup presets expose progressively lighter simplification', () {
    const light = TraceSettings(cleanup: TraceCleanup.light);
    const balanced = TraceSettings(cleanup: TraceCleanup.balanced);
    const precision = TraceSettings(cleanup: TraceCleanup.precision);
    expect(light.simplifyTolerance, lessThan(balanced.simplifyTolerance));
    expect(balanced.simplifyTolerance, lessThan(precision.simplifyTolerance));
  });
}
