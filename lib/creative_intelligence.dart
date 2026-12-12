import 'dart:math' as math;

/// A read-only description of one editor object for deterministic analysis.
/// Coordinates and dimensions are normalized to the artboard (0..1).
class CreativeObjectSnapshot {
  const CreativeObjectSnapshot({
    required this.id,
    required this.name,
    required this.kind,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.colorArgb,
    this.text = '',
    this.fontSize = 0,
    this.visible = true,
    this.locked = false,
  });

  final int id;
  final String name;
  final String kind;
  final double left;
  final double top;
  final double width;
  final double height;
  final int colorArgb;
  final String text;
  final double fontSize;
  final bool visible;
  final bool locked;

  double get right => left + width;
  double get bottom => top + height;
  double get area => math.max(0.0, width).toDouble() * math.max(0.0, height).toDouble();
}

enum DesignDnaCategory {
  hierarchy,
  typography,
  spacing,
  alignment,
  colour,
  composition,
  technical,
}

class DesignDnaIssue {
  const DesignDnaIssue({
    required this.category,
    required this.title,
    required this.explanation,
    required this.objectId,
    required this.recommendation,
    required this.severity,
  });

  final DesignDnaCategory category;
  final String title;
  final String explanation;
  final int? objectId;
  final String recommendation;
  /// 1..5, based on a measurable condition rather than aesthetic judgement.
  final int severity;
}

class DesignDnaReport {
  const DesignDnaReport({
    required this.overallScore,
    required this.categoryScores,
    required this.issues,
    required this.visibleObjectCount,
    required this.paletteArgb,
  });

  final int overallScore;
  final Map<DesignDnaCategory, int> categoryScores;
  final List<DesignDnaIssue> issues;
  final int visibleObjectCount;
  final List<int> paletteArgb;
}

/// Deterministic, local composition checks. This is design linting, not an AI
/// model or a measure of artistic talent.
class DesignDnaAnalyzer {
  const DesignDnaAnalyzer();

  double _relativeLuminance(int argb) {
    final red = (argb >> 16) & 0xFF;
    final green = (argb >> 8) & 0xFF;
    final blue = argb & 0xFF;
    double linear(int value) {
      final channel = value / 255;
      return channel <= .04045
          ? channel / 12.92
          : math.pow((channel + .055) / 1.055, 2.4).toDouble();
    }
    return .2126 * linear(red) + .7152 * linear(green) + .0722 * linear(blue);
  }

