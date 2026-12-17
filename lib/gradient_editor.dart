import 'package:flutter/material.dart';
import 'gradient_model.dart';

typedef GradientColorPicker = Future<Color?> Function(Color initial);

Future<StudioGradientConfig?> showStudioGradientEditor({
  required BuildContext context,
  required StudioGradientConfig initial,
  required GradientColorPicker pickColor,
  ValueChanged<StudioGradientConfig>? onPreview,
}) => showDialog<StudioGradientConfig>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _StudioGradientEditorDialog(initial: initial.copy(), pickColor: pickColor, onPreview: onPreview),
);

class _StudioGradientEditorDialog extends StatefulWidget {
  const _StudioGradientEditorDialog({required this.initial, required this.pickColor, this.onPreview});
  final StudioGradientConfig initial;
  final GradientColorPicker pickColor;
  final ValueChanged<StudioGradientConfig>? onPreview;
  @override
  State<_StudioGradientEditorDialog> createState() => _StudioGradientEditorDialogState();
}

class _StudioGradientEditorDialogState extends State<_StudioGradientEditorDialog> {
  late StudioGradientConfig config;
  int selected = 0;
  final List<StudioGradientConfig> undoStack = [];
  final List<StudioGradientConfig> redoStack = [];

  @override
  void initState() {
    super.initState();
    config = widget.initial.copy();
  }

  void checkpoint() {
    undoStack.add(config.copy());
    if (undoStack.length > 40) undoStack.removeAt(0);
    redoStack.clear();
  }

  void change(VoidCallback update) {
    checkpoint();
    updateLive(update);
  }

  void updateLive(VoidCallback update) {
    setState(update);
    widget.onPreview?.call(config.copy());
  }

  StudioGradientStop get active => config.stops[selected.clamp(0, config.stops.length - 1)];

  Offset clampPoint(Offset p) => Offset(p.dx.clamp(-.5, 1.5), p.dy.clamp(-.5, 1.5));

  Future<void> editColor() async {
    final color = await widget.pickColor(active.color);
    if (color != null && mounted) change(() => active.color = color);
  }

  void addStop() {
    if (config.stops.length >= 32) return;
    final position = config.stops.length == 2 ? .5 : (active.position + (config.stops.length < 8 ? .12 : .04)).clamp(.02, .98);
    final color = active.color;
    change(() {
      config.stops.add(StudioGradientStop(id: 'stop-${DateTime.now().microsecondsSinceEpoch}', color: color, position: position));
      config.stops.sort((a,b) => a.position.compareTo(b.position));
      selected = config.stops.indexWhere((s) => s.position == position && s.id.startsWith('stop-'));
    });
  }

  void removeStop() {
    if (config.stops.length <= 2) return;
    change(() { config.stops.removeAt(selected); selected = selected.clamp(0, config.stops.length - 2); });
  }

  void moveStop(double position) {
    updateLive(() {
      active.position = position.clamp(0.0, 1.0);
      config.stops.sort((a,b) => a.position.compareTo(b.position));
      selected = config.stops.indexOf(active);
    });
  }

  void undo() {
    if (undoStack.isEmpty) return;
    setState(() { redoStack.add(config.copy()); config = undoStack.removeLast(); selected = selected.clamp(0, config.stops.length - 1); });
    widget.onPreview?.call(config.copy());
  }

