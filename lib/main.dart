import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF3478DF),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DesignStudioApp());
}

const studioBlue = Color(0xFF3478DF);
const studioDark = Color(0xFF202020);

class DesignStudioApp extends StatelessWidget {
  const DesignStudioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Design Studio',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: studioDark,
      colorScheme: ColorScheme.fromSeed(seedColor: studioBlue, brightness: Brightness.dark)),
    home: const StudioHomePage(),
  );
}

enum LayerKind { text, shape, image }
class DesignLayer {
  DesignLayer(this.id, this.name, this.kind, {this.text = '', this.x = .06, this.y = .58, this.fontSize = 30, this.color = const Color(0xFF222222)});
  final int id;
  String name;
  final LayerKind kind;
  String text;
  double x;
  double y;
  double fontSize;
  Color color;
  bool visible = true;
  bool locked = false;
  String? imageData;
  String shapeType = 'Rectangle';
  double rotation = 0;
  double scale = 1;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'kind': kind.name, 'text': text,
    'x': x, 'y': y, 'fontSize': fontSize, 'color': color.value,
    'visible': visible, 'locked': locked, 'imageData': imageData, 'shapeType': shapeType,
    'rotation': rotation, 'scale': scale,
  };

  factory DesignLayer.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'text';
    return DesignLayer(
      json['id'] as int,
      json['name'] as String? ?? 'Layer',
      LayerKind.values.firstWhere((value) => value.name == kindName, orElse: () => LayerKind.text),
      text: json['text'] as String? ?? '',
      x: (json['x'] as num?)?.toDouble() ?? .06,
      y: (json['y'] as num?)?.toDouble() ?? .58,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 30,
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF222222),
    )..visible = json['visible'] as bool? ?? true
     ..locked = json['locked'] as bool? ?? false
     ..imageData = json['imageData'] as String?
     ..shapeType = json['shapeType'] as String? ?? 'Rectangle'
     ..rotation = (json['rotation'] as num?)?.toDouble() ?? 0
     ..scale = (json['scale'] as num?)?.toDouble() ?? 1;
  }
}