  DesignDnaReport analyze({
    required List<CreativeObjectSnapshot> objects,
    required int canvasWidth,
    required int canvasHeight,
    int backgroundArgb = 0xFFFFFFFF,
  }) {
    final visible = objects.where((o) => o.visible).toList(growable: false);
    final issues = <DesignDnaIssue>[];
    final deductions = <DesignDnaCategory, int>{
      for (final category in DesignDnaCategory.values) category: 0,
    };

    void issue(DesignDnaCategory category, String title, String explanation,
        int? objectId, String recommendation, int severity) {
      issues.add(DesignDnaIssue(
        category: category,
        title: title,
        explanation: explanation,
        objectId: objectId,
        recommendation: recommendation,
        severity: severity.clamp(1, 5).toInt(),
      ));
      deductions[category] = (deductions[category]! + severity * 4).clamp(0, 100).toInt();
    }

    if (canvasWidth <= 0 || canvasHeight <= 0) {
      throw ArgumentError('Canvas dimensions must be positive.');
    }

    final palette = <int>{};
    for (final object in visible) {
      palette.add(object.colorArgb);
      if (object.left < 0 || object.top < 0 ||
          object.right > 1 || object.bottom > 1) {
        issue(DesignDnaCategory.technical, 'Object outside artboard',
          '${object.name} extends beyond the canvas boundary.',
          object.id, 'Move or resize this object so it stays inside the artboard.', 5);
      }
      if (object.kind == 'text' && object.text.trim().isNotEmpty) {
        final estimatedWidth = object.text.length * object.fontSize * .52 /
            canvasWidth;
        if (estimatedWidth > object.width * 1.35) {
          issue(DesignDnaCategory.technical, 'Possible text overflow',
            '${object.name} may need more width for its current text and font size.',
            object.id, 'Widen the text box or reduce the type size, then verify visually.', 3);
        }
      }
    }

    // Pairwise overlap is an objective geometric check. Tiny overlaps are
    // ignored to avoid flagging normal touching/stacked decorative edges.
    for (var i = 0; i < visible.length; i++) {
      for (var j = i + 1; j < visible.length; j++) {
        final a = visible[i], b = visible[j];
        final overlapW = math.max(0.0, math.min(a.right, b.right) - math.max(a.left, b.left));
        final overlapH = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
        final overlap = overlapW * overlapH;
        final smaller = math.min(a.area, b.area);
        if (smaller > 0 && overlap / smaller > .12) {
          issue(DesignDnaCategory.composition, 'Objects overlap',
            '${a.name} and ${b.name} overlap by ${(overlap / smaller * 100).round()}% of the smaller object bounds.',
            b.id, 'Review the overlap and confirm that it is intentional.', 2);
        }
      }
    }

    // Alignment opportunities: objects whose centres are close on one axis.
    var alignedPairs = 0;
    for (var i = 0; i < visible.length; i++) {
      for (var j = i + 1; j < visible.length; j++) {
        if ((visible[i].left - visible[j].left).abs() < .012 ||
            ((visible[i].left + visible[i].width / 2) -
             (visible[j].left + visible[j].width / 2)).abs() < .012) {
          alignedPairs++;
        }
      }
    }
    if (visible.length >= 3 && alignedPairs == 0) {
      issue(DesignDnaCategory.alignment, 'No repeated vertical alignment',
        'No object edges or centres share a close vertical guide.',
        null, 'Consider aligning related text, images or shapes to a common guide.', 2);
    }

    final textObjects = visible.where((o) => o.kind == 'text' && o.text.trim().isNotEmpty).toList();
    final backgroundLuminance = _relativeLuminance(backgroundArgb);
    for (final textObject in textObjects) {
      final foregroundLuminance = _relativeLuminance(textObject.colorArgb);
      final lighter = math.max(backgroundLuminance, foregroundLuminance);
      final darker = math.min(backgroundLuminance, foregroundLuminance);
      final contrast = (lighter + .05) / (darker + .05);
      if (contrast < 4.5) {
        issue(DesignDnaCategory.colour, 'Low text/background contrast',
          '${textObject.name} has an estimated contrast ratio of ${contrast.toStringAsFixed(2)}:1 against the selected background colour.',
          textObject.id, 'Preview a higher-contrast text colour or background before applying a change.', 3);
      }
    }
    if (textObjects.length >= 2) {
      final sizes = textObjects.map((o) => o.fontSize).where((v) => v > 0).toList();
      if (sizes.length >= 2) {
        final minSize = sizes.reduce(math.min), maxSize = sizes.reduce(math.max);
        final sizeRatio = maxSize / math.max(1, minSize);
        if (sizeRatio < 1.35) {
          issue(DesignDnaCategory.hierarchy, 'Weak text emphasis hierarchy',
            'The largest and smallest text sizes differ by only ${sizeRatio.toStringAsFixed(2)}×.',
            null, 'Consider giving the main message a clearer visual size priority.', 2);
        }
        if (sizeRatio < 1.18) {
          issue(DesignDnaCategory.typography, 'Limited type-size hierarchy',
            'Text sizes are close together, so headline and supporting copy may compete.',
            null, 'Preview a clearer size distinction between the primary and supporting text.', 2);
        }
      }
    }

    if (palette.length > 6) {
      issue(DesignDnaCategory.colour, 'Large colour palette',
        'The visible objects use ${palette.length} distinct solid colours.',
        null, 'Review whether some colours can be consolidated into a consistent palette.', 2);
    }

    if (visible.length >= 4) {
      final occupied = visible.fold<double>(0, (sum, o) => sum + o.area);
      if (occupied > 1.35) {
        issue(DesignDnaCategory.spacing, 'Dense object distribution',
          'The sum of object bounding-box areas is high; overlapping bounds may make the layout feel crowded.',
          null, 'Inspect gaps around the main message and image; this is a prompt to review, not an automatic correction.', 2);
      }
    }

    final scores = <DesignDnaCategory, int>{
      for (final category in DesignDnaCategory.values)
        category: (100 - deductions[category]!).clamp(0, 100).toInt(),
    };
    final overall = scores.values.isEmpty
        ? 100
        : (scores.values.reduce((a, b) => a + b) / scores.length).round();

    return DesignDnaReport(
      overallScore: overall,
      categoryScores: Map.unmodifiable(scores),
      issues: List.unmodifiable(issues),
      visibleObjectCount: visible.length,
      paletteArgb: List.unmodifiable(palette.toList()),
    );
  }
}