  void redo() {
    if (redoStack.isEmpty) return;
    setState(() { undoStack.add(config.copy()); config = redoStack.removeLast(); selected = selected.clamp(0, config.stops.length - 1); });
    widget.onPreview?.call(config.copy());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      backgroundColor: const Color(0xFF17151D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: scheme.primary.withValues(alpha: .35))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Expanded(child: Text('GRADIENT EDITOR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
              IconButton(onPressed: undo, tooltip: 'Undo adjustment', icon: const Icon(Icons.undo, color: Colors.white70)),
              IconButton(onPressed: redo, tooltip: 'Redo adjustment', icon: const Icon(Icons.redo, color: Colors.white70)),
              IconButton(onPressed: () => change(() { config = widget.initial.copy(); selected = 0; }), tooltip: 'Reset gradient', icon: const Icon(Icons.restart_alt, color: Colors.white70)),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: 190,
              width: double.infinity,
              child: LayoutBuilder(builder: (context, constraints) {
                final rect = Offset.zero & Size(constraints.maxWidth, constraints.maxHeight);
                Offset local(Offset p) => Offset(p.dx * rect.width, p.dy * rect.height);
                return GestureDetector(
                  onPanStart: (d) { _dragPoint = _nearestPoint(d.localPosition, rect); },
                  onPanUpdate: (d) {
                    if (_dragPoint < 0) return;
                    final p = Offset((d.localPosition.dx / rect.width).clamp(-.5, 1.5), (d.localPosition.dy / rect.height).clamp(-.5, 1.5));
                    final delta = Offset(d.delta.dx / rect.width, d.delta.dy / rect.height);
                    updateLive(() {
                      if (config.type == StudioGradientType.linear) {
                        if (_dragPoint == 0) config.start = p;
                        else if (_dragPoint == 1) config.end = p;
                        else { config.start = clampPoint(config.start + delta); config.end = clampPoint(config.end + delta); }
                      } else { config.center = p; }
                    });
                  },
                  child: CustomPaint(
                    painter: _GradientPreviewPainter(config.copy(), _dragPoint),
                    child: Stack(children: [
                      if (config.type == StudioGradientType.linear) ...[
                        _point(local(config.start), Colors.white, 'A'),
                        _point(local(config.end), scheme.primary, 'B'),
                      ] else _point(local(config.center), scheme.primary, 'C'),
                    ]),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('TYPE', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Expanded(child: SegmentedButton<StudioGradientType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: StudioGradientType.linear, label: Text('Linear')),
                  ButtonSegment(value: StudioGradientType.radial, label: Text('Radial')),
                  ButtonSegment(value: StudioGradientType.conic, label: Text('Conic')),
                ],
                selected: {config.type},
                onSelectionChanged: (v) => change(() => config.type = v.first),
              )),
            ]),
            if (config.type == StudioGradientType.radial)
              Row(children: [const SizedBox(width: 55, child: Text('Spread', style: TextStyle(color: Colors.white70, fontSize: 11))), Expanded(child: Slider(min: .05, max: 2, value: config.radius.clamp(.05, 2), onChangeStart: (_) => checkpoint(), onChanged: (v) => updateLive(() => config.radius = v)))]),
            if (config.type == StudioGradientType.conic)
              Row(children: [const SizedBox(width: 55, child: Text('Rotate', style: TextStyle(color: Colors.white70, fontSize: 11))), Expanded(child: Slider(min: -3.14159, max: 3.14159, value: config.rotation.clamp(-3.14159, 3.14159), onChangeStart: (_) => checkpoint(), onChanged: (v) => updateLive(() => config.rotation = v)))]),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Text('COLOUR STOPS  •  ${config.stops.length}/32', style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold))),
            const SizedBox(height: 7),
            SizedBox(height: 44, child: LayoutBuilder(builder: (context, box) => Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 0, right: 0, top: 13, child: Container(height: 18, decoration: BoxDecoration(gradient: config.toGradient(), borderRadius: BorderRadius.circular(5), border: Border.all(color: Colors.white24)))),
              for (int i = 0; i < config.stops.length; i++)
                Positioned(left: (config.stops[i].position * (box.maxWidth - 22)).clamp(0, box.maxWidth - 22), top: 5,
                  child: GestureDetector(
                    onTap: () => setState(() => selected = i),
                    onHorizontalDragStart: (_) => checkpoint(),
                    onHorizontalDragUpdate: (d) => moveStop(((config.stops[i].position * (box.maxWidth - 22) + d.delta.dx) / (box.maxWidth - 22)).clamp(0.0, 1.0)),
                    child: Container(width: 22, height: 34, decoration: BoxDecoration(color: config.stops[i].color, border: Border.all(color: selected == i ? Colors.white : Colors.black, width: selected == i ? 3 : 1.5), borderRadius: BorderRadius.circular(5))),
                  )),
            ]))),
            Row(children: [
              IconButton(onPressed: addStop, tooltip: 'Add colour stop', icon: const Icon(Icons.add_circle_outline, color: Colors.white)),
              IconButton(onPressed: removeStop, tooltip: 'Remove selected stop', icon: const Icon(Icons.remove_circle_outline, color: Colors.white)),
              IconButton(onPressed: () => setState(() => selected = (selected - 1 + config.stops.length) % config.stops.length), tooltip: 'Previous stop', icon: const Icon(Icons.chevron_left, color: Colors.white)),
              IconButton(onPressed: () => setState(() => selected = (selected + 1) % config.stops.length), tooltip: 'Next stop', icon: const Icon(Icons.chevron_right, color: Colors.white)),
              IconButton(
                onPressed: editColor,
                tooltip: 'Open Color Theory for selected stop',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.palette_outlined, color: Colors.white, size: 21),
              ),
            ]),
            Row(children: [
              Expanded(child: Text('Position  ${(active.position * 100).round()}%', style: const TextStyle(color: Colors.white70, fontSize: 11))),
              SizedBox(width: 190, child: Slider(min: 0, max: 1, value: active.position, onChangeStart: (_) => checkpoint(), onChanged: moveStop)),
            ]),
            if (selected < config.stops.length - 1)
              Row(children: [
                Expanded(child: Text('Blend midpoint  ${(active.midpoint * 100).round()}%', style: const TextStyle(color: Colors.white70, fontSize: 11))),
                SizedBox(width: 190, child: Slider(min: .05, max: .95, value: active.midpoint.clamp(.05, .95), onChangeStart: (_) => checkpoint(), onChanged: (v) => updateLive(() => active.midpoint = v))),
              ])
            else
              const Align(alignment: Alignment.centerLeft, child: Text('Last stop has no following transition', style: TextStyle(color: Colors.white38, fontSize: 10))),
            Row(children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
              const Spacer(),
              OutlinedButton.icon(onPressed: () => change(() {
                for (final stop in config.stops) { stop.position = 1 - stop.position; }
                config.stops.sort((a,b) => a.position.compareTo(b.position));
              }), icon: const Icon(Icons.swap_horiz), label: const Text('Reverse')),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => Navigator.pop(context, config.copy()), child: const Text('APPLY')),
            ]),
          ]),
        ),
      ),
    );
  }

  int _dragPoint = 0;
  int _nearestPoint(Offset p, Rect rect) {
    if (config.type != StudioGradientType.linear) {
      final center = Offset(config.center.dx * rect.width, config.center.dy * rect.height);
      return (p - center).distance <= 24 ? 2 : -1;
    }
    final a = Offset(config.start.dx * rect.width, config.start.dy * rect.height);
    final b = Offset(config.end.dx * rect.width, config.end.dy * rect.height);
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    if ((p - mid).distance < 18) return 2;
    if ((p - a).distance > 24 && (p - b).distance > 24) return -1;
    return (p - a).distance <= (p - b).distance ? 0 : 1;
  }

  Widget _point(Offset p, Color color, String label) => Positioned(
    left: p.dx - 13, top: p.dy - 13,
    child: IgnorePointer(child: Container(width: 26, height: 26, alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 2)),
      child: Text(label, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 10)))),
  );
}

