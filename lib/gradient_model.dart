import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum StudioGradientType { linear, radial, conic }

class StudioGradientStop {
  StudioGradientStop({required this.id, required this.color, required this.position, this.midpoint = .5});
  final String id;
  Color color;
  double position;
  double midpoint;

  Map<String, Object> toJson() => {
    'id': id, 'color': color.value, 'position': position.clamp(0.0, 1.0),
    'midpoint': midpoint.clamp(.05, .95),
  };

  factory StudioGradientStop.fromJson(Map<String, dynamic> json) =>
      StudioGradientStop(
        id: json['id'] as String? ?? 'stop-${json['position'] ?? 0}',
        color: Color((json['color'] as num?)?.toInt() ?? 0xFFFFFFFF),
        position: ((json['position'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
        midpoint: ((json['midpoint'] as num?)?.toDouble() ?? .5).clamp(.05, .95),
      );
}

class StudioGradientConfig {
  StudioGradientConfig({
    this.type = StudioGradientType.linear,
    List<StudioGradientStop>? stops,
    this.start = const Offset(0, .5),
    this.end = const Offset(1, .5),
    this.center = const Offset(.5, .5),
    this.radius = .72,
    this.rotation = 0,
  }) : stops = stops ?? [
    StudioGradientStop(id: 'start', color: const Color(0xFFFFB347), position: 0),
    StudioGradientStop(id: 'end', color: const Color(0xFFFF4D8D), position: 1),
  ];

  StudioGradientType type;
  final List<StudioGradientStop> stops;
  Offset start;
  Offset end;
  Offset center;
  double radius;
  double rotation;

  StudioGradientConfig copy() => StudioGradientConfig(
    type: type,
    stops: stops.map((s) => StudioGradientStop(id: s.id, color: s.color, position: s.position, midpoint: s.midpoint)).toList(),
    start: start, end: end, center: center, radius: radius, rotation: rotation,
  );

  Map<String, Object> toJson() => {
    'type': type.name,
    'stops': stops.map((s) => s.toJson()).toList(),
    'start': {'x': start.dx, 'y': start.dy},
    'end': {'x': end.dx, 'y': end.dy},
    'center': {'x': center.dx, 'y': center.dy},
    'radius': radius,
    'rotation': rotation,
  };

  factory StudioGradientConfig.fromJson(Map<String, dynamic> json) {
    Offset point(String key, Offset fallback) {
      final raw = json[key];
      if (raw is! Map) return fallback;
      final map = Map<String, dynamic>.from(raw);
      return Offset(
        ((map['x'] as num?)?.toDouble() ?? fallback.dx).clamp(-1.0, 2.0),
        ((map['y'] as num?)?.toDouble() ?? fallback.dy).clamp(-1.0, 2.0),
      );
    }
    final parsedStops = ((json['stops'] as List?) ?? [])
      .whereType<Map>()
      .map((s) => StudioGradientStop.fromJson(Map<String, dynamic>.from(s)))
      .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final rawType = json['type'] as String? ?? 'linear';
    return StudioGradientConfig(
      type: StudioGradientType.values.firstWhere((t) => t.name == rawType, orElse: () => StudioGradientType.linear),
      stops: parsedStops.length >= 2 ? parsedStops : null,
      start: point('start', const Offset(0, .5)),
      end: point('end', const Offset(1, .5)),
      center: point('center', const Offset(.5, .5)),
      radius: ((json['radius'] as num?)?.toDouble() ?? .72).clamp(.01, 2.0),
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
    );
  }

  Gradient toGradient() {
    final ordered = [...stops]..sort((a, b) => a.position.compareTo(b.position));
    final colors = <Color>[];
    final offsets = <double>[];
    for (var i = 0; i < ordered.length; i++) {
      final stop = ordered[i];
      colors.add(stop.color);
      offsets.add(stop.position.clamp(0.0, 1.0));
      if (i < ordered.length - 1) {
        final next = ordered[i + 1];
        final midpoint = stop.position + (next.position - stop.position) * stop.midpoint.clamp(.05, .95);
        if (midpoint > stop.position && midpoint < next.position) {
          colors.add(Color.lerp(stop.color, next.color, .5)!);
          offsets.add(midpoint.clamp(0.0, 1.0));
        }
      }
    }
    switch (type) {
      case StudioGradientType.radial:
        return RadialGradient(
          center: Alignment(center.dx * 2 - 1, center.dy * 2 - 1),
          radius: radius,
          colors: colors,
          stops: offsets,
        );
      case StudioGradientType.conic:
        return SweepGradient(
          center: Alignment(center.dx * 2 - 1, center.dy * 2 - 1),
          startAngle: rotation,
          endAngle: rotation + 6.283185307179586,
          colors: colors,
          stops: offsets,
        );
      case StudioGradientType.linear:
        return LinearGradient(
          begin: Alignment(start.dx * 2 - 1, start.dy * 2 - 1),
          end: Alignment(end.dx * 2 - 1, end.dy * 2 - 1),
          colors: colors,
          stops: offsets,
        );
    }
  }

  ui.Shader createShader(Rect bounds) => toGradient().createShader(bounds);
}