class StudioHomePage extends StatefulWidget {
  const StudioHomePage({super.key});
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends State<StudioHomePage> {
  final List<DesignLayer> layers = [
    DesignLayer(1, 'Headline', LayerKind.text, text: 'YOUR DESIGN\nSTARTS HERE'),
  ];
  int selectedId = 1;
  int nextId = 2;
  final List<List<DesignLayer>> undoStack = [];
  final List<List<DesignLayer>> redoStack = [];
  final GlobalKey canvasKey = GlobalKey();
  String projectTitle = 'Untitled design';
  int activeTab = 0;
  bool grid = false;
  double zoom = 1;
  String preset = 'Default';

  DesignLayer? get selected {
    for (final item in layers) {
      if (item.id == selectedId) return item;
    }
    return null;
  }

  List<DesignLayer> _copyLayers() => layers.map((item) => DesignLayer(
    item.id, item.name, item.kind, text: item.text, x: item.x, y: item.y,
    fontSize: item.fontSize, color: item.color,
  )..visible = item.visible..locked = item.locked..imageData = item.imageData..shapeType = item.shapeType
    ..rotation = item.rotation..scale = item.scale).toList();

  void _recordHistory() {
    undoStack.add(_copyLayers());
    if (undoStack.length > 60) undoStack.removeAt(0);
    redoStack.clear();
  }

  void undo() {
    if (undoStack.isEmpty) { toast('Nothing to undo yet.'); return; }
    setState(() {
      redoStack.add(_copyLayers());
      layers..clear()..addAll(undoStack.removeLast());
      selectedId = layers.isEmpty ? -1 : layers.first.id;
    });
  }

  void redo() {
    if (redoStack.isEmpty) { toast('Nothing to redo yet.'); return; }
    setState(() {
      undoStack.add(_copyLayers());
      layers..clear()..addAll(redoStack.removeLast());
      selectedId = layers.isEmpty ? -1 : layers.first.id;
    });
  }

  void toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message), behavior: SnackBarBehavior.floating));
  }

  void add(LayerKind kind) {
    _recordHistory();
    setState(() {
      final label = kind == LayerKind.text ? 'New text' :
          kind == LayerKind.shape ? 'New shape' : 'Image placeholder';
      final item = DesignLayer(nextId++, label, kind,
        text: kind == LayerKind.text ? 'DOUBLE TAP TO EDIT' : '');
      layers.insert(0, item);
      selectedId = item.id;
    });
  }

  void transformSelected({double rotationDelta = 0, double scaleFactor = 1}) {
    if (selected == null || selected!.locked) return;
    _recordHistory();
    setState(() {
      selected!.rotation += rotationDelta;
      selected!.scale = (selected!.scale * scaleFactor).clamp(.2, 4.0);
    });
  }

  void addShape(String type) {
    _recordHistory();
    setState(() {
      final layer = DesignLayer(nextId++, type, LayerKind.shape, x: .35, y: .35, color: studioBlue);
      layer.shapeType = type;
      layers.insert(0, layer);
      selectedId = layer.id;
    });
  }

  void deleteLayer(int id) {
    _recordHistory();
    setState(() {
      layers.removeWhere((item) => item.id == id);
      selectedId = layers.isEmpty ? -1 : layers.first.id;
    });
  }

  void duplicateLayer(int id) {
    final matches = layers.where((item) => item.id == id);
    if (matches.isEmpty) return;
    final source = matches.first;
    _recordHistory();
    setState(() {
      final copy = DesignLayer(nextId++, '${source.name} copy', source.kind,
        text: source.text, x: (source.x + .04).clamp(0.0, .88),
        y: (source.y + .04).clamp(0.0, .88), fontSize: source.fontSize, color: source.color)
        ..visible = source.visible..locked = false
        ..imageData = source.imageData..shapeType = source.shapeType
        ..rotation = source.rotation..scale = source.scale;
      layers.insert(0, copy);
      selectedId = copy.id;
    });
  }

  void moveLayer(int id, Offset delta, double side) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked || side <= 0) return;
    setState(() {
      matches.first.x = (matches.first.x + delta.dx / side).clamp(0.0, .88);
      matches.first.y = (matches.first.y + delta.dy / side).clamp(0.0, .88);
    });
  }

  void changeTextStyle({double? fontSize, Color? color}) {
    if (selected == null || selected!.kind != LayerKind.text) return;
    _recordHistory();
    setState(() {
      if (fontSize != null) selected!.fontSize = fontSize;
      if (color != null) selected!.color = color;
    });
  }

  Map<String, dynamic> _projectDocument() => {
    'format': 'offline-design-studio', 'version': 1, 'title': projectTitle,
    'canvas': {'width': 1080, 'height': 1080},
    'layers': layers.map((item) => item.toJson()).toList(),
  };

  Future<void> saveProject() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('studio_projects_v1') ?? <String>[];
      final document = _projectDocument();
      final encoded = jsonEncode(document);
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      saved.removeWhere((entry) {
        try { return (jsonDecode(entry) as Map<String, dynamic>)['id'] == id; }
        catch (_) { return false; }
      });
      saved.insert(0, jsonEncode({'id': id, 'title': projectTitle, 'savedAt': DateTime.now().toIso8601String(), 'document': document}));
      if (saved.length > 50) saved.removeRange(50, saved.length);
      await prefs.setStringList('studio_projects_v1', saved);
      toast('Project saved on this device.');
    } catch (error) { toast('Could not save project: $error'); }
  }

  void _restoreProject(Map<String, dynamic> data) {
    if (data['format'] != 'offline-design-studio' || data['layers'] is! List) {
      toast('This is not a supported Design Studio project.'); return;
    }
    final restored = (data['layers'] as List)
      .map((item) => DesignLayer.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    setState(() {
      layers..clear()..addAll(restored);
      projectTitle = data['title'] as String? ?? 'Imported design';
      selectedId = layers.isEmpty ? -1 : layers.first.id;
      nextId = layers.fold<int>(0, (value, item) => item.id > value ? item.id : value) + 1;
      undoStack.clear(); redoStack.clear();
    });
    toast('Project opened successfully.');
  }

  Future<void> _importProjectFile() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json'], withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final data = jsonDecode(utf8.decode(picked.files.single.bytes!)) as Map<String, dynamic>;
      _restoreProject(data);
    } catch (error) { toast('Could not open project: $error'); }
  }

  Future<void> openProject() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entries = prefs.getStringList('studio_projects_v1') ?? <String>[];
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context, isScrollControlled: true,
        backgroundColor: const Color(0xFF191A20),
        builder: (sheetContext) => SafeArea(child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .65,
          child: Column(children: [
            _SheetTitle('My projects'),
            ListTile(
              leading: const Icon(Icons.file_open),
              title: const Text('Import project file'),
              subtitle: const Text('Open a Design Studio .json file'),
              onTap: () { Navigator.pop(sheetContext); _importProjectFile(); },
            ),
            const Divider(),
            Expanded(child: entries.isEmpty
              ? const Center(child: Text('No saved projects yet. Tap Save to keep your first design.'))
              : ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    try {
                      final entry = jsonDecode(entries[index]) as Map<String, dynamic>;
                      final title = entry['title'] as String? ?? 'Untitled design';
                      final savedAt = entry['savedAt'] as String? ?? '';
                      return ListTile(
                        leading: const Icon(Icons.design_services_outlined),
                        title: Text(title),
                        subtitle: Text(savedAt.replaceFirst('T', ' ').split('.').first),
                        trailing: IconButton(
                          tooltip: 'Delete project',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            entries.removeAt(index);
                            await prefs.setStringList('studio_projects_v1', entries);
                            Navigator.pop(sheetContext);
                            openProject();
                          },
                        ),
                        onTap: () {
                          final doc = Map<String, dynamic>.from(entry['document'] as Map);
                          Navigator.pop(sheetContext);
                          _restoreProject(doc);
                        },
                      );
                    } catch (_) { return const ListTile(title: Text('Unreadable saved project')); }
                  },
                )),
          ]),
        )),
      );
    } catch (error) { toast('Could not load projects: $error'); }
  }

  Future<void> importImage() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      _recordHistory();
      setState(() {
        final item = DesignLayer(nextId++, file.name, LayerKind.image, x: .12, y: .18);
        item.imageData = base64Encode(file.bytes!);
        layers.insert(0, item);
        selectedId = item.id;
      });
    } catch (error) { toast('Could not import image: $error'); }
  }

  Future<void> exportPng() async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = canvasKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) { toast('Canvas is not ready to export yet.'); return; }
      final ui.Image image = await renderObject.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw Exception('PNG encoding failed');
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as PNG', fileName: 'design_studio.png',
        type: FileType.custom, allowedExtensions: ['png'], bytes: byteData.buffer.asUint8List());
      if (savedPath != null) toast('PNG exported successfully.');
    } catch (error) { toast('Export failed: $error'); }
  }

  void editText() {
    final controller = TextEditingController(
      text: selected != null && selected!.kind == LayerKind.text ? selected!.text : '');
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true,
      backgroundColor: const Color(0xFF191A20),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _SheetTitle('Text editor'),
          TextField(controller: controller, maxLines: 3,
            decoration: const InputDecoration(hintText: 'Type your design text', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          const SizedBox(height: 14),
          const Text('FONT SIZE', style: TextStyle(fontSize: 11, letterSpacing: 1.1, color: Colors.white60)),
          Slider(
            min: 12,
            max: 100,
            divisions: 44,
            value: (selected?.fontSize ?? 30).clamp(12, 100),
            onChanged: (value) => changeTextStyle(fontSize: value),
          ),
          const SizedBox(height: 4),
          const Text('TEXT COLOUR', style: TextStyle(fontSize: 11, letterSpacing: 1.1, color: Colors.white60)),
          const SizedBox(height: 9),
          Wrap(spacing: 12, children: [
            for (final colour in <Color>[
              Color(0xFF222222), Color(0xFFFFFFFF), Color(0xFF3478DF),
              Color(0xFFE65353), Color(0xFF20A477), Color(0xFFFFB52E),
              Color(0xFF8B5CF6), Color(0xFFEC4899),
            ])
              InkWell(
                onTap: () => changeTextStyle(color: colour),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54, width: 1),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () {
              if (selected == null || selected!.kind != LayerKind.text) add(LayerKind.text);
              setState(() { selected!.text = controller.text; });
              Navigator.pop(sheetContext);
            }, child: const Text('Apply text'))),
        ]),
      ),
    );
  }

  void showLayers() {
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: const Color(0xFF191A20),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 390, child: Column(children: [
        _SheetTitle('Layers'),
        Expanded(child: ListView.builder(itemCount: layers.length, itemBuilder: (context, index) {
          final layer = layers[index];
          return ListTile(
            selected: layer.id == selectedId,
            leading: Icon(layer.kind == LayerKind.text ? Icons.title :
              layer.kind == LayerKind.shape ? Icons.crop_square : Icons.image_outlined),
            title: Text(layer.name),
            subtitle: Text(layer.kind.name.toUpperCase()),
            trailing: Wrap(spacing: 0, children: [
              IconButton(tooltip: 'Duplicate layer', onPressed: () { duplicateLayer(layer.id); Navigator.pop(sheetContext); },
                icon: const Icon(Icons.copy, size: 19)),
              IconButton(tooltip: 'Toggle visibility', onPressed: () => setState(() => layer.visible = !layer.visible),
                icon: Icon(layer.visible ? Icons.visibility : Icons.visibility_off, size: 19)),
              IconButton(tooltip: 'Lock layer', onPressed: () => setState(() => layer.locked = !layer.locked),
                icon: Icon(layer.locked ? Icons.lock : Icons.lock_open, size: 19)),
              IconButton(tooltip: 'Delete layer', onPressed: () { deleteLayer(layer.id); Navigator.pop(sheetContext); },
                icon: const Icon(Icons.delete_outline, size: 19, color: Colors.redAccent)),
            ]),
            onTap: () { setState(() => selectedId = layer.id); Navigator.pop(sheetContext); },
          );
        })),
      ]))),
    );
  }

  void showAddMenu() {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF191A20),
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _SheetTitle('Add to canvas'),
        _MenuItem(Icons.title, 'Text', () { Navigator.pop(sheetContext); add(LayerKind.text); editText(); }),
        _MenuItem(Icons.crop_square, 'Shape', () { Navigator.pop(sheetContext); add(LayerKind.shape); }),
        _MenuItem(Icons.image_outlined, 'Image', () { Navigator.pop(sheetContext); importImage(); }),
      ])));
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF191A20),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 250, child: Column(children: [
        _SheetTitle(title),
        Expanded(child: ListView(scrollDirection: Axis.horizontal, children: options.map((option) =>
          GestureDetector(onTap: () {
            if (title == 'Design presets') setState(() => preset = option);
            if (title == 'Shapes') addShape(option);
            if (title == 'More tools') {
              if (option == 'Rotate left') transformSelected(rotationDelta: -math.pi / 12);
              if (option == 'Rotate right') transformSelected(rotationDelta: math.pi / 12);
              if (option == 'Scale up') transformSelected(scaleFactor: 1.15);
              if (option == 'Scale down') transformSelected(scaleFactor: .87);
            }
            Navigator.pop(sheetContext);
          }, child: Container(width: 118, margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: LinearGradient(colors: _colors(option)), borderRadius: BorderRadius.circular(7)),
            alignment: Alignment.center, child: Text(option, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w300)),
          ))).toList())),
      ]))));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: editText,
        onMore: () => showOptions('More tools', ['Rotate left', 'Rotate right', 'Scale up', 'Scale down', 'Canvas size', 'Export settings', 'Preferences']),
        onUndo: undo,
        onZoom: () => setState(() => zoom = zoom >= 1.5 ? .75 : zoom + .25),
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: editText, onShape: () => add(LayerKind.shape))),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: selectedId, zoom: zoom, grid: grid, onSelect: (id) => setState(() => selectedId = id), onMove: moveLayer, onMoveStart: _recordHistory)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: (id) => setState(() => selectedId = id))),
          ])
        : _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: selectedId, zoom: zoom, grid: grid, onSelect: (id) => setState(() => selectedId = id), onMove: moveLayer, onMoveStart: _recordHistory)),
      if (!desktop) _PresetTray(preset: preset,
        onPreset: (value) => setState(() => preset = value),
        onProjects: openProject),
      if (!desktop) _BottomBar(active: activeTab, onTap: (index) {
        setState(() => activeTab = index);
        if (index == 0) showOptions('Design presets', ['Default', 'Thin', 'Bold', 'Neon', 'Editorial']);
        if (index == 1) editText();
        if (index == 2) showOptions('Shapes', ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon']);
        if (index == 3) showLayers();
        if (index == 4) showOptions('Effects', ['Shadow', 'Glow', 'Blur', 'Stroke', 'Gradient']);
      }),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onMore, required this.onUndo, required this.onZoom,
    required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onMore, onUndo, onZoom, onGrid, onLayers;
  Widget _button(IconData icon, String tip, VoidCallback action) =>
    Expanded(child: IconButton(tooltip: tip, onPressed: action,
      padding: const EdgeInsets.symmetric(vertical: 8),
      icon: Icon(icon, color: Colors.white, size: 27)));
  @override
  Widget build(BuildContext context) => Container(color: studioBlue, child: Column(children: [
    Row(children: [
      _button(Icons.add, 'Add', onAdd),
      _button(Icons.save, 'Save', onSave),
      _button(Icons.share, 'Share', onShare),
      _button(Icons.format_quote, 'Text', onText),
      _button(Icons.more_vert, 'More', onMore),
    ]),
    Row(children: [
      const Expanded(child: Padding(padding: EdgeInsets.only(left: 14),
        child: Text('DESIGN STUDIO', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic)))),
      _button(Icons.undo, 'Undo', onUndo),
      _button(Icons.zoom_in, 'Zoom', onZoom),
      _button(Icons.grid_on, 'Grid', onGrid),
      _button(Icons.layers, 'Layers', onLayers),
    ]),
  ]));
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.grid, required this.onSelect, required this.onMove, required this.onMoveStart});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool grid;
  final ValueChanged<int> onSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final side = (constraints.maxWidth - 16).clamp(120.0, constraints.maxHeight - 28);
    final visible = layers.where((item) => item.visible).toList();
    return Container(color: studioDark, child: Stack(children: [
      Center(child: Transform.scale(scale: zoom, child: RepaintBoundary(key: repaintKey, child: Container(
        width: side, height: side, clipBehavior: Clip.hardEdge,
        decoration: const BoxDecoration(color: Colors.white),
        child: Stack(children: [
          if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          ...visible.reversed.map((layer) => _CanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, onTap: () => onSelect(layer.id), onMove: (delta) => onMove(layer.id, delta, side), onMoveStart: onMoveStart)),
        ]),
      )))),
      Positioned(left: 12, bottom: 8, child: Text('1080 × 1080 px  •  ' + (zoom * 100).round().toString() + '%',
        style: const TextStyle(color: Colors.white54, fontSize: 11))),
    ]));
  });
}