class _GradientPreviewPainter extends CustomPainter {
  const _GradientPreviewPainter(this.config, this.dragPoint);
  final StudioGradientConfig config;
  final int dragPoint;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final checker = Paint()..color = const Color(0xFF777777);
    const cell = 12.0;
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        if (((x / cell).floor() + (y / cell).floor()).isEven) canvas.drawRect(Rect.fromLTWH(x,y,cell,cell), checker);
      }
    }
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), Paint()..shader = config.createShader(rect));
    if (config.type == StudioGradientType.linear) {
      final a = Offset(config.start.dx * size.width, config.start.dy * size.height);
      final b = Offset(config.end.dx * size.width, config.end.dy * size.height);
      canvas.drawLine(a, b, Paint()..color = Colors.white..strokeWidth = 2);
      for (final p in [a,b]) canvas.drawCircle(p, 9, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      canvas.drawCircle(mid, 7, Paint()..color = const Color(0xFFFFD166));
      canvas.drawCircle(mid, 7, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1.5);
    } else {
      final c = Offset(config.center.dx * size.width, config.center.dy * size.height);
      canvas.drawCircle(c, 10, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
      if (config.type == StudioGradientType.radial) canvas.drawCircle(c, config.radius * size.shortestSide, Paint()..color = Colors.white54..style = PaintingStyle.stroke);
    }
  }
  @override
  bool shouldRepaint(covariant _GradientPreviewPainter old) => old.config != config || old.dragPoint != dragPoint;
}
