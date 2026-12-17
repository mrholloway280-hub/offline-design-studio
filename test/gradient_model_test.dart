import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/gradient_model.dart';

void main() {
  group('StudioGradientConfig', () {
    test('round-trips type, geometry, alpha and independent colour stops', () {
      final original = StudioGradientConfig(
        type: StudioGradientType.linear,
        start: const Offset(.12, .24),
        end: const Offset(.88, .76),
        center: const Offset(.42, .63),
        radius: 1.25,
        rotation: .75,
        stops: [
          StudioGradientStop(id: 'a', color: const Color(0x00112233), position: 0),
          StudioGradientStop(id: 'b', color: const Color(0x80445566), position: .37, midpoint: .72),
          StudioGradientStop(id: 'c', color: const Color(0xFF778899), position: 1),
        ],
      );

      final restored = StudioGradientConfig.fromJson(original.toJson());

      expect(restored.type, StudioGradientType.linear);
      expect(restored.start, const Offset(.12, .24));
      expect(restored.end, const Offset(.88, .76));
      expect(restored.center, const Offset(.42, .63));
      expect(restored.radius, 1.25);
      expect(restored.rotation, .75);
      expect(restored.stops, hasLength(3));
      expect(restored.stops[1].position, .37);
      expect(restored.stops[1].midpoint, .72);
      expect(restored.stops[0].color.alpha, 0);
      expect(restored.stops[1].color.alpha, 128);
    });

    test('builds shader for each supported native gradient type', () {
      for (final type in StudioGradientType.values) {
        final config = StudioGradientConfig(type: type);
        expect(
          () => config.createShader(const Rect.fromLTWH(0, 0, 160, 120)),
          returnsNormally,
        );
      }
    });

    test('keeps a usable two-stop fallback for incomplete saved data', () {
      final restored = StudioGradientConfig.fromJson({'type': 'radial', 'stops': []});
      expect(restored.type, StudioGradientType.radial);
      expect(restored.stops, hasLength(2));
    });
  });
}