class _CanvasLayer extends StatelessWidget {
  const _CanvasLayer({required this.layer, required this.selected, required this.canvasSide, required this.onTap, required this.onMove, required this.onMoveStart});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final VoidCallback onTap;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected)));
    } else if (layer.kind == LayerKind.image) {
      content = layer.imageData == null
        ? Container(width: 120, height: 90, color: const Color(0xFFE7E7E7),
            child: const Icon(Icons.add_photo_alternate_outlined, color: Colors.black45, size: 38))
        : Image.memory(base64Decode(layer.imageData!), width: 160, height: 160, fit: BoxFit.contain);
    } else {
      content = Container(padding: const EdgeInsets.all(5),
        decoration: selected ? BoxDecoration(border: Border.all(color: studioBlue, width: 1.5)) : null,
        child: Text(layer.text, style: TextStyle(color: layer.color, fontSize: layer.fontSize,
          height: 1, fontWeight: FontWeight.w800)));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasSide,
      child: GestureDetector(onTap: onTap, onPanStart: (_) { onTap(); onMoveStart(); },
        onPanUpdate: (details) => onMove(details.delta),
        child: Opacity(opacity: layer.visible ? 1 : 0,
          child: Transform.rotate(angle: layer.rotation,
            child: Transform.scale(scale: layer.scale, child: content)))));
  }
}

class _PresetTray extends StatelessWidget {
  const _PresetTray({required this.preset, required this.onPreset, required this.onProjects});
  final String preset;
  final ValueChanged<String> onPreset;
  final VoidCallback onProjects;
  @override
  Widget build(BuildContext context) => Container(height: 112, color: const Color(0xFFF5F5F5), child: Row(children: [
    SizedBox(width: 92, child: InkWell(onTap: onProjects, child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.folder_open, size: 38, color: Colors.black54), SizedBox(height: 5),
      Text('my projects', style: TextStyle(color: Colors.black54, fontSize: 12)),
    ]))),
    Container(width: 1, height: 76, color: Colors.black12),
    Expanded(child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      children: ['Default', 'THIN', 'THIN 2', 'Bold', 'Neon'].map((name) => GestureDetector(onTap: () => onPreset(name),
        child: Container(width: 104, margin: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(gradient: LinearGradient(colors: _colors(name)),
            border: Border.all(color: preset == name ? studioBlue : Colors.black12, width: preset == name ? 2 : 1)),
          alignment: Alignment.center, child: Text(name, style: const TextStyle(color: Colors.white70, fontSize: 24, fontWeight: FontWeight.w200))))).toList())),
  ]));
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF416B60), Color(0xFFB2B77C)];
  if (name.toLowerCase().contains('thin')) return const [Color(0xFF9BA5AA), Color(0xFF202A35)];
  if (name == 'Bold') return const [Color(0xFFCE5A3D), Color(0xFF5C202B)];
  if (name == 'Neon') return const [Color(0xFF1C235B), Color(0xFF742FA0)];
  return const [Color(0xFF344A5C), Color(0xFF121C2B)];
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.active, required this.onTap});
  final int active;
  final ValueChanged<int> onTap;
  static const icons = [Icons.palette_outlined, Icons.text_fields, Icons.hexagon_outlined, Icons.layers_outlined, Icons.auto_awesome];
  static const labels = ['Design', 'Text', 'Shapes', 'Objects', 'Effects'];
  @override
  Widget build(BuildContext context) => Container(height: 62, color: const Color(0xFFFAFAFA),
    child: Row(children: List.generate(5, (i) => Expanded(child: InkWell(onTap: () => onTap(i),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icons[i], size: 28, color: active == i ? studioBlue : Colors.black26),
        const SizedBox(height: 2),
        Text(labels[i], style: TextStyle(fontSize: 9, color: active == i ? studioBlue : Colors.black38)),
      ]))))));
}

class _DesktopTools extends StatelessWidget {
  const _DesktopTools({required this.onText, required this.onShape});
  final VoidCallback onText, onShape;
  @override
  Widget build(BuildContext context) => Container(color: const Color(0xFF191A20), child: Column(children: [
    IconButton(onPressed: onText, icon: const Icon(Icons.title)),
    IconButton(onPressed: onShape, icon: const Icon(Icons.crop_square)),
    const IconButton(onPressed: null, icon: Icon(Icons.image_outlined)),
  ]));
}

class _DesktopLayers extends StatelessWidget {
  const _DesktopLayers({required this.layers, required this.selectedId, required this.onSelect});
  final List<DesignLayer> layers;
  final int selectedId;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Container(color: const Color(0xFF191A20), child: Column(children: [
    const ListTile(title: Text('LAYERS')),
    Expanded(child: ListView(children: layers.map((item) => ListTile(selected: item.id == selectedId,
      title: Text(item.name), onTap: () => onSelect(item.id))).toList())),
  ]));
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: Row(children: [
    Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
  ]));
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(leading: Icon(icon), title: Text(label), onTap: onTap);
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({required this.type, required this.color, required this.selected});
  final String type;
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.fill;
    final rect = Offset.zero & size;
    if (type == 'Circle') {
      canvas.drawCircle(rect.center, size.shortestSide * .46, paint);
    } else if (type == 'Triangle' || type == 'Star' || type == 'Polygon') {
      final path = Path();
      final count = type == 'Triangle' ? 3 : type == 'Star' ? 10 : 6;
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / count;
        final radius = type == 'Star' && i.isOdd ? size.shortestSide * .21 : size.shortestSide * .46;
        final point = Offset(size.width / 2 + radius * math.cos(angle), size.height / 2 + radius * math.sin(angle));
        if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
      }
      path.close();
      canvas.drawPath(path, paint);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4)), paint);
    }
    if (selected) {
      final outline = Paint()..color = Colors.deepOrange..style = PaintingStyle.stroke..strokeWidth = 2;
      canvas.drawRect(rect.deflate(1), outline);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color || oldDelegate.selected != selected;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black12..strokeWidth = .5;
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
