import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' as fw;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF111318),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF111318),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DesignStudioApp());
}

const studioBlue = Color(0xFFD5F36A); // electric-lime signature accent
const studioDark = Color(0xFF111318);
const studioPanel = Color(0xFF1B1E25);
const studioMuted = Color(0xFF9299A8);

class DesignStudioApp extends StatelessWidget {
  const DesignStudioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Design Studio',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: studioDark,
      cardColor: studioPanel,
      dividerColor: const Color(0xFF303540),
      colorScheme: ColorScheme.fromSeed(seedColor: studioBlue, brightness: Brightness.dark).copyWith(primary: studioBlue, onPrimary: const Color(0xFF111318), surface: studioPanel)),
    home: const StudioHomePage(),
  );
}

enum LayerKind { text, shape, image, bezier, draw }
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
  bool bold = true;
  bool italic = false;
  String fontFamily = 'Roboto';
  double letterSpacing = 0;
  TextAlign textAlign = TextAlign.center;
  double opacity = 1;
  double outlineWidth = 0;
  Color outlineColor = const Color(0xFF171920);
  bool shadowEnabled = false;
  double shadowBlur = 6;
  bool gradientEnabled = false;
  Color gradientStart = const Color(0xFFFFB347);
  Color gradientEnd = const Color(0xFFFF4D8D);
  bool backgroundEnabled = false;
  Color textBackgroundColor = const Color(0xFF252A35);
  double backgroundPadding = 8;
  double backgroundRadius = 8;
  bool uppercase = false;
  bool visible = true;
  bool locked = false;
  String? imageData;
  String shapeType = 'Rectangle';
  List<Offset> bezierPoints = [];
  List<List<Offset>> drawStrokes = [];
  double drawStrokeWidth = 5;
  bool bezierClosed = false;
  double bezierStrokeWidth = 5;
  double shapeStrokeWidth = 0;
  Color shapeStrokeColor = const Color(0xFF171920);
  String imageFilter = 'Original';
  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  double blur = 0;
  bool flipHorizontal = false;
  double rotation = 0;
  double scale = 1;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'kind': kind.name, 'text': text,
    'x': x, 'y': y, 'fontSize': fontSize, 'color': color.value,
    'bold': bold, 'italic': italic, 'fontFamily': fontFamily,
    'letterSpacing': letterSpacing, 'textAlign': textAlign.name,
    'opacity': opacity, 'outlineWidth': outlineWidth, 'outlineColor': outlineColor.value,
    'shadowEnabled': shadowEnabled, 'shadowBlur': shadowBlur,
    'gradientEnabled': gradientEnabled, 'gradientStart': gradientStart.value, 'gradientEnd': gradientEnd.value,
    'backgroundEnabled': backgroundEnabled, 'textBackgroundColor': textBackgroundColor.value,
    'backgroundPadding': backgroundPadding, 'backgroundRadius': backgroundRadius, 'uppercase': uppercase,
    'visible': visible, 'locked': locked, 'imageData': imageData, 'shapeType': shapeType,
    'bezierPoints': bezierPoints.map((point) => {'x': point.dx, 'y': point.dy}).toList(),
    'drawStrokes': drawStrokes.map((stroke) => stroke.map((point) => {'x': point.dx, 'y': point.dy}).toList()).toList(),
    'drawStrokeWidth': drawStrokeWidth,
    'bezierClosed': bezierClosed, 'bezierStrokeWidth': bezierStrokeWidth,
    'shapeStrokeWidth': shapeStrokeWidth, 'shapeStrokeColor': shapeStrokeColor.value,
    'imageFilter': imageFilter, 'brightness': brightness, 'contrast': contrast,
    'saturation': saturation, 'blur': blur, 'flipHorizontal': flipHorizontal,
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
     ..bezierPoints = ((json['bezierPoints'] as List?) ?? []).map((point) {
       final data = Map<String, dynamic>.from(point as Map);
       return Offset((data['x'] as num).toDouble(), (data['y'] as num).toDouble());
     }).toList()
     ..drawStrokes = ((json['drawStrokes'] as List?) ?? []).map((stroke) => (stroke as List).map((point) {
       final data = Map<String, dynamic>.from(point as Map);
       return Offset((data['x'] as num).toDouble(), (data['y'] as num).toDouble());
     }).toList()).toList()
     ..drawStrokeWidth = (json['drawStrokeWidth'] as num?)?.toDouble() ?? 5
     ..bezierClosed = json['bezierClosed'] as bool? ?? false
     ..bezierStrokeWidth = (json['bezierStrokeWidth'] as num?)?.toDouble() ?? 5
     ..shapeStrokeWidth = (json['shapeStrokeWidth'] as num?)?.toDouble() ?? 0
     ..shapeStrokeColor = Color((json['shapeStrokeColor'] as num?)?.toInt() ?? 0xFF171920)
     ..imageFilter = json['imageFilter'] as String? ?? 'Original'
     ..brightness = (json['brightness'] as num?)?.toDouble() ?? 0
     ..contrast = (json['contrast'] as num?)?.toDouble() ?? 0
     ..saturation = (json['saturation'] as num?)?.toDouble() ?? 0
     ..blur = (json['blur'] as num?)?.toDouble() ?? 0
     ..flipHorizontal = json['flipHorizontal'] as bool? ?? false
     ..rotation = (json['rotation'] as num?)?.toDouble() ?? 0
     ..scale = (json['scale'] as num?)?.toDouble() ?? 1
     ..bold = json['bold'] as bool? ?? true
     ..italic = json['italic'] as bool? ?? false
     ..fontFamily = json['fontFamily'] as String? ?? 'Roboto'
     ..letterSpacing = (json['letterSpacing'] as num?)?.toDouble() ?? 0
     ..textAlign = TextAlign.values.firstWhere((value) => value.name == (json['textAlign'] as String? ?? 'center'), orElse: () => TextAlign.center)
     ..opacity = (json['opacity'] as num?)?.toDouble() ?? 1
     ..outlineWidth = (json['outlineWidth'] as num?)?.toDouble() ?? 0
     ..outlineColor = Color((json['outlineColor'] as num?)?.toInt() ?? 0xFF171920)
     ..shadowEnabled = json['shadowEnabled'] as bool? ?? false
     ..shadowBlur = (json['shadowBlur'] as num?)?.toDouble() ?? 6
     ..gradientEnabled = json['gradientEnabled'] as bool? ?? false
     ..gradientStart = Color((json['gradientStart'] as num?)?.toInt() ?? 0xFFFFB347)
     ..gradientEnd = Color((json['gradientEnd'] as num?)?.toInt() ?? 0xFFFF4D8D)
     ..backgroundEnabled = json['backgroundEnabled'] as bool? ?? false
     ..textBackgroundColor = Color((json['textBackgroundColor'] as num?)?.toInt() ?? 0xFF252A35)
     ..backgroundPadding = (json['backgroundPadding'] as num?)?.toDouble() ?? 8
     ..backgroundRadius = (json['backgroundRadius'] as num?)?.toDouble() ?? 8
     ..uppercase = json['uppercase'] as bool? ?? false;
  }
}

class StudioHomePage extends StatefulWidget {
  const StudioHomePage({super.key});
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends fw.State<StudioHomePage> {
  final List<DesignLayer> layers = [
    DesignLayer(1, 'Headline', LayerKind.text, text: 'YOUR DESIGN\nSTARTS HERE'),
  ];
  int selectedId = 1;
  final Set<int> selectedIds = {1};
  final Set<int> groupedIds = {};
  int nextId = 2;
  final List<List<DesignLayer>> undoStack = [];
  final List<List<DesignLayer>> redoStack = [];
  final GlobalKey canvasKey = GlobalKey();
  String projectTitle = 'Untitled design';
  int activeTab = 0;
  String? quickTool;
  int canvasWidth = 1080;
  int canvasHeight = 1080;
  StateSetter? _toolPanelSetState;
  bool exportingCanvas = false;
  final Map<String, String> installedFonts = {};
  final List<Color> studioSwatches = const [Color(0xFFF4F1E8), Color(0xFF171920), Color(0xFFD5F36A), Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5), Color(0xFF6AA8FF), Color(0xFFFFC857)];
  bool grid = false;
  bool layersPanelOpen = false;
  double? verticalGuideX;
  double? horizontalGuideY;
  double zoom = 1;
  String preset = 'Default';
  List<Color> canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)];

  @override
  void initState() {
    super.initState();
    _restoreInstalledFonts();
  }

  List<String> get availableFonts => [
    'Roboto', 'Serif', 'Monospace', 'Cursive', ...installedFonts.keys,
  ];

  Future<void> _restoreInstalledFonts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('studio_custom_fonts_v1');
      if (raw == null) return;
      final saved = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final entry in saved.entries) {
        try {
          final bytes = base64Decode(entry.value as String);
          if (bytes.lengthInBytes > 2 * 1024 * 1024) continue;
          final loader = FontLoader(entry.key)
            ..addFont(Future.value(ByteData.sublistView(bytes)));
          await loader.load();
          installedFonts[entry.key] = entry.value as String;
        } catch (_) {
          // Skip invalid fonts without blocking the editor startup.
        }
      }
      if (mounted) _updateToolPanel(() {});
    } catch (_) {
      // Built-in fonts remain available if local font data cannot be restored.
    }
  }

  Future<void> _installFont(String family, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.lengthInBytes > 2 * 1024 * 1024) {
      toast('Font files must be smaller than 2 MB.');
      return;
    }
    if (availableFonts.contains(family)) {
      toast('$family is already available in Font Studio.');
      return;
    }
    try {
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      installedFonts[family] = base64Encode(bytes);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('studio_custom_fonts_v1', jsonEncode(installedFonts));
      if (mounted) {
        _updateToolPanel(() {});
        toast('$family installed and ready to use.');
      }
    } catch (error) {
      toast('Could not install $family: $error');
    }
  }

  Future<void> importFont() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf'],
        withData: true,
      );
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      final family = file.name
        .replaceFirst(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
        .trim();
      if (family.isEmpty) {
        toast('That font file does not have a usable name.');
        return;
      }
      await _installFont(family, file.bytes!);
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> downloadFont(String family) async {
    const urls = <String, String>{
      'Poppins': 'https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/Poppins-Regular.ttf',
      'Montserrat': 'https://raw.githubusercontent.com/google/fonts/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf',
      'Oswald': 'https://raw.githubusercontent.com/google/fonts/main/ofl/oswald/Oswald%5Bwght%5D.ttf',
      'Lato': 'https://raw.githubusercontent.com/google/fonts/main/ofl/lato/Lato-Regular.ttf',
      'Playfair Display': 'https://raw.githubusercontent.com/google/fonts/main/ofl/playfairdisplay/PlayfairDisplay%5Bwght%5D.ttf',
      'Bebas Neue': 'https://raw.githubusercontent.com/google/fonts/main/ofl/bebasneue/BebasNeue-Regular.ttf',
    };
    final url = urls[family];
    if (url == null) return;
    try {
      toast('Downloading $family…');
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw Exception('Font server returned HTTP ${response.statusCode}');
      }
      await _installFont(family, response.bodyBytes);
    } catch (_) {
      toast('Could not download $family. Check your connection and try again.');
    }
  }

  void showFontLibrary() {
    const families = ['Poppins', 'Montserrat', 'Oswald', 'Lato', 'Playfair Display', 'Bebas Neue'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: SizedBox(
        height: 390,
        child: Column(children: [
          const _SheetTitle('Download fonts'),
          Expanded(child: ListView(children: families.map((family) => ListTile(
            leading: const Icon(Icons.text_fields, color: studioBlue),
            title: Text(family),
            subtitle: Text(availableFonts.contains(family) ? 'Installed' : 'Download for offline use'),
            trailing: Icon(availableFonts.contains(family) ? Icons.check_circle : Icons.download),
            onTap: availableFonts.contains(family) ? null : () {
              Navigator.pop(sheetContext);
              downloadFont(family);
            },
          )).toList())),
        ]),
      )),
    );
  }

  DesignLayer? get selected {
    for (final item in layers) {
      if (item.id == selectedId) return item;
    }
    return null;
  }

  List<DesignLayer> _copyLayers() =>
      layers.map((item) => DesignLayer.fromJson(item.toJson())).toList();

  void _updateToolPanel(VoidCallback update) {
    setState(update);
    _toolPanelSetState?.call(() {});
  }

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
      selectedIds..clear();
      if (selectedId >= 0) selectedIds.add(selectedId);
    });
  }

  void redo() {
    if (redoStack.isEmpty) { toast('Nothing to redo yet.'); return; }
    setState(() {
      undoStack.add(_copyLayers());
      layers..clear()..addAll(redoStack.removeLast());
      selectedId = layers.isEmpty ? -1 : layers.first.id;
      selectedIds..clear();
      if (selectedId >= 0) selectedIds.add(selectedId);
    });
  }

  void toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message), behavior: SnackBarBehavior.floating));
  }

  void selectLayer(int id) {
    if (selectedId == id && selectedIds.length == 1 && selectedIds.contains(id)) return;
    setState(() { selectedId = id; selectedIds..clear()..add(id); });
  }

  void openSelectedTools(int id) {
    selectLayer(id);
    final item = layers.firstWhere((entry) => entry.id == id);
    _openToolPanel(item.kind == LayerKind.text ? 1 :
        item.kind == LayerKind.shape ? 2 : 3);
  }

  void toggleLayerSelection(int id) {
    setState(() {
      if (selectedIds.contains(id)) { if (selectedIds.length > 1) selectedIds.remove(id); }
      else { selectedIds.add(id); }
      selectedId = id;
    });
  }

  void reorderLayer(int id, int direction) {
    final index = layers.indexWhere((entry) => entry.id == id);
    final target = index + direction;
    if (index < 0 || target < 0 || target >= layers.length) return;
    _recordHistory();
    setState(() {
      final item = layers.removeAt(index);
      layers.insert(target, item);
    });
    _toolPanelSetState?.call(() {});
  }

  void toggleLayerLock(int id) {
    final index = layers.indexWhere((entry) => entry.id == id);
    if (index < 0) return;
    final item = layers[index];
    _recordHistory();
    setState(() => item.locked = !item.locked);
    _toolPanelSetState?.call(() {});
    toast(item.locked ? 'Layer locked.' : 'Layer unlocked.');
  }

  void changeLayerOrder(int id, int direction) {
    final index = layers.indexWhere((item) => item.id == id);
    final target = index + direction;
    if (index < 0 || target < 0 || target >= layers.length) return;
    _recordHistory();
    setState(() {
      final item = layers.removeAt(index);
      layers.insert(target, item);
    });
    _toolPanelSetState?.call(() {});
  }

  void groupSelected() {
    if (selectedIds.length < 2) return;
    setState(() { groupedIds..clear()..addAll(selectedIds); });
    toast('Objects grouped. Drag any selected object to move them together.');
  }

  void ungroupSelected() {
    if (groupedIds.isEmpty) return;
    setState(() { groupedIds.clear(); });
    toast('Group separated.');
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
      selectedIds..clear()..add(item.id);
    });
    _toolPanelSetState?.call(() {});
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
      selectedIds..clear()..add(layer.id);
    });
    _toolPanelSetState?.call(() {});
  }

  void deleteLayer(int id) {
    final index = layers.indexWhere((item) => item.id == id);
    if (index < 0) return;
    if (layers[index].locked) {
      toast('Unlock this layer before deleting it.');
      return;
    }
    _recordHistory();
    setState(() {
      layers.removeWhere((item) => selectedIds.contains(item.id) && !item.locked);
      groupedIds.removeWhere((id) => !layers.any((item) => item.id == id));
      selectedIds.clear();
      selectedId = layers.isEmpty ? -1 : layers[math.min(index, layers.length - 1)].id;
      if (selectedId >= 0) selectedIds.add(selectedId);
    });
    _toolPanelSetState?.call(() {});
    toast('Object deleted. Use Undo to restore it.');
  }

  void duplicateLayer(int id) {
    final matches = layers.where((item) => item.id == id);
    if (matches.isEmpty) return;
    final source = matches.first;
    _recordHistory();
    setState(() {
      final copyData = Map<String, dynamic>.from(source.toJson())
        ..['id'] = nextId++
        ..['name'] = '${source.name} copy'
        ..['x'] = (source.x + .04).clamp(0.0, .88)
        ..['y'] = (source.y + .04).clamp(0.0, .88)
        ..['locked'] = false;
      final copy = DesignLayer.fromJson(copyData);
      layers.insert(0, copy);
      selectedId = copy.id;
      selectedIds..clear()..add(copy.id);
    });
    _toolPanelSetState?.call(() {});
  }

  void moveLayer(int id, Offset delta, double side) {
    final index = layers.indexWhere((layer) => layer.id == id);
    if (index < 0 || layers[index].locked || side <= 0) return;
    final moving = layers[index];
    final movingIds = groupedIds.contains(id) ? groupedIds.toSet() : (selectedIds.contains(id) && selectedIds.length > 1 ? selectedIds.toSet() : <int>{id});
    final proposedX = (moving.x + delta.dx / side).clamp(0.0, .88);
    final proposedY = (moving.y + delta.dy / side).clamp(0.0, .88);
    final threshold = 10 / side;
    double? snappedX;
    double? snappedY;
    final xTargets = <double>[.04, .42, .80];
    final yTargets = <double>[.04, .42, .80];
    for (final other in layers) {
      if (other.id == id || !other.visible) continue;
      xTargets.add(other.x);
      yTargets.add(other.y);
    }
    double snap(double value, List<double> targets, void Function(double) report) {
      double result = value;
      double distance = threshold;
      for (final target in targets) {
        final candidateDistance = (value - target).abs();
        if (candidateDistance <= distance) {
          distance = candidateDistance;
          result = target;
          report(target);
        }
      }
      return result;
    }
    final nextX = snap(proposedX, xTargets, (value) => snappedX = value);
    final nextY = snap(proposedY, yTargets, (value) => snappedY = value);
    setState(() {
      final dx = nextX - moving.x;
      final dy = nextY - moving.y;
      for (final item in layers) {
        if (movingIds.contains(item.id) && !item.locked) {
          item.x = (item.x + dx).clamp(0.0, .88);
          item.y = (item.y + dy).clamp(0.0, .88);
        }
      }
      verticalGuideX = snappedX == null ? null : (snappedX == .42 ? .5 : snappedX);
      horizontalGuideY = snappedY == null ? null : (snappedY == .42 ? .5 : snappedY);
    });
  }

  void endLayerMove() {
    if (verticalGuideX == null && horizontalGuideY == null) return;
    setState(() {
      verticalGuideX = null;
      horizontalGuideY = null;
    });
  }

  void resizeLayer(int id, double delta) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked) return;
    setState(() => matches.first.scale =
      (matches.first.scale + delta * .008).clamp(.25, 4.0));
  }

  void rotateLayer(int id, double delta) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked) return;
    setState(() => matches.first.rotation += delta * .012);
  }

  void alignSelected(String alignment) {
    if (selected == null || selected!.locked) return;
    _recordHistory();
    setState(() {
      switch (alignment) {
        case 'Left': selected!.x = .04; break;
        case 'Center': selected!.x = .42; break;
        case 'Right': selected!.x = .80; break;
        case 'Top': selected!.y = .04; break;
        case 'Middle': selected!.y = .42; break;
        case 'Bottom': selected!.y = .80; break;
      }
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
    'canvas': {'width': canvasWidth, 'height': canvasHeight,
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList()},
    'preset': preset,
    'groupedIds': groupedIds.toList(),
    'layers': layers.map((item) => item.toJson()).toList(),
  };

  Future<void> saveProject() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('studio_projects_v1') ?? <String>[];
      final document = _projectDocument();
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
      final canvas = data['canvas'] is Map ? Map<String, dynamic>.from(data['canvas'] as Map) : <String, dynamic>{};
      final colors = canvas['backgroundColors'];
      canvasBackgroundColors = colors is List && colors.length >= 2
        ? colors.take(2).map((value) => Color((value as num).toInt())).toList()
        : [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)];
      selectedId = layers.isEmpty ? -1 : layers.first.id;
      selectedIds..clear();
      if (selectedId >= 0) selectedIds.add(selectedId);
      groupedIds..clear();
      if (data['groupedIds'] is List) {
        groupedIds.addAll((data['groupedIds'] as List).whereType<num>().map((value) => value.toInt()));
      }
      canvasWidth = (canvas['width'] as num?)?.toInt() ?? 1080;
      canvasHeight = (canvas['height'] as num?)?.toInt() ?? 1080;
      preset = data['preset'] as String? ?? 'Default';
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
        selectedIds..clear()..add(item.id);
      });
      _toolPanelSetState?.call(() {});
    } catch (error) { toast('Could not import image: $error'); }
  }

  Future<void> replaceSelectedImage() async {
    if (selected == null || selected!.kind != LayerKind.image) return;
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      _recordHistory();
      setState(() {
        selected!.imageData = base64Encode(file.bytes!);
        selected!.name = file.name;
      });
      _toolPanelSetState?.call(() {});
      toast('Image replaced.');
    } catch (error) { toast('Could not replace image: $error'); }
  }

  Future<void> exportPng() async {
    setState(() => exportingCanvas = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = canvasKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        toast('Canvas is not ready to export yet.');
        return;
      }
      final logicalSide = renderObject.size.width;
      if (logicalSide <= 0) throw Exception('Canvas has no exportable size');
      final image = await renderObject.toImage(pixelRatio: 1080 / logicalSide);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw Exception('PNG encoding failed');
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as PNG',
        fileName: 'design_studio.png',
        type: FileType.custom,
        allowedExtensions: ['png'],
        bytes: byteData.buffer.asUint8List(),
      );
      if (savedPath != null) toast('1080 × 1080 PNG exported successfully.');
    } catch (error) {
      toast('Export failed: $error');
    } finally {
      if (mounted) setState(() => exportingCanvas = false);
    }
  }

  Future<void> exportProjectFile() async {
    try {
      final safeTitle = projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      final bytes = Uint8List.fromList(utf8.encode(
        const JsonEncoder.withIndent('  ').convert(_projectDocument()),
      ));
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export editable project',
        fileName: '${safeTitle.isEmpty ? 'design_project' : safeTitle}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );
      if (savedPath != null) toast('Editable project file exported.');
    } catch (error) {
      toast('Project export failed: $error');
    }
  }

  String _xml(String value) => value
    .replaceAll('&', '&amp;').replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;').replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

  Future<void> exportSvg() async {
    try {
      final elements = <String>[];
      final definitions = <String>[];
      for (final layer in layers.where((item) => item.visible)) {
        final x = (layer.x * 1080).round();
        final y = (layer.y * 1080).round();
        final angle = layer.rotation * 180 / math.pi;
        final transform = 'translate($x $y) rotate($angle) scale(${layer.scale})';
        final opacity = layer.opacity.clamp(0.0, 1.0).toStringAsFixed(2);
        if (layer.kind == LayerKind.text) {
          final anchor = layer.textAlign == TextAlign.left ? 'start' :
              layer.textAlign == TextAlign.right ? 'end' : 'middle';
          final weight = layer.bold ? '700' : '400';
          final italic = layer.italic ? 'italic' : 'normal';
          final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
          final lines = displayText.split('\n');
          final longestLine = lines.fold<int>(0, (value, line) => value > line.length ? value : line.length);
          final estimatedWidth = longestLine * layer.fontSize * .62;
          final backgroundX = anchor == 'start' ? -layer.backgroundPadding :
              anchor == 'middle' ? -estimatedWidth / 2 - layer.backgroundPadding :
              -estimatedWidth - layer.backgroundPadding;
          final textBackground = layer.backgroundEnabled
              ? '<rect x="$backgroundX" y="${-layer.fontSize * .88 - layer.backgroundPadding}" width="${estimatedWidth + layer.backgroundPadding * 2}" height="${lines.length * layer.fontSize * 1.2 + layer.backgroundPadding * 2}" rx="${layer.backgroundRadius}" fill="#${layer.textBackgroundColor.value.toRadixString(16).substring(2)}"/>'
              : '';
          String fill = '#${layer.color.value.toRadixString(16).substring(2)}';
          if (layer.gradientEnabled) {
            final gradientId = 'text-gradient-${layer.id}';
            definitions.add('<linearGradient id="$gradientId" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#${layer.gradientStart.value.toRadixString(16).substring(2)}"/><stop offset="1" stop-color="#${layer.gradientEnd.value.toRadixString(16).substring(2)}"/></linearGradient>');
            fill = 'url(#$gradientId)';
          }
          final stroke = layer.outlineWidth > 0
              ? '#${layer.outlineColor.value.toRadixString(16).substring(2)}' : 'none';
          final shadowId = 'text-shadow-${layer.id}';
          final filter = layer.shadowEnabled
              ? ' filter="url(#$shadowId)"' : '';
          if (layer.shadowEnabled) {
            definitions.add('<filter id="$shadowId" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="3" dy="3" stdDeviation="${layer.shadowBlur / 2}" flood-color="#000000" flood-opacity=".6"/></filter>');
          }
          final tspans = lines.asMap().entries.map((entry) =>
            '<tspan x="0" dy="${entry.key == 0 ? 0 : layer.fontSize * 1.2}">${_xml(entry.value)}</tspan>'
          ).join();
          elements.add('<g transform="$transform" opacity="$opacity">$textBackground<text x="0" y="0" text-anchor="$anchor" font-family="${_xml(layer.fontFamily)}" font-size="${layer.fontSize}" font-weight="$weight" font-style="$italic" letter-spacing="${layer.letterSpacing}" fill="$fill" stroke="$stroke" stroke-width="${layer.outlineWidth}" paint-order="stroke fill"$filter>$tspans</text></g>');
        } else if (layer.kind == LayerKind.image && layer.imageData != null) {
          final imageBytes = base64Decode(layer.imageData!);
          final isJpeg = imageBytes.length >= 3 && imageBytes[0] == 0xFF &&
              imageBytes[1] == 0xD8 && imageBytes[2] == 0xFF;
          final isWebp = imageBytes.length >= 12 &&
              String.fromCharCodes(imageBytes.sublist(0, 4)) == 'RIFF' &&
              String.fromCharCodes(imageBytes.sublist(8, 12)) == 'WEBP';
          final mime = isJpeg ? 'image/jpeg' : isWebp ? 'image/webp' : 'image/png';
          elements.add('<g transform="$transform" opacity="$opacity"><image x="0" y="0" width="160" height="160" preserveAspectRatio="xMidYMid meet" href="data:$mime;base64,${layer.imageData}"/></g>');
        } else if (layer.kind == LayerKind.draw) {
          final pathElements = <String>[];
          for (final stroke in layer.drawStrokes) {
            if (stroke.isEmpty) continue;
            final first = stroke.first;
            final commands = <String>['M ${(first.dx * 1080).toStringAsFixed(2)} ${(first.dy * 1080).toStringAsFixed(2)}'];
            for (final point in stroke.skip(1)) {
              commands.add('L ${(point.dx * 1080).toStringAsFixed(2)} ${(point.dy * 1080).toStringAsFixed(2)}');
            }
            pathElements.add('<path d="${commands.join(' ')}" fill="none" stroke="#${layer.color.value.toRadixString(16).substring(2)}" stroke-width="${layer.drawStrokeWidth}" stroke-linecap="round" stroke-linejoin="round"/>');
          }
          elements.add('<g transform="$transform" opacity="$opacity">${pathElements.join()}</g>');
        } else if (layer.kind == LayerKind.bezier) {
          if (layer.bezierPoints.isNotEmpty) {
            final points = layer.bezierPoints.map((point) =>
              Offset(point.dx * 180, point.dy * 180)).toList();
            final first = points.first;
            final commands = <String>['M ${first.dx.toStringAsFixed(2)} ${first.dy.toStringAsFixed(2)}'];
            if (points.length > 1) {
              for (var index = 1; index < points.length; index++) {
                final previous = points[index - 1];
                final current = points[index];
                final midpoint = Offset((previous.dx + current.dx) / 2,
                  (previous.dy + current.dy) / 2);
                commands.add('Q ${previous.dx.toStringAsFixed(2)} ${previous.dy.toStringAsFixed(2)} ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)}');
                if (index == points.length - 1) {
                  commands.add('Q ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)} ${current.dx.toStringAsFixed(2)} ${current.dy.toStringAsFixed(2)}');
                }
              }
            }
            if (layer.bezierClosed && points.length > 2) commands.add('Z');
            final fill = layer.bezierClosed ? '#${layer.color.value.toRadixString(16).substring(2)}' : 'none';
            final pathData = commands.join(' ');
            elements.add('<g transform="$transform" opacity="$opacity"><path d="$pathData" fill="$fill" fill-opacity=".22" stroke="#${layer.color.value.toRadixString(16).substring(2)}" stroke-width="${layer.bezierStrokeWidth}" stroke-linecap="round" stroke-linejoin="round"/></g>');
          }
        } else if (layer.kind == LayerKind.shape) {
          final fill = '#${layer.color.value.toRadixString(16).substring(2)}';
          final stroke = layer.shapeStrokeWidth > 0
              ? '#${layer.shapeStrokeColor.value.toRadixString(16).substring(2)}' : 'none';
          String shape;
          switch (layer.shapeType) {
            case 'Circle':
              shape = '<circle cx="56" cy="56" r="51" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
              break;
            case 'Triangle':
              shape = '<polygon points="56,4 108,108 4,108" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
              break;
            case 'Star':
              shape = '<polygon points="56,2 69,39 108,40 77,64 88,105 56,81 24,105 35,64 4,40 43,39" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
              break;
            case 'Polygon':
              shape = '<polygon points="56,4 105,30 105,82 56,108 7,82 7,30" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
              break;
            default:
              shape = '<rect x="4" y="4" width="104" height="104" rx="4" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
          }
          elements.add('<g transform="$transform" opacity="$opacity">$shape</g>');
        }
      }
      final background = '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#${canvasBackgroundColors.first.value.toRadixString(16).substring(2)}"/><stop offset="1" stop-color="#${canvasBackgroundColors.last.value.toRadixString(16).substring(2)}"/></linearGradient>';
      final defs = '<defs>$background${definitions.join()}</defs>';
      final svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1080" height="1080" viewBox="0 0 1080 1080">$defs<rect width="1080" height="1080" fill="url(#bg)"/> ${elements.join()}</svg>';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Export editable SVG',
        fileName: 'design_studio.svg',
        type: FileType.custom,
        allowedExtensions: ['svg'],
        bytes: utf8.encode(svg),
      );
      if (path != null) toast('SVG exported successfully.');
    } catch (error) {
      toast('SVG export failed: $error');
    }
  }

  void editText() {
    final existing = selected != null && selected!.kind == LayerKind.text ? selected : null;
    final controller = TextEditingController(text: existing?.text ?? '');
    var draftSize = (existing?.fontSize ?? 30).clamp(12.0, 100.0).toDouble();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF191A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDraftState) => fw.Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18,
            MediaQuery.of(sheetContext).viewInsets.bottom + 18),
          child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(color: Colors.white30,
                borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 14),
            const Text('EDIT TEXT', style: TextStyle(fontSize: 13,
              letterSpacing: 1.1, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 12),
            TextField(controller: controller, autofocus: true, maxLines: 4,
              minLines: 2, style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(hintText: 'Type your design text',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true, fillColor: studioPanel,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 14),
            Row(children: [
              const Expanded(child: Text('FONT SIZE',
                style: TextStyle(fontSize: 10, letterSpacing: 1,
                  color: Colors.white60, fontWeight: FontWeight.w700))),
              Text('${draftSize.round()} px',
                style: const TextStyle(color: studioBlue, fontSize: 11)),
            ]),
            Slider(min: 12, max: 100, divisions: 44, value: draftSize,
              onChanged: (value) => setDraftState(() => draftSize = value)),
            const SizedBox(height: 4),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(
                onPressed: () {
                  if (existing != null) {
                    _recordHistory();
                    setState(() {
                      existing.text = controller.text;
                      existing.fontSize = draftSize;
                    });
                  } else {
                    add(LayerKind.text);
                    if (selected != null) {
                      setState(() {
                        selected!.text = controller.text;
                        selected!.fontSize = draftSize;
                      });
                    }
                  }
                  _toolPanelSetState?.call(() {});
                  Navigator.pop(sheetContext);
                },
                child: const Text('OK'))),
            ]),
          ]),
        ),
      ),
    ).whenComplete(() {
      // Wait for the bottom-sheet reverse transition to detach its TextField.
      Future<void>.delayed(const Duration(milliseconds: 350), controller.dispose);
    });
  }


  void editShape() {
    final existing = selected != null && selected!.kind == LayerKind.shape ? selected : null;
    if (existing == null) {
      toast('Select a shape to edit.');
      return;
    }
    var draftType = existing.shapeType;
    var draftFill = existing.color;
    var draftStroke = existing.shapeStrokeColor;
    var draftStrokeWidth = existing.shapeStrokeWidth.clamp(0.0, 20.0).toDouble();
    var draftOpacity = existing.opacity.clamp(0.0, 1.0).toDouble();
    const palette = <Color>[
      Color(0xFFD5F36A), Color(0xFFF4F1E8), Color(0xFF171920),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFFFFFFF),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF191A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDraftState) => fw.Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18,
            MediaQuery.of(sheetContext).viewInsets.bottom + 18),
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 38, height: 4,
                decoration: BoxDecoration(color: Colors.white30,
                  borderRadius: BorderRadius.circular(8)))),
              const SizedBox(height: 14),
              const Text('EDIT SHAPE', style: TextStyle(fontSize: 13,
                letterSpacing: 1.1, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 14),
              const Text('SHAPE TYPE', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final type in ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon'])
                  ChoiceChip(label: Text(type), selected: draftType == type,
                    onSelected: (_) => setDraftState(() => draftType = type)),
              ]),
              const SizedBox(height: 14),
              const Text('FILL COLOUR', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 9),
              Wrap(spacing: 11, runSpacing: 9, children: [
                for (final colour in palette)
                  GestureDetector(onTap: () => setDraftState(() => draftFill = colour),
                    child: Container(width: 29, height: 29,
                      decoration: BoxDecoration(color: colour, shape: BoxShape.circle,
                        border: Border.all(color: draftFill == colour ? studioBlue : Colors.white38,
                          width: draftFill == colour ? 3 : 1)))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                const Expanded(child: Text('OUTLINE WIDTH',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Text('${draftStrokeWidth.toStringAsFixed(1)} px',
                  style: const TextStyle(color: studioBlue, fontSize: 11)),
              ]),
              Slider(min: 0, max: 20, divisions: 20, value: draftStrokeWidth,
                onChanged: (v) => setDraftState(() => draftStrokeWidth = v)),
              const Text('OUTLINE COLOUR', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 11, children: [
                for (final colour in palette)
                  GestureDetector(onTap: () => setDraftState(() => draftStroke = colour),
                    child: Container(width: 25, height: 25,
                      decoration: BoxDecoration(color: colour, shape: BoxShape.circle,
                        border: Border.all(color: draftStroke == colour ? studioBlue : Colors.white38,
                          width: draftStroke == colour ? 3 : 1)))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                const Expanded(child: Text('OPACITY',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Text('${(draftOpacity * 100).round()}%',
                  style: const TextStyle(color: studioBlue, fontSize: 11)),
              ]),
              Slider(min: 0, max: 1, divisions: 20, value: draftOpacity,
                onChanged: (v) => setDraftState(() => draftOpacity = v)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Cancel'))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(
                  onPressed: () {
                    _recordHistory();
                    setState(() {
                      existing.shapeType = draftType;
                      existing.name = draftType;
                      existing.color = draftFill;
                      existing.shapeStrokeColor = draftStroke;
                      existing.shapeStrokeWidth = draftStrokeWidth;
                      existing.opacity = draftOpacity;
                    });
                    _toolPanelSetState?.call(() {});
                    Navigator.pop(sheetContext);
                  },
                  child: const Text('OK'))),
              ]),
            ],
          )),
        ),
      ),
    );
  }



  void editColour() {
    final layer = selected;
    if (layer == null || (layer.kind != LayerKind.text && layer.kind != LayerKind.shape)) {
      toast('Select a text or shape layer to change its colour.');
      return;
    }
    var draft = layer.color;
    var hue = HSVColor.fromColor(draft).hue;
    var saturation = HSVColor.fromColor(draft).saturation;
    var value = HSVColor.fromColor(draft).value;
    const palette = <Color>[
      Color(0xFF171920), Color(0xFFFFFFFF), Color(0xFFD5F36A),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFEC4899),
      Color(0xFF3478DF), Color(0xFF20A477), Color(0xFFE65353),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF191A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDraftState) => fw.Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 14),
            const Text('COLOUR STUDIO', style: TextStyle(fontSize: 13, letterSpacing: 1.1,
              fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 14),
            Container(height: 42, decoration: BoxDecoration(color: draft,
              borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white24))),
            const SizedBox(height: 14),
            const Text('SWATCHES', style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60)),
            const SizedBox(height: 9),
            Wrap(spacing: 11, runSpacing: 10, children: [
              for (final colour in palette)
                GestureDetector(onTap: () => setDraftState(() {
                  draft = colour;
                  final hsv = HSVColor.fromColor(colour);
                  hue = hsv.hue; saturation = hsv.saturation; value = hsv.value;
                }), child: Container(width: 30, height: 30,
                  decoration: BoxDecoration(color: colour, shape: BoxShape.circle,
                    border: Border.all(color: draft.value == colour.value ? studioBlue : Colors.white38,
                      width: draft.value == colour.value ? 3 : 1)))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('HUE', style: TextStyle(fontSize: 10, color: Colors.white60))),
              Text('${hue.round()}°', style: const TextStyle(color: studioBlue, fontSize: 11)),
            ]),
            Slider(min: 0, max: 360, value: hue.clamp(0.0, 360.0),
              onChanged: (v) => setDraftState(() { hue = v; draft = HSVColor.fromAHSV(1, hue, saturation, value).toColor(); })),
            Row(children: [
              const Expanded(child: Text('SATURATION', style: TextStyle(fontSize: 10, color: Colors.white60))),
              Text('${(saturation * 100).round()}%', style: const TextStyle(color: studioBlue, fontSize: 11)),
            ]),
            Slider(value: saturation, onChanged: (v) => setDraftState(() {
              saturation = v; draft = HSVColor.fromAHSV(1, hue, saturation, value).toColor();
            })),
            Row(children: [
              const Expanded(child: Text('BRIGHTNESS', style: TextStyle(fontSize: 10, color: Colors.white60))),
              Text('${(value * 100).round()}%', style: const TextStyle(color: studioBlue, fontSize: 11)),
            ]),
            Slider(value: value, onChanged: (v) => setDraftState(() {
              value = v; draft = HSVColor.fromAHSV(1, hue, saturation, value).toColor();
            })),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: () {
                _recordHistory();
                setState(() => layer.color = draft);
                _toolPanelSetState?.call(() {});
                Navigator.pop(sheetContext);
              }, child: const Text('OK'))),
            ]),
          ]),
        ),
      ),
    );
  }

  void editFont() {
    final layer = selected;
    if (layer == null || layer.kind != LayerKind.text) {
      toast('Select a text layer first.');
      return;
    }
    var family = layer.fontFamily;
    var bold = layer.bold;
    var italic = layer.italic;
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF191A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDraftState) => fw.Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 14),
            const Text('FONT STUDIO', style: TextStyle(fontSize: 13, letterSpacing: 1.1,
              fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 12),
            Container(width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: studioPanel, borderRadius: BorderRadius.circular(12)),
              child: Text(layer.text.isEmpty ? 'Your text preview' : layer.text,
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: family, fontSize: 24, color: layer.color,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  fontStyle: italic ? FontStyle.italic : FontStyle.normal))),
            const SizedBox(height: 12),
            const Text('TYPEFACE', style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: availableFonts.contains(family) ? family : 'Roboto',
              dropdownColor: studioPanel,
              decoration: InputDecoration(filled: true, fillColor: studioPanel,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
              items: availableFonts.map((name) => DropdownMenuItem(value: name,
                child: Text(name, style: TextStyle(fontFamily: name)))).toList(),
              onChanged: (value) { if (value != null) setDraftState(() => family = value); }),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              FilterChip(label: const Text('Bold'), selected: bold,
                onSelected: (value) => setDraftState(() => bold = value)),
              FilterChip(label: const Text('Italic'), selected: italic,
                onSelected: (value) => setDraftState(() => italic = value)),
              ActionChip(avatar: const Icon(Icons.upload_file, size: 16),
                label: const Text('Import font'), onPressed: () { Navigator.pop(sheetContext); importFont(); }),
              ActionChip(avatar: const Icon(Icons.download, size: 16),
                label: const Text('Get fonts'), onPressed: () { Navigator.pop(sheetContext); showFontLibrary(); }),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: () {
                _recordHistory();
                setState(() { layer.fontFamily = family; layer.bold = bold; layer.italic = italic; });
                _toolPanelSetState?.call(() {});
                Navigator.pop(sheetContext);
              }, child: const Text('OK'))),
            ]),
          ]),
        ),
      ),
    );
  }

  void editImage() {
    final layer = selected;
    if (layer == null || layer.kind != LayerKind.image) {
      toast('Select an image layer first.');
      return;
    }
    var opacity = layer.opacity.clamp(0.0, 1.0).toDouble();
    var scale = layer.scale.clamp(.2, 4.0).toDouble();
    var rotation = layer.rotation.clamp(-math.pi, math.pi).toDouble();
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF191A20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setDraftState) => fw.Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 14),
            const Text('IMAGE ADJUSTMENTS', style: TextStyle(fontSize: 13, letterSpacing: 1.1,
              fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 14),
            for (final setting in [
              ('OPACITY', opacity, 0.0, 1.0),
              ('SCALE', scale, .2, 4.0),
              ('ROTATION', rotation, -math.pi, math.pi),
            ]) ...[
              Row(children: [
                Expanded(child: Text(setting.$1, style: const TextStyle(fontSize: 10,
                  letterSpacing: 1, color: Colors.white60))),
                Text(setting.$1 == 'OPACITY' ? '${(setting.$2 * 100).round()}%' :
                  setting.$1 == 'SCALE' ? '${(setting.$2 * 100).round()}%' :
                  '${(setting.$2 * 180 / math.pi).round()}°',
                  style: const TextStyle(color: studioBlue, fontSize: 11)),
              ]),
              Slider(min: setting.$3, max: setting.$4, value: setting.$2,
                onChanged: (value) => setDraftState(() {
                  if (setting.$1 == 'OPACITY') opacity = value;
                  if (setting.$1 == 'SCALE') scale = value;
                  if (setting.$1 == 'ROTATION') rotation = value;
                })),
            ],
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: () {
                _recordHistory();
                setState(() { layer.opacity = opacity; layer.scale = scale; layer.rotation = rotation; });
                _toolPanelSetState?.call(() {});
                Navigator.pop(sheetContext);
              }, child: const Text('OK'))),
            ]),
          ]),
        ),
      ),
    );
  }

  void showLayers() => setState(() => layersPanelOpen = !layersPanelOpen);

  Widget _buildFloatingLayersPanel() => Positioned(
    top: 10, right: 10,
    child: Material(
      color: const Color(0xF21B1E25), elevation: 14,
      borderRadius: BorderRadius.circular(14), clipBehavior: Clip.antiAlias,
      child: SizedBox(width: 224, child: Column(mainAxisSize: MainAxisSize.min, children: [
        fw.Padding(padding: const EdgeInsets.fromLTRB(12, 7, 6, 7), child: Row(children: [
          const Icon(Icons.layers_rounded, color: studioBlue, size: 17),
          const SizedBox(width: 7),
          Expanded(child: Text('LAYERS  ·  ${layers.length}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1, color: Colors.white))),
          IconButton(tooltip: 'Close layers panel', visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30), padding: EdgeInsets.zero,
            onPressed: () => setState(() => layersPanelOpen = false),
            icon: const Icon(Icons.close, size: 17, color: Colors.white70)),
        ])),
        const Divider(height: 1, color: Colors.white12),
        if (layers.isEmpty)
          const fw.Padding(padding: EdgeInsets.all(16), child: Text('No layers yet', style: TextStyle(color: studioMuted, fontSize: 11)))
        else
          ConstrainedBox(constraints: const BoxConstraints(maxHeight: 250), child: ListView.separated(
            shrinkWrap: true, padding: const EdgeInsets.symmetric(vertical: 4), itemCount: layers.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 10, endIndent: 10, color: Colors.white10),
            itemBuilder: (context, index) {
              final item = layers[index];
              final active = item.id == selectedId;
              final icon = item.kind == LayerKind.text ? Icons.title : item.kind == LayerKind.shape ? Icons.category_outlined : Icons.image_outlined;
              return Container(color: active ? studioBlue.withValues(alpha: .12) : Colors.transparent,
                child: Row(children: [
                  const SizedBox(width: 9),
                  Icon(icon, size: 17, color: active ? studioBlue : studioMuted),
                  const SizedBox(width: 7),
                  Expanded(child: InkWell(onTap: () => selectLayer(item.id),
                    child: fw.Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w800 : FontWeight.w500, color: item.visible ? Colors.white : studioMuted)),
                      Text(item.kind.name.toUpperCase(), style: const TextStyle(fontSize: 7, color: studioMuted, letterSpacing: .7)),
                    ])))),
                  IconButton(tooltip: item.visible ? 'Hide layer' : 'Show layer', visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(width: 27, height: 32), padding: EdgeInsets.zero,
                    onPressed: () { _recordHistory(); setState(() => item.visible = !item.visible); },
                    icon: Icon(item.visible ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 15, color: item.visible ? Colors.white70 : studioMuted)),
                  IconButton(tooltip: item.locked ? 'Unlock layer' : 'Lock layer', visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(width: 27, height: 32), padding: EdgeInsets.zero,
                    onPressed: () => toggleLayerLock(item.id),
                    icon: Icon(item.locked ? Icons.lock : Icons.lock_open, size: 14, color: item.locked ? studioBlue : Colors.white70)),
                  const SizedBox(width: 5),
                ]));
            })),
        const Divider(height: 1, color: Colors.white12),
        fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), child: Row(children: [
          Expanded(child: TextButton.icon(onPressed: selected == null ? null : () => duplicateLayer(selectedId),
            icon: const Icon(Icons.copy, size: 14), label: const Text('Duplicate', style: TextStyle(fontSize: 9)))),
          Expanded(child: TextButton.icon(onPressed: selected == null ? null : () => deleteLayer(selectedId),
            icon: const Icon(Icons.delete_outline, size: 14), label: const Text('Delete', style: TextStyle(fontSize: 9)))),
        ])),
      ])),
    ),
  );

  void showAddMenu() {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF191A20),
      builder: (sheetContext) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _SheetTitle('Create on canvas'),
        _MenuItem(Icons.title, 'Text layer', () { Navigator.pop(sheetContext); add(LayerKind.text); setState(() => activeTab = 1); }),
        _MenuItem(Icons.crop_square, 'Shape layer', () { Navigator.pop(sheetContext); setState(() => activeTab = 2); addShape('Rectangle'); }),
        _MenuItem(Icons.image_outlined, 'Import image', () { Navigator.pop(sheetContext); importImage(); setState(() => activeTab = 3); }),
      ])));
  }

  void showMoreTools() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) {
        void runTool(VoidCallback action) {
          Navigator.pop(sheetContext);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) action();
          });
        }

        Widget section(String title, List<Widget> items) => fw.Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            fw.Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 5),
              child: Text(title, style: const TextStyle(
                color: studioBlue, fontSize: 10, fontWeight: FontWeight.w900,
                letterSpacing: 1.2))),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF15181F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10)),
              child: Column(children: items),
            ),
          ]),
        );

        Widget item(String label, IconData icon, VoidCallback action,
            {String? subtitle, Color? color}) => Material(
          color: Colors.transparent,
          child: ListTile(
            dense: true,
            minLeadingWidth: 28,
            leading: Icon(icon, color: color ?? Colors.white70, size: 19),
            title: Text(label, style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            subtitle: subtitle == null ? null : Text(subtitle,
              style: const TextStyle(color: studioMuted, fontSize: 10)),
            trailing: const Icon(Icons.chevron_right, size: 17, color: studioMuted),
            onTap: () => runTool(action),
          ),
        );

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .88,
          minChildSize: .48,
          maxChildSize: .96,
          builder: (context, scrollController) => Column(children: [
            const SizedBox(height: 10),
            Container(width: 38, height: 4, decoration: BoxDecoration(
              color: Colors.white30, borderRadius: BorderRadius.circular(8))),
            fw.Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
              child: Row(children: [
                const Icon(Icons.grid_view_rounded, color: studioBlue, size: 19),
                const SizedBox(width: 9),
                const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MORE TOOLS', style: TextStyle(
                      color: Colors.white, fontSize: 13,
                      fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                    Text('Everything you need, organised in one place',
                      style: TextStyle(color: studioMuted, fontSize: 10)),
                  ],
                )),
                IconButton(tooltip: 'Close more tools',
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close, color: Colors.white70)),
              ]),
            ),
            const Divider(height: 1, color: Color(0xFF353B48)),
            Expanded(child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.only(bottom: 26),
              child: Column(children: [
                section('PROJECT & EXPORT', [
                  item('Save project', Icons.save_outlined, saveProject,
                    subtitle: 'Save this design for later editing'),
                  item('Open projects', Icons.folder_open_outlined, openProject),
                  item('Export PNG image', Icons.image_outlined, exportPng),
                  item('Export project file', Icons.file_present_outlined, exportProjectFile),
                  item('Export SVG', Icons.code_rounded, exportSvg),
                ]),
                section('CREATE & INSERT', [
                  item('Add text', Icons.title, () {
                    add(LayerKind.text);
                    setState(() => activeTab = 1);
                  }),
                  item('Add shape', Icons.category_outlined, () {
                    addShape('Rectangle');
                    setState(() => activeTab = 2);
                  }),
                  item('Import image', Icons.add_photo_alternate_outlined, () {
                    setState(() => activeTab = 3);
                    importImage();
                  }),
                ]),
                section('TEXT STUDIO', [
                  item('Edit text', Icons.edit, editText),
                  item('Font Studio', Icons.font_download_outlined, editFont),
                  item('Colour Studio', Icons.palette_outlined, editColour),
                  item('Advanced text effects', Icons.auto_awesome, () {
                    setState(() => activeTab = 1);
                    _showAdvancedTools();
                  }),
                ]),
                section('SHAPE STUDIO', [
                  item('Bezier Logo Studio', Icons.gesture_rounded, _showBezierStudio,
                    subtitle: 'Create smooth vector-style logo paths'),
                  item('Edit selected shape', Icons.tune, editShape),
                  item('Shape builder & controls', Icons.category_outlined, () {
                    setState(() => activeTab = 2);
                    _showAdvancedTools();
                  }),
                ]),
                section('IMAGE STUDIO', [
                  item('Image adjustments', Icons.tune, editImage),
                  item('Import another image', Icons.add_photo_alternate_outlined, () {
                    setState(() => activeTab = 3);
                    importImage();
                  }),
                  item('Image tools & effects', Icons.photo_filter_outlined, () {
                    setState(() => activeTab = 3);
                    _showAdvancedTools();
                  }),
                ]),
                section('CANVAS & VIEW', [
                  item('Canvas size & presets', Icons.aspect_ratio, () {
                    setState(() { activeTab = 0; quickTool = 'canvas'; });
                  }),
                  item('Canvas background & settings', Icons.wallpaper_outlined, () {
                    setState(() => activeTab = 0);
                    _showAdvancedTools();
                  }),
                  item(grid ? 'Hide grid' : 'Show grid', Icons.grid_on,
                    () => setState(() => grid = !grid)),
                  item('Zoom canvas', Icons.zoom_in, () =>
                    setState(() => zoom = zoom >= 1.5 ? .75 : zoom + .25)),
                ]),
                section('ARRANGE & LAYERS', [
                  item('Open layers panel', Icons.layers_outlined, showLayers),
                  item('Align left', Icons.align_horizontal_left, () => alignSelected('Left')),
                  item('Align center', Icons.align_horizontal_center, () => alignSelected('Center')),
                  item('Align right', Icons.align_horizontal_right, () => alignSelected('Right')),
                  item('Align top', Icons.vertical_align_top, () => alignSelected('Top')),
                  item('Align middle', Icons.vertical_align_center, () => alignSelected('Middle')),
                  item('Align bottom', Icons.vertical_align_bottom, () => alignSelected('Bottom')),
                  item('Rotate left', Icons.rotate_left, () =>
                    transformSelected(rotationDelta: -math.pi / 12)),
                  item('Rotate right', Icons.rotate_right, () =>
                    transformSelected(rotationDelta: math.pi / 12)),
                  item('Scale up', Icons.zoom_in, () => transformSelected(scaleFactor: 1.15)),
                  item('Scale down', Icons.zoom_out, () => transformSelected(scaleFactor: .87)),
                  item('Duplicate selected object', Icons.copy, () {
                    if (selected != null) duplicateLayer(selectedId);
                  }),
                  item('Bring forward', Icons.flip_to_front, () {
                    if (selected != null) changeLayerOrder(selectedId, -1);
                  }),
                  item('Send backward', Icons.flip_to_back, () {
                    if (selected != null) changeLayerOrder(selectedId, 1);
                  }),
                  item(selected?.locked == true ? 'Unlock selected object' : 'Lock selected object',
                    Icons.lock_outline, () {
                      if (selected != null) toggleLayerLock(selectedId);
                    }),
                  item('Group selected layers', Icons.group_work, groupSelected),
                  item('Ungroup layers', Icons.group, ungroupSelected),
                ]),
                section('EDIT HISTORY', [
                  item('Undo', Icons.undo_rounded, undo),
                  item('Redo', Icons.redo_rounded, redo),
                  item('Delete selected object', Icons.delete_outline,
                    () { if (selected != null) deleteLayer(selectedId); },
                    color: const Color(0xFFFF8066)),
                ]),
              ]),
            )),
          ]),
        );
      },
    );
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
              if (option == 'Canvas size') { setState(() { activeTab = 0; quickTool = 'canvas'; }); Navigator.pop(sheetContext); return; }
              if (option == 'Open projects') { Navigator.pop(sheetContext); openProject(); return; }
              if (option == 'Export project file') { Navigator.pop(sheetContext); exportProjectFile(); return; }
              if (option == 'Export SVG') { Navigator.pop(sheetContext); exportSvg(); return; }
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

  void openTextTool() {
    if (selected == null || selected!.kind != LayerKind.text) add(LayerKind.text);
    _openToolPanel(1);
  }

  void openShapeTool() => _openToolPanel(2);

  void openImageTool() => _openToolPanel(3);

  Widget _buildToolPanel() {
    final layer = selected;
    Widget swatches({required ValueChanged<Color> onPick, Color? active}) => SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: studioSwatches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final color = studioSwatches[index];
          return GestureDetector(
            onTap: () => onPick(color),
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle,
                border: Border.all(color: active == color ? studioBlue : Colors.white24, width: active == color ? 3 : 1)),
            ),
          );
        },
      ),
    );
    Widget heading(String title, String subtitle) => fw.Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .4, color: Colors.white)),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: studioMuted)),
        ])),
        if (layer != null) IconButton(
          visualDensity: VisualDensity.compact, tooltip: layer.locked ? 'Unlock selected object' : 'Lock selected object',
          onPressed: () => toggleLayerLock(layer.id),
          icon: Icon(layer.locked ? Icons.lock : Icons.lock_open, size: 17, color: studioMuted)),
        if (layer != null) IconButton(
          visualDensity: VisualDensity.compact, tooltip: 'Bring forward',
          onPressed: () => changeLayerOrder(layer.id, -1),
          icon: const Icon(Icons.flip_to_front, size: 17, color: studioMuted)),
        if (layer != null) IconButton(
          visualDensity: VisualDensity.compact, tooltip: 'Send backward',
          onPressed: () => changeLayerOrder(layer.id, 1),
          icon: const Icon(Icons.flip_to_back, size: 17, color: studioMuted)),
        if (layer != null) IconButton(
          visualDensity: VisualDensity.compact, tooltip: 'Duplicate selected object',
          onPressed: () => duplicateLayer(layer.id), icon: const Icon(Icons.content_copy, size: 17, color: studioMuted)),
        if (layer != null) IconButton(
          visualDensity: VisualDensity.compact, tooltip: 'Delete selected object',
          onPressed: () => deleteLayer(layer.id), icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFFF8066))),
      ]),
    );
    Widget actionChip(String label, IconData icon, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: const Color(0xFF303644), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioBlue), const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
        ]),
      ),
    );
    Widget content;
    switch (activeTab) {
      case 1:
        content = layer == null || layer.kind != LayerKind.text
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Create and style editable typography'),
              fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Add text', Icons.add, () { add(LayerKind.text); })),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Edit content, size and colour'),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
                actionChip('Edit text', Icons.edit, editText),
                actionChip('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
                actionChip('Delete', Icons.delete_outline, () => deleteLayer(layer.id)),
              ])),
              fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextFormField(
                key: ValueKey('text-content-${layer.id}'), initialValue: layer.text,
                minLines: 1, maxLines: 2,
                onChanged: (value) => _updateToolPanel(() => layer.text = value),
                style: const TextStyle(fontSize: 13, color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Type your text', isDense: true, filled: true, fillColor: const Color(0xFF303644),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              )),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 7, 16, 0), child: Row(children: [
                const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(
                  min: 12, max: 100, divisions: 44, value: layer.fontSize.clamp(12, 100).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.fontSize = value),
                )),
                SizedBox(width: 34, child: Text(layer.fontSize.round().toString(), style: const TextStyle(fontSize: 11, color: Colors.white))),
              ])),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () { _recordHistory(); _updateToolPanel(() => layer.bold = !layer.bold); }),
                actionChip(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () { _recordHistory(); _updateToolPanel(() => layer.italic = !layer.italic); }),
                actionChip('Align left', Icons.format_align_left, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.left); }),
                actionChip('Center', Icons.format_align_center, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.center); }),
                actionChip('Align right', Icons.format_align_right, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.right); }),
              ])),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Row(children: [
                const Text('TRACKING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: -2, max: 8, divisions: 20, value: layer.letterSpacing.clamp(-2, 8).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.letterSpacing = value))),
                SizedBox(width: 32, child: Text(layer.letterSpacing.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.gradientEnabled ? 'Gradient on' : 'Gradient fill', Icons.gradient, () { _recordHistory(); _updateToolPanel(() => layer.gradientEnabled = !layer.gradientEnabled); }),
                actionChip(layer.backgroundEnabled ? 'Background on' : 'Text background', Icons.format_color_fill, () { _recordHistory(); _updateToolPanel(() => layer.backgroundEnabled = !layer.backgroundEnabled); }),
                actionChip(layer.shadowEnabled ? 'Shadow on' : 'Shadow', Icons.blur_on, () { _recordHistory(); _updateToolPanel(() => layer.shadowEnabled = !layer.shadowEnabled); }),
                actionChip(layer.outlineWidth > 0 ? 'Outline on' : 'Outline', Icons.border_color, () { _recordHistory(); _updateToolPanel(() => layer.outlineWidth = layer.outlineWidth > 0 ? 0 : 2); }),
                actionChip(layer.uppercase ? 'lowercase' : 'UPPERCASE', Icons.text_fields, () { _recordHistory(); _updateToolPanel(() => layer.uppercase = !layer.uppercase); }),
              ])),
              if (layer.gradientEnabled) ...[
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT START', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientStart, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientStart = color); })),
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT END', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientEnd, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientEnd = color); })),
              ],
              if (layer.backgroundEnabled) ...[
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.textBackgroundColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.textBackgroundColor = color); })),
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                  const Text('PADDING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                  Expanded(child: Slider(min: 0, max: 24, divisions: 12, value: layer.backgroundPadding.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundPadding = v))),
                  SizedBox(width: 28, child: Text(layer.backgroundPadding.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
                ])),
              ],
              if (layer.shadowEnabled) fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('SHADOW', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 24, divisions: 24, value: layer.shadowBlur.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.shadowBlur = v))),
                SizedBox(width: 28, child: Text(layer.shadowBlur.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0) fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('STROKE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 1, max: 8, divisions: 14, value: layer.outlineWidth.clamp(1, 8).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineWidth = v))),
                SizedBox(width: 28, child: Text(layer.outlineWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0)
                fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(
                  active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.outlineColor = color); })),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.opacity.clamp(0, 1).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.opacity = value))),
                SizedBox(width: 34, child: Text('${(layer.opacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 5), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip('Import font', Icons.upload_file, importFont),
                actionChip('Download fonts', Icons.download, showFontLibrary),
              ])),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [
                const Text('FONT', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                const SizedBox(width: 12),
                Expanded(child: DropdownButtonFormField<String>(
                  value: availableFonts.contains(layer.fontFamily) ? layer.fontFamily : 'Roboto',
                  dropdownColor: studioPanel, style: const TextStyle(fontSize: 12, color: Colors.white),
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF303644),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide.none)),
                  items: availableFonts.map((family) => DropdownMenuItem(
                    value: family, child: Text(family),
                  )).toList(),
                  onChanged: (value) { if (value != null) { _recordHistory(); _updateToolPanel(() => layer.fontFamily = value); } },
                )),
              ])),
            ]);
        break;
      case 2:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('SHAPE BUILDER', 'Add geometric elements to your composition'),
          SizedBox(height: 62, child: ListView(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14),
            children: ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon'].map((name) => fw.Padding(
              padding: const EdgeInsets.only(right: 9),
              child: actionChip(name, name == 'Circle' ? Icons.circle_outlined : name == 'Triangle' ? Icons.change_history : name == 'Star' ? Icons.star_outline : name == 'Polygon' ? Icons.hexagon_outlined : Icons.crop_square, () => addShape(name)),
            )).toList(),
          )),
          if (layer != null && layer.kind == LayerKind.shape) ...[
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 7), child: Wrap(spacing: 7, runSpacing: 7, children: [
              actionChip('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
              actionChip('Delete', Icons.delete_outline, () => deleteLayer(layer.id)),
              for (final shape in ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon'])
                actionChip(shape, Icons.category_outlined, () {
                  _recordHistory();
                  _updateToolPanel(() { layer.shapeType = shape; layer.name = shape; });
                }),
            ])),
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
              active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Wrap(spacing: 7, children: [
              actionChip(layer.shapeStrokeWidth > 0 ? 'Remove outline' : 'Add outline', Icons.border_outer,
                () { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3); }),
            ])),
            if (layer.shapeStrokeWidth > 0) ...[
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.shapeStrokeColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeColor = color); })),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('STROKE WIDTH', style: TextStyle(fontSize: 9, letterSpacing: .6, color: studioMuted)),
                Expanded(child: Slider(min: 1, max: 16, divisions: 15,
                  value: layer.shapeStrokeWidth.clamp(1, 16).toDouble(),
                  onChangeStart: (_) => _recordHistory(),
                  onChanged: (value) => _updateToolPanel(() => layer.shapeStrokeWidth = value))),
                SizedBox(width: 28, child: Text(layer.shapeStrokeWidth.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
              const Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
              Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.opacity.clamp(0, 1).toDouble(),
                onChangeStart: (_) => _recordHistory(),
                onChanged: (value) => _updateToolPanel(() => layer.opacity = value))),
              SizedBox(width: 34, child: Text('${(layer.opacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
            ])),
          ],
        ]);
        break;
      case 3:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('IMAGE WORKSPACE', 'Import and position images on your canvas'),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, runSpacing: 7, children: [
            actionChip('Import image', Icons.add_photo_alternate_outlined, importImage),
            if (layer != null && layer.kind == LayerKind.image) ...[
              actionChip('Replace image', Icons.swap_horiz, replaceSelectedImage),
              actionChip('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
              actionChip('Delete', Icons.delete_outline, () => deleteLayer(layer.id)),
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
              actionChip('Scale +', Icons.zoom_in, () => transformSelected(scaleFactor: 1.12)),
              actionChip('Scale −', Icons.zoom_out, () => transformSelected(scaleFactor: .89)),
              actionChip('Flip horizontal', Icons.flip, () { _recordHistory(); _updateToolPanel(() => layer.flipHorizontal = !layer.flipHorizontal); }),
            ],
          ])),
          if (layer != null && layer.kind == LayerKind.image) ...[
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 2), child: const Text('IMAGE LOOKS', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
              for (final filter in ['Original', 'Mono', 'Warm', 'Cool', 'Vintage', 'Invert'])
                actionChip(filter, Icons.filter_vintage, () { _recordHistory(); _updateToolPanel(() => layer.imageFilter = filter); }),
            ])),
            ...[
              ('BRIGHTNESS', layer.brightness, -1.0, 1.0, (double v) => layer.brightness = v),
              ('CONTRAST', layer.contrast, -1.0, 1.0, (double v) => layer.contrast = v),
              ('SATURATION', layer.saturation, -1.0, 1.0, (double v) => layer.saturation = v),
              ('BLUR', layer.blur, 0.0, 12.0, (double v) => layer.blur = v),
            ].map((setting) => fw.Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
              child: Row(children: [
                SizedBox(width: 78, child: Text(setting.$1, style: const TextStyle(fontSize: 9, letterSpacing: .6, color: studioMuted))),
                Expanded(child: Slider(min: setting.$3, max: setting.$4, divisions: 40,
                  value: setting.$2.clamp(setting.$3, setting.$4).toDouble(),
                  onChangeStart: (_) => _recordHistory(),
                  onChanged: (value) => _updateToolPanel(() => setting.$5(value)))),
                SizedBox(width: 34, child: Text(setting.$2.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ]),
            )),
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Row(children: [
              const Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
              Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.opacity.clamp(0, 1).toDouble(),
                onChanged: (value) => _updateToolPanel(() => layer.opacity = value))),
              SizedBox(width: 34, child: Text('${(layer.opacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
            ])),
          ],
        ]);
        break;
      case 4:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('OBJECT & LAYER MANAGER', 'Select, duplicate, lock or remove objects'),
          SizedBox(height: 75, child: layers.isEmpty
            ? const Center(child: Text('No objects yet. Add text, shapes or images.', style: TextStyle(color: studioMuted, fontSize: 11)))
            : ListView.builder(
                scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: layers.length, itemBuilder: (context, index) {
                  final item = layers[index];
                  return GestureDetector(
                    onTap: () => selectLayer(item.id),
                    onLongPress: () => toggleLayerSelection(item.id),
                    child: Container(
                      width: 112, margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF39402D) : const Color(0xFF303644),
                        borderRadius: BorderRadius.circular(10), border: Border.all(color: selectedIds.contains(item.id) ? studioBlue : Colors.white10)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(item.kind == LayerKind.text ? Icons.title : item.kind == LayerKind.shape ? Icons.category_outlined : Icons.image_outlined,
                          color: selectedIds.contains(item.id) ? studioBlue : studioMuted, size: 18),
                        const Spacer(),
                        Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                        if (selectedIds.contains(item.id)) const Text('SELECTED', style: TextStyle(fontSize: 7, color: studioBlue, fontWeight: FontWeight.w800)),
                        Text(item.kind.name.toUpperCase(), style: const TextStyle(fontSize: 8, color: studioMuted)),
                      ]),
                    ),
                  );
                },
              )),
          fw.Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
            actionChip('Select multiple', Icons.library_add_check, () => toast('Long-press layer cards to add or remove them from the selection.')),
            if (selectedIds.length > 1 && groupedIds.isEmpty) actionChip('Group selected', Icons.group_work, groupSelected),
            if (groupedIds.isNotEmpty) actionChip('Ungroup', Icons.workspaces_outline, ungroupSelected),
            if (selectedIds.length > 1) actionChip('Delete selected', Icons.delete_outline, () { for (final id in selectedIds.toList()) { deleteLayer(id); } }),
          ])),
          if (layer != null) ...[
            heading('ALIGN & TRANSFORM', 'Position and resize the selected object'),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
              for (final item in [
                ('Left', Icons.align_horizontal_left), ('Center', Icons.align_horizontal_center), ('Right', Icons.align_horizontal_right),
                ('Top', Icons.vertical_align_top), ('Middle', Icons.vertical_align_center), ('Bottom', Icons.vertical_align_bottom),
              ]) actionChip(item.$1, item.$2, () => alignSelected(item.$1)),
            ])),
            fw.Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 2), child: Row(children: [
              const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
              Expanded(child: Slider(min: .2, max: 4, divisions: 38, value: layer.scale.clamp(.2, 4).toDouble(),
                onChangeStart: (_) => _recordHistory(),
                onChanged: (value) => _updateToolPanel(() => layer.scale = value))),
              SizedBox(width: 38, child: Text('${(layer.scale * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
            ])),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, children: [
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
            ])),
          ],
        ]);
        break;
      default:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('CANVAS & BACKGROUND', 'Choose a colour or gradient for your artboard'),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
            actionChip('Ivory', Icons.circle, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)])),
            actionChip('Midnight', Icons.dark_mode, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF111827), const Color(0xFF273449)])),
            actionChip('Sunset', Icons.wb_twilight, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFFF8066), const Color(0xFFFFC857)])),
            actionChip('Ocean', Icons.water, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF123C69), const Color(0xFF2A9D8F)])),
            actionChip('Violet', Icons.gradient, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF42275A), const Color(0xFF734B6D)])),
          ])),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 0), child: Text('BACKGROUND COLOURS', style: const TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
            active: canvasBackgroundColors.first,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [color, canvasBackgroundColors.last]))),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
            active: canvasBackgroundColors.last,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [canvasBackgroundColors.first, color]))),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Export editable SVG', Icons.code, exportSvg)),
          heading('DESIGN PRESETS', 'Choose a starting look for your artwork'),
          SizedBox(height: 78, child: ListView(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            children: ['Default', 'Editorial', 'Minimal', 'Bold', 'Neon'].map((name) => GestureDetector(
              onTap: () => _updateToolPanel(() => preset = name),
              child: Container(width: 94, margin: const EdgeInsets.only(right: 9), alignment: Alignment.center,
                decoration: BoxDecoration(gradient: LinearGradient(colors: _colors(name)), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: preset == name ? studioBlue : Colors.black12, width: preset == name ? 2 : 1)),
                child: Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white))),
            )).toList(),
          )),
        ]);
    }
    return content;
  }

  void _showStickerStudio() {
    const categories = <String, List<String>>{
      'Popular': ['⭐', '✨', '🔥', '💯', '🎉', '🏆', '💡', '❤️', '🌟', '💎', '👑', '🚀'],
      'Business': ['💼', '📈', '📣', '🛍️', '🏷️', '💳', '📦', '🎯', '🤝', '🏢', '📊', '🧾'],
      'Food': ['🍔', '🍕', '🍰', '🧁', '🍩', '🍓', '🥑', '☕', '🍹', '🍟', '🍗', '🥗'],
      'Celebration': ['🎂', '🎈', '🎁', '🎊', '🥳', '🎓', '💐', '🏅', '🎆', '🎀', '🪅', '🕯️'],
      'Nature': ['🌸', '🌿', '🌻', '🌈', '☀️', '🌙', '🌊', '🍃', '🌼', '🌴', '🦋', '🌺'],
      'Love': ['❤️', '💕', '💖', '💘', '💝', '💞', '💗', '💓', '💟', '💌', '💍', '🥰'],
    };
    var category = 'Popular';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Widget tile(String sticker) => InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              _recordHistory();
              final layer = DesignLayer(nextId++, 'Sticker $sticker',
                LayerKind.text, text: sticker, x: .38, y: .38,
                fontSize: 66, color: Colors.white);
              layer.bold = false;
              setState(() {
                layers.insert(0, layer);
                selectedId = layer.id;
                selectedIds..clear()..add(layer.id);
                activeTab = 1;
              });
              Navigator.pop(sheetContext);
              toast('Sticker added. Drag it anywhere on your design.');
            },
            child: Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: const Color(0xFF252B36),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10)),
              alignment: Alignment.center,
              child: Text(sticker, style: const TextStyle(fontSize: 34)),
            ),
          );
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: Column(children: [
              const SizedBox(height: 12),
              const Text('STICKER LIBRARY', style: TextStyle(color: Colors.white,
                fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
              const fw.Padding(padding: EdgeInsets.fromLTRB(18, 5, 18, 12),
                child: Text('Choose a sticker to add it as an editable, movable object.',
                  style: TextStyle(color: studioMuted, fontSize: 11))),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  for (final name in categories.keys)
                    fw.Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(name),
                        selected: category == name,
                        onSelected: (_) => setSheetState(() => category = name),
                      ),
                    ),
                ]),
              ),
              Expanded(child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final sticker in categories[category]!) tile(sticker)],
                ),
              )),
            ]),
          );
        },
      ),
    );
  }

  void _showDrawStudio() {
    final strokes = <List<Offset>>[];
    final drawPadKey = GlobalKey();
    var strokeWidth = 5.0;
    var colour = studioBlue;
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => fw.Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            const Text('DRAW STUDIO', style: TextStyle(color: Colors.white,
              fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            const fw.Padding(padding: EdgeInsets.fromLTRB(20, 5, 20, 12),
              child: Text('Draw freely with your finger. Undo strokes, change brush colour and thickness, then add your drawing to the canvas.',
                textAlign: TextAlign.center, style: TextStyle(color: studioMuted, fontSize: 11))),
            Center(child: Container(
              width: 280, height: 280,
              decoration: BoxDecoration(color: const Color(0xFF101319),
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12)),
              child: GestureDetector(
                key: drawPadKey,
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) {
                  final box = drawPadKey.currentContext?.findRenderObject() as RenderBox?;
                  if (box == null) return;
                  final p = box.globalToLocal(details.globalPosition);
                  setSheetState(() => strokes.add([Offset(
                    (p.dx / 280).clamp(0.0, 1.0), (p.dy / 280).clamp(0.0, 1.0))]));
                },
                onPanUpdate: (details) {
                  final box = drawPadKey.currentContext?.findRenderObject() as RenderBox?;
                  if (box == null || strokes.isEmpty) return;
                  final p = box.globalToLocal(details.globalPosition);
                  setSheetState(() => strokes.last.add(Offset(
                    (p.dx / 280).clamp(0.0, 1.0), (p.dy / 280).clamp(0.0, 1.0))));
                },
                child: CustomPaint(painter: _DrawPainter(
                  strokes: strokes, color: colour, strokeWidth: strokeWidth),
                  child: const SizedBox.expand()),
              ),
            )),
            fw.Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: Row(children: [
                const Text('BRUSH', style: TextStyle(color: studioMuted, fontSize: 10)),
                Expanded(child: Slider(min: 1, max: 24, divisions: 23,
                  value: strokeWidth, onChanged: (value) =>
                    setSheetState(() => strokeWidth = value))),
                Text(strokeWidth.round().toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 11)),
              ])),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final swatch in studioSwatches)
                  GestureDetector(onTap: () => setSheetState(() => colour = swatch),
                    child: Container(width: 25, height: 25,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(color: swatch, shape: BoxShape.circle,
                        border: Border.all(color: colour == swatch ? Colors.white : Colors.white30,
                          width: colour == swatch ? 3 : 1)))),
              ])),
            fw.Padding(padding: const EdgeInsets.fromLTRB(12, 5, 12, 14),
              child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: strokes.isEmpty ? null : () =>
                      setSheetState(() => strokes.removeLast()),
                    icon: const Icon(Icons.undo, size: 16), label: const Text('Undo stroke')),
                  OutlinedButton.icon(
                    onPressed: strokes.isEmpty ? null : () =>
                      setSheetState(strokes.clear),
                    icon: const Icon(Icons.delete_outline, size: 16), label: const Text('Clear')),
                  FilledButton.icon(
                    onPressed: strokes.isEmpty ? null : () {
                      _recordHistory();
                      final layer = DesignLayer(nextId++, 'Freehand drawing', LayerKind.draw,
                        x: 0, y: 0, color: colour);
                      layer.drawStrokes = strokes.map((stroke) => List<Offset>.from(stroke)).toList();
                      layer.drawStrokeWidth = strokeWidth;
                      setState(() {
                        layers.insert(0, layer);
                        selectedId = layer.id;
                        selectedIds..clear()..add(layer.id);
                      });
                      Navigator.pop(sheetContext);
                      toast('Drawing added to canvas.');
                    },
                    icon: const Icon(Icons.add, size: 16), label: const Text('Add to canvas')),
                ],
              )),
          ]),
        ),
      ),
    );
  }

  void _showBezierStudio() {
    final points = <Offset>[];
    var closed = false;
    var strokeWidth = 5.0;
    var manualMode = false;
    int? movingNode;
    final bezierPadKey = GlobalKey();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => fw.Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            const Text('BEZIER LOGO STUDIO', style: TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900,
              letterSpacing: 1.1)),
            const fw.Padding(padding: EdgeInsets.fromLTRB(20, 5, 20, 8),
              child: Text('Choose Automatic to smooth your logo path, or Manual to position and edit every anchor point yourself.',
                textAlign: TextAlign.center,
                style: TextStyle(color: studioMuted, fontSize: 11))),
            fw.Padding(padding: const EdgeInsets.only(bottom: 10), child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(value: false, label: Text('Automatic'), icon: Icon(Icons.auto_fix_high)),
                ButtonSegment<bool>(value: true, label: Text('Manual'), icon: Icon(Icons.edit)),
              ], selected: {manualMode}, onSelectionChanged: (value) =>
                setSheetState(() { manualMode = value.first; movingNode = null; }),
            )),
            Center(child: GestureDetector(
              onTapDown: manualMode ? null : (details) {
                final box = bezierPadKey.currentContext?.findRenderObject() as RenderBox?;
                if (box == null) return;
                final local = box.globalToLocal(details.globalPosition);
                setSheetState(() => points.add(Offset(
                  (local.dx / box.size.width).clamp(0.02, .98),
                  (local.dy / box.size.height).clamp(0.02, .98))));
              },
              onPanStart: manualMode ? (details) {
                if (points.isEmpty) return;
                final box = bezierPadKey.currentContext?.findRenderObject() as RenderBox?;
                if (box == null) return;
                final p = box.globalToLocal(details.globalPosition);
                var bestDistance = 28.0;
                int? nearest;
                for (var i = 0; i < points.length; i++) {
                  final dx = points[i].dx * box.size.width - p.dx;
                  final dy = points[i].dy * box.size.height - p.dy;
                  final distance = math.sqrt(dx * dx + dy * dy);
                  if (distance < bestDistance) { bestDistance = distance; nearest = i; }
                }
                setSheetState(() => movingNode = nearest);
              } : null,
              onPanUpdate: manualMode ? (details) {
                final index = movingNode;
                final box = bezierPadKey.currentContext?.findRenderObject() as RenderBox?;
                if (index == null || box == null) return;
                final p = box.globalToLocal(details.globalPosition);
                setSheetState(() => points[index] = Offset(
                  (p.dx / box.size.width).clamp(0.02, .98),
                  (p.dy / box.size.height).clamp(0.02, .98)));
              } : null,
              onPanEnd: manualMode ? (_) => setSheetState(() => movingNode = null) : null,
              child: Container(
                key: bezierPadKey,
                width: 240, height: 240,
                decoration: BoxDecoration(color: const Color(0xFF101319),
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(12)),
                child: CustomPaint(painter: _BezierPainter(
                  points: points, color: studioBlue, closed: closed,
                  strokeWidth: strokeWidth)),
              ),
            )),
            fw.Padding(padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
              child: Row(children: [
                const Text('STROKE', style: TextStyle(color: studioMuted, fontSize: 10)),
                Expanded(child: Slider(min: 1, max: 16, divisions: 15,
                  value: strokeWidth, onChanged: (value) =>
                    setSheetState(() => strokeWidth = value))),
                Text(strokeWidth.round().toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 11)),
              ])),
            fw.Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
              child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: points.isEmpty ? null : () =>
                      setSheetState(() => points.removeLast()),
                    icon: const Icon(Icons.undo, size: 16), label: const Text('Undo node')),
                  OutlinedButton.icon(
                    onPressed: points.isEmpty ? null : () =>
                      setSheetState(() { points.clear(); closed = false; }),
                    icon: const Icon(Icons.delete_outline, size: 16), label: const Text('Clear')),
                  OutlinedButton.icon(
                    onPressed: points.length < 3 ? null : () =>
                      setSheetState(() => closed = !closed),
                    icon: Icon(closed ? Icons.lock_open : Icons.check_circle_outline, size: 16),
                    label: Text(closed ? 'Open path' : 'Close path')),
                  FilledButton.icon(
                    onPressed: points.length < 2 ? null : () {
                      _recordHistory();
                      final layer = DesignLayer(nextId++, 'Bezier Logo', LayerKind.bezier,
                        x: .28, y: .28, color: studioBlue);
                      layer.bezierPoints = List<Offset>.from(points);
                      layer.bezierClosed = closed;
                      layer.bezierStrokeWidth = strokeWidth;
                      setState(() {
                        layers.insert(0, layer);
                        selectedId = layer.id;
                        selectedIds..clear()..add(layer.id);
                        activeTab = 2;
                      });
                      Navigator.pop(sheetContext);
                      toast('Bezier logo added to canvas.');
                    },
                    icon: const Icon(Icons.add, size: 16), label: const Text('Create logo')),
                ],
              )),
          ]),
        ),
      ),
    );
  }

  void _activateShelfTool(String tool) {
    switch (tool) {
      case 'Stickers':
        _showStickerStudio();
        break;
      case 'Import':
        importImage();
        setState(() => activeTab = 3);
        break;
      case 'Draw':
        setState(() => activeTab = 2);
        _showDrawStudio();
        break;
      case 'Shapes':
        setState(() => activeTab = 2);
        showOptions('Shapes', ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon']);
        break;
      case 'Bezier':
        setState(() => activeTab = 2);
        _showBezierStudio();
        break;
      case 'Arrow':
        addShape('Arrow');
        setState(() => activeTab = 2);
        break;
      case 'Text':
        add(LayerKind.text);
        setState(() => activeTab = 1);
        break;
      case 'Font':
        editFont();
        break;
      case 'Colour':
        editColour();
        break;
      case 'Shadow':
        if (selected != null && selected!.kind == LayerKind.text) {
          _recordHistory();
          setState(() => selected!.shadowEnabled = !selected!.shadowEnabled);
        } else {
          setState(() => activeTab = 1);
        }
        break;
      case 'Stroke':
        if (selected != null && selected!.kind == LayerKind.text) {
          _recordHistory();
          setState(() => selected!.outlineWidth = selected!.outlineWidth > 0 ? 0 : 2);
        } else {
          setState(() => activeTab = 1);
        }
        break;
      case 'Gradient':
        if (selected != null && selected!.kind == LayerKind.text) {
          _recordHistory();
          setState(() => selected!.gradientEnabled = !selected!.gradientEnabled);
        } else {
          setState(() => activeTab = 1);
        }
        break;
      case 'Adjust':
      case 'Filters':
        editImage();
        break;
      case 'Canvas':
        setState(() { activeTab = 0; quickTool = 'canvas'; });
        break;
      case 'Layers':
        showLayers();
        break;
      case 'Duplicate':
        if (selected != null) duplicateLayer(selectedId);
        break;
      case 'Delete':
        if (selected != null) deleteLayer(selectedId);
        break;
      case 'Align':
        _showAdvancedTools();
        break;
    }
  }

  void _openToolPanel(int index) => setState(() => activeTab = index);

  void _showAdvancedTools() {
    final index = activeTab;
    final titles = ['DESIGN & CANVAS', 'TEXT TOOLS', 'SHAPE TOOLS', 'IMAGE TOOLS', 'LAYERS & POSITION'];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) {
        _toolPanelSetState = setSheetState;
        return DraggableScrollableSheet(
          expand: false, initialChildSize: .72, minChildSize: .4, maxChildSize: .94,
          builder: (context, scrollController) => Column(children: [
            const SizedBox(height: 10),
            Container(width: 38, height: 4, decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8))),
            fw.Padding(padding: const EdgeInsets.fromLTRB(18, 12, 10, 8), child: Row(children: [
              Expanded(child: Text('${titles[index]} · ADVANCED', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1))),
              IconButton(tooltip: 'Close advanced tools', onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close, color: Colors.white70)),
            ])),
            const Divider(height: 1, color: Color(0xFF353B48)),
            Expanded(child: SingleChildScrollView(controller: scrollController, padding: const EdgeInsets.only(bottom: 24), child: _buildToolPanel())),
          ]),
        );
      }),
    ).whenComplete(() => _toolPanelSetState = null);
  }

  Widget _contextAction(String label, IconData icon, VoidCallback action, {Color? color}) =>
    InkWell(onTap: action, borderRadius: BorderRadius.circular(9), child: Container(
      constraints: const BoxConstraints(minWidth: 62), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 19, color: color ?? Colors.white70), const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.white70, fontWeight: FontWeight.w600)),
      ]),
    ));

  Widget _buildContextToolbar() {
    final layer = selected;
    Widget chip(String label, IconData icon, VoidCallback action, {Color? color}) =>
      _contextAction(label, icon, action, color: color);
    if (quickTool == 'colour') {
      final target = layer;
      return Container(height: 62, color: const Color(0xFF20242D),
        child: Row(children: [
          chip('Back', Icons.arrow_back, () => setState(() => quickTool = null)),
          Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final colour in studioSwatches)
              GestureDetector(onTap: () {
                if (target != null && (target.kind == LayerKind.text || target.kind == LayerKind.shape)) {
                  _recordHistory(); setState(() => target.color = colour);
                }
              }, child: Container(width: 30, height: 30, margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 15),
                decoration: BoxDecoration(color: colour, shape: BoxShape.circle,
                  border: Border.all(color: target?.color == colour ? studioBlue : Colors.white38, width: target?.color == colour ? 3 : 1)))),
          ])),
          chip('More colours', Icons.color_lens_outlined, _showAdvancedTools),
        ]));
    }
    if (quickTool == 'size' && layer != null && layer.kind == LayerKind.text) {
      return Container(height: 62, color: const Color(0xFF20242D), padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          chip('Back', Icons.arrow_back, () => setState(() => quickTool = null)),
          const Text('SIZE', style: TextStyle(fontSize: 9, color: studioMuted)),
          Expanded(child: Slider(min: 12, max: 120, divisions: 54, value: layer.fontSize.clamp(12, 120).toDouble(),
            onChangeStart: (_) => _recordHistory(),
            onChanged: (value) => setState(() => layer.fontSize = value))),
          SizedBox(width: 34, child: Text(layer.fontSize.round().toString(), style: const TextStyle(fontSize: 11))),
        ]));
    }
    if (quickTool == 'canvas') {
      final presets = <String, List<int>>{
        'Square': [1080, 1080], 'Portrait': [1080, 1350],
        'Story': [1080, 1920], 'Landscape': [1920, 1080],
        'Banner': [1500, 500],
      };
      return Container(height: 62, color: const Color(0xFF20242D),
        child: Row(children: [
          chip('Back', Icons.arrow_back, () => setState(() => quickTool = null)),
          Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final entry in presets.entries)
              fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
                child: ActionChip(label: Text(entry.key, style: const TextStyle(fontSize: 10)),
                  onPressed: () => setState(() { canvasWidth = entry.value[0]; canvasHeight = entry.value[1]; }))),
          ])),
          fw.Padding(padding: const EdgeInsets.only(right: 8), child: Text('$canvasWidth × $canvasHeight', style: const TextStyle(fontSize: 9, color: studioBlue))),
        ]));
    }
    if (quickTool == 'layers') {
      return Container(height: 76, color: const Color(0xFF20242D),
        child: Row(children: [
          chip('Back', Icons.arrow_back, () => setState(() => quickTool = null)),
          Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final item in layers)
              Container(width: 190, margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                decoration: BoxDecoration(color: selectedId == item.id ? const Color(0xFF39402D) : studioPanel,
                  borderRadius: BorderRadius.circular(8), border: Border.all(color: selectedId == item.id ? studioBlue : Colors.white12)),
                child: Row(children: [
                  Expanded(child: InkWell(onTap: () => selectLayer(item.id), child: fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 7),
                    child: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10))))),
                  IconButton(tooltip: 'Bring forward', visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
                    onPressed: () => reorderLayer(item.id, -1),
                    icon: const Icon(Icons.keyboard_arrow_up, size: 17)),
                  IconButton(tooltip: 'Send backward', visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
                    onPressed: () => reorderLayer(item.id, 1),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 17)),
                  IconButton(tooltip: item.visible ? 'Hide layer' : 'Show layer', visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
                    onPressed: () { _recordHistory(); setState(() => item.visible = !item.visible); },
                    icon: Icon(item.visible ? Icons.visibility : Icons.visibility_off, size: 16)),
                  IconButton(tooltip: item.locked ? 'Unlock layer' : 'Lock layer', visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
                    onPressed: () => toggleLayerLock(item.id),
                    icon: Icon(item.locked ? Icons.lock : Icons.lock_open, size: 16, color: item.locked ? studioBlue : Colors.white70)),
                ])),
          ])),
        ]));
    }
    final actions = <Widget>[];
    if (activeTab == 1) {
      actions.add(_contextAction('Add text', Icons.add, () => add(LayerKind.text)));
      if (layer != null && layer.kind == LayerKind.text) actions.addAll([
        _contextAction('Edit', Icons.edit, editText),
        _contextAction('Delete', Icons.delete_outline, () => deleteLayer(layer.id), color: const Color(0xFFFF8066)),
        _contextAction('Copy', Icons.copy, () => duplicateLayer(layer.id)),
        _contextAction(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () { _recordHistory(); setState(() => layer.bold = !layer.bold); }),
        _contextAction(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () { _recordHistory(); setState(() => layer.italic = !layer.italic); }),
        _contextAction('Font', Icons.font_download_outlined, editFont),
        _contextAction('Colour', Icons.palette_outlined, editColour),
        _contextAction('Size', Icons.format_size, () => setState(() => quickTool = 'size')),
        _contextAction('Effects', Icons.auto_awesome, _showAdvancedTools),
      ]);
    } else if (activeTab == 2) {
      actions.addAll([
        _contextAction('Rectangle', Icons.crop_square, () => addShape('Rectangle')),
        _contextAction('Circle', Icons.circle_outlined, () => addShape('Circle')),
        _contextAction('Triangle', Icons.change_history, () => addShape('Triangle')),
        _contextAction('Star', Icons.star_outline, () => addShape('Star')),
        _contextAction('Polygon', Icons.hexagon_outlined, () => addShape('Polygon')),
        if (layer != null && layer.kind == LayerKind.shape) _contextAction('Edit', Icons.edit, editShape),
        if (layer != null && layer.kind == LayerKind.shape) _contextAction('Delete', Icons.delete_outline, () => deleteLayer(layer.id), color: const Color(0xFFFF8066)),
        _contextAction('Fill colour', Icons.palette_outlined, editColour),
      ]);
    } else if (activeTab == 3) {
      actions.add(_contextAction('Import', Icons.add_photo_alternate_outlined, importImage));
      if (layer != null && layer.kind == LayerKind.image) actions.addAll([
        _contextAction('Replace', Icons.swap_horiz, replaceSelectedImage),
        _contextAction('Delete', Icons.delete_outline, () => deleteLayer(layer.id), color: const Color(0xFFFF8066)),
        _contextAction('Filters', Icons.filter_vintage, editImage),
        _contextAction('Adjust', Icons.tune, editImage),
      ]);
    } else if (activeTab == 4) {
      actions.addAll([
        _contextAction('Layers', Icons.layers_outlined, () => setState(() => quickTool = 'layers')),
        if (layer != null) _contextAction('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
        if (layer != null) _contextAction('Delete', Icons.delete_outline, () => deleteLayer(layer.id), color: const Color(0xFFFF8066)),
        _contextAction('Advanced', Icons.tune, _showAdvancedTools),
      ]);
    } else {
      actions.addAll([
        _contextAction('Background', Icons.palette_outlined, _showAdvancedTools),
        _contextAction('Canvas size', Icons.aspect_ratio, () => setState(() => quickTool = 'canvas')),
        _contextAction('Layers', Icons.layers_outlined, () => setState(() => quickTool = 'layers')),
        _contextAction('Grid', Icons.grid_on, () => setState(() => grid = !grid)),
        _contextAction('Advanced', Icons.tune, _showAdvancedTools),
      ]);
    }
    actions.add(_contextAction('More', Icons.more_horiz, _showAdvancedTools));
    return Container(height: 62, decoration: const BoxDecoration(
      color: Color(0xFF20242D),
      border: Border(top: BorderSide(color: Color(0xFF303744)), bottom: BorderSide(color: Color(0xFF303744))),
    ), child: ListView(key: const ValueKey('contextual-toolbar-scroll'), scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: actions));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: openTextTool,
        onMore: showMoreTools,
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        onZoom: () => setState(() => zoom = zoom >= 1.5 ? .75 : zoom + .25),
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: openSelectedTools)),
          ])
        : Stack(fit: StackFit.expand, children: [
            _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer),
            if (layersPanelOpen) _buildFloatingLayersPanel(),
          ])),
      if (!desktop) ...[
        _ToolShelf(active: activeTab, onTool: _activateShelfTool),
        _buildContextToolbar(),
        _BottomBar(active: activeTab, onTap: _openToolPanel),
      ],
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onMore, required this.onUndo, required this.onDelete, required this.onZoom,
    required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onMore, onUndo, onZoom, onGrid, onLayers;
  final VoidCallback? onDelete;

  Widget _button(String tooltip, IconData icon, VoidCallback action) => IconButton(
    tooltip: tooltip,
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints.tightFor(width: 42, height: 42),
    onPressed: action,
    icon: Icon(icon, color: Colors.white, size: 21),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 104,
    decoration: const BoxDecoration(
      color: Color(0xFF20242D),
      border: Border(bottom: BorderSide(color: Color(0xFF343B49), width: 1)),
    ),
    child: Column(children: [
      Expanded(child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _button('Add', Icons.add_rounded, onAdd),
          _button('Save project', Icons.save_outlined, onSave),
          _button('Share / export', Icons.share_rounded, onShare),
          _button('Add text', Icons.format_quote_rounded, onText),
          _button('More tools', Icons.more_vert_rounded, onMore),
        ],
      )),
      Container(height: 1, color: Colors.white12),
      Expanded(child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 26, height: 26,
                decoration: BoxDecoration(color: studioBlue, borderRadius: BorderRadius.circular(7)),
                child: const Icon(Icons.auto_awesome, color: Color(0xFF111318), size: 16)),
              const SizedBox(width: 6),
              const Text('DESIGN', style: TextStyle(color: Colors.white, fontSize: 10,
                fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            ],
          )),
          _button('Undo', Icons.undo_rounded, onUndo),
          _button('Zoom canvas', Icons.zoom_in_rounded, onZoom),
          _button('Grid', Icons.grid_on_rounded, onGrid),
          _button('Layers panel', Icons.layers_rounded, onLayers),
        ],
      )),
    ]),
  );
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.grid, required this.backgroundColors, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool grid;
  final List<Color> backgroundColors;
  final int canvasWidth;
  final int canvasHeight;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onDragSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final double? verticalGuideX;
  final double? horizontalGuideY;
  final void Function(int, double) onResize;
  final void Function(int, double) onRotate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final aspect = canvasWidth / canvasHeight;
    final availableWidth = (constraints.maxWidth - 36).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 56).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    return Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF171A21), Color(0xFF111318)])), child: Stack(children: [
      Center(child: Transform.scale(scale: zoom, child: RepaintBoundary(key: repaintKey, child: Container(
        width: side, height: canvasHeightOnScreen, clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
        child: Stack(children: [
          if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          ...visible.reversed.map((layer) => DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen, onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id), onMove: (delta) => onMove(layer.id, Offset(delta.dx, delta.dy * side / canvasHeightOnScreen), side * zoom), onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta), onRotate: (delta) => onRotate(layer.id, delta))),
          if (verticalGuideX != null || horizontalGuideY != null)
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
        ]),
      )))),
      Positioned(left: 12, bottom: 8, child: Text('${canvasWidth} × ${canvasHeight} px  •  ${(zoom * 100).round()}%',
        style: const TextStyle(color: Colors.white54, fontSize: 11))),
    ]));
  });
}

class DesignCanvasLayer extends StatelessWidget {
  const DesignCanvasLayer({super.key, required this.layer, required this.selected, required this.canvasSide, required this.canvasHeight, required this.onTap, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final double canvasHeight;
  final VoidCallback onTap;
  final VoidCallback onDragSelect;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final ValueChanged<double> onResize;
  final ValueChanged<double> onRotate;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (layer.kind == LayerKind.draw) {
      content = SizedBox(width: canvasSide, height: canvasHeight, child: CustomPaint(
        painter: _DrawPainter(strokes: layer.drawStrokes, color: layer.color, strokeWidth: layer.drawStrokeWidth)));
    } else if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, color: layer.color,
          closed: layer.bezierClosed, strokeWidth: layer.bezierStrokeWidth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor)));
    } else if (layer.kind == LayerKind.image) {
      content = layer.imageData == null
        ? Container(width: 120, height: 90, color: const Color(0xFFE7E7E7),
            child: const Icon(Icons.add_photo_alternate_outlined, color: Colors.black45, size: 38))
        : ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: layer.blur, sigmaY: layer.blur),
            child: ColorFiltered(colorFilter: _imageFilter(layer.imageFilter),
              child: ColorFiltered(colorFilter: _adjustmentFilter(layer.brightness, layer.contrast, layer.saturation),
                child: Image.memory(base64Decode(layer.imageData!), width: 160, height: 160, fit: BoxFit.contain))));
    } else {
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final textStyle = TextStyle(color: layer.color, fontSize: layer.fontSize,
        height: 1, fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
        fontStyle: layer.italic ? FontStyle.italic : FontStyle.normal,
        fontFamily: layer.fontFamily, letterSpacing: layer.letterSpacing,
        shadows: layer.shadowEnabled ? [Shadow(color: const Color(0x99000000),
          blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null);
      content = Container(padding: const EdgeInsets.all(5),
        decoration: selected ? BoxDecoration(border: Border.all(color: studioBlue, width: 2), borderRadius: BorderRadius.circular(2)) : null,
        child: Container(
          padding: layer.backgroundEnabled ? EdgeInsets.all(layer.backgroundPadding) : EdgeInsets.zero,
          decoration: layer.backgroundEnabled ? BoxDecoration(color: layer.textBackgroundColor, borderRadius: BorderRadius.circular(layer.backgroundRadius)) : null,
          child: Stack(children: [
            if (layer.outlineWidth > 0)
              Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(
                color: null, foreground: Paint()..style = PaintingStyle.stroke
                  ..strokeWidth = layer.outlineWidth..color = layer.outlineColor)),
            if (layer.gradientEnabled)
              ShaderMask(shaderCallback: (bounds) => LinearGradient(colors: [layer.gradientStart, layer.gradientEnd]).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(color: Colors.white))),
            if (!layer.gradientEnabled) Text(displayText, textAlign: layer.textAlign, style: textStyle),
          ]),
        ));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanStart: (_) {
          // Select without opening the tool panel so the canvas stays stable
          // while the pointer is dragging the object.
          onDragSelect();
          onMoveStart();
        },
        onPanUpdate: (details) => onMove(details.delta),
        onPanEnd: (_) => onMoveEnd(), onPanCancel: onMoveEnd,
        child: Opacity(opacity: layer.visible ? layer.opacity.clamp(0.0, 1.0) : 0,
          child: Transform.rotate(angle: layer.rotation,
            child: Transform.scale(scale: layer.scale, child: Transform.scale(
              scaleX: layer.flipHorizontal ? -1 : 1,
              child: Stack(clipBehavior: Clip.none, children: [
                content,
                if (selected) ...[
                  Positioned(right: -7, bottom: -7, child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => onMoveStart(),
                    onPanUpdate: (details) => onResize(details.delta.dy),
                    child: _TransformHandle(icon: Icons.open_in_full_rounded))),
                  Positioned(left: -7, top: -27, child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => onMoveStart(),
                    onPanUpdate: (details) => onRotate(details.delta.dx),
                    child: _TransformHandle(icon: Icons.rotate_right_rounded))),
                ],
              ])))))));
  }
}


class _SnapGuidePainter extends CustomPainter {
  const _SnapGuidePainter({this.vertical, this.horizontal});
  final double? vertical;
  final double? horizontal;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF39D9C4)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    if (vertical != null) {
      final x = vertical! * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    if (horizontal != null) {
      final y = horizontal! * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnapGuidePainter oldDelegate) =>
      oldDelegate.vertical != vertical || oldDelegate.horizontal != horizontal;
}

class _TransformHandle extends StatelessWidget {
  const _TransformHandle({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 25, height: 25,
    decoration: BoxDecoration(
      color: studioBlue,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFF111318), width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
    ),
    child: Icon(icon, size: 13, color: const Color(0xFF111318)),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF416B60), Color(0xFFB2B77C)];
  if (name.toLowerCase().contains('thin') || name == 'Minimal') return const [Color(0xFF59616F), Color(0xFF242A35)];
  if (name == 'Bold') return const [Color(0xFFB45C48), Color(0xFF542D3A)];
  if (name == 'Neon') return const [Color(0xFF3B356B), Color(0xFF1A2035)];
  return const [Color(0xFF344A5C), Color(0xFF121C2B)];
}

class _ToolShelf extends StatelessWidget {
  const _ToolShelf({required this.active, required this.onTool});
  final int active;
  final ValueChanged<String> onTool;

  static const List<List<(String, IconData)>> tools = [
    [('Stickers', Icons.stars_rounded), ('Import', Icons.image_outlined),
      ('Draw', Icons.brush_rounded), ('Shapes', Icons.category_outlined),
      ('Bezier', Icons.gesture_rounded), ('Arrow', Icons.arrow_upward_rounded),
      ('Canvas', Icons.aspect_ratio_rounded), ('Delete', Icons.delete_outline_rounded)],
    [('Text', Icons.title_rounded), ('Font', Icons.font_download_outlined),
      ('Colour', Icons.palette_outlined), ('Shadow', Icons.blur_on_rounded),
      ('Stroke', Icons.border_color_rounded), ('Gradient', Icons.gradient_rounded)],
    [('Shapes', Icons.category_outlined), ('Bezier', Icons.gesture_rounded),
      ('Arrow', Icons.arrow_upward_rounded), ('Colour', Icons.palette_outlined),
      ('Stroke', Icons.border_style_rounded)],
    [('Import', Icons.add_photo_alternate_outlined), ('Adjust', Icons.tune_rounded),
      ('Filters', Icons.photo_filter_outlined), ('Canvas', Icons.crop_rounded)],
    [('Layers', Icons.layers_outlined), ('Align', Icons.align_horizontal_center),
      ('Duplicate', Icons.copy_rounded), ('Delete', Icons.delete_outline_rounded)],
  ];

  @override
  Widget build(BuildContext context) {
    final entries = tools[active.clamp(0, tools.length - 1)];
    return Container(
      height: 76,
      color: const Color(0xFFF0F0F0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return Tooltip(
            message: entry.$1 == 'Delete' ? 'Delete selected object' : entry.$1,
            child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onTool(entry.$1),
            child: SizedBox(
              width: 76,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(entry.$2, size: 25, color: const Color(0xFF5B5B5B)),
                const SizedBox(height: 4),
                Text(entry.$1.toLowerCase(), maxLines: 1,
                  style: const TextStyle(fontSize: 10, color: Color(0xFF666666))),
              ]),
            ),
          ));
        },
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.active, required this.onTap});
  final int active;
  final ValueChanged<int> onTap;
  static const icons = [
    Icons.palette_outlined, Icons.text_fields_rounded, Icons.category_outlined,
    Icons.image_outlined, Icons.layers_outlined,
  ];
  static const labels = ['Design', 'Text', 'Shapes', 'Image', 'Layers'];

  @override
  Widget build(BuildContext context) => Container(
    height: 68,
    decoration: const BoxDecoration(
      color: Color(0xFF171A21),
      border: Border(top: BorderSide(color: Color(0xFF2B303A), width: 1)),
    ),
    child: SafeArea(top: false, child: Row(children: List.generate(5, (i) =>
      Expanded(child: InkWell(
        key: ValueKey('bottom-nav-${labels[i].toLowerCase()}'),
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: fw.Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 5),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 42, height: 28,
              decoration: BoxDecoration(
                color: active == i ? studioBlue.withValues(alpha: .14) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icons[i], size: 20,
                color: active == i ? studioBlue : const Color(0xFF858C9A)),
            ),
            const SizedBox(height: 3),
            Text(labels[i], style: TextStyle(fontSize: 9,
              letterSpacing: .2,
              fontWeight: active == i ? FontWeight.w800 : FontWeight.w500,
              color: active == i ? studioBlue : const Color(0xFF858C9A))),
          ]),
        ),
      )),
    ))),
  );
}

class _DesktopTools extends StatelessWidget {
  const _DesktopTools({required this.onText, required this.onShape, required this.onImage});
  final VoidCallback onText, onShape, onImage;
  @override
  Widget build(BuildContext context) => Container(color: const Color(0xFF191A20), child: Column(children: [
    IconButton(tooltip: 'Text tools', onPressed: onText, icon: const Icon(Icons.title)),
    IconButton(tooltip: 'Shape tools', onPressed: onShape, icon: const Icon(Icons.crop_square)),
    IconButton(tooltip: 'Image tools', onPressed: onImage, icon: const Icon(Icons.image_outlined)),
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
  Widget build(BuildContext context) => fw.Padding(padding: const EdgeInsets.all(16), child: Row(children: [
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

ColorFilter _adjustmentFilter(double brightness, double contrast, double saturation) {
  final sat = 1 + saturation;
  final sr = .2126 * (1 - sat);
  final sg = .7152 * (1 - sat);
  final sb = .0722 * (1 - sat);
  final c = 1 + contrast;
  final offset = 255 * brightness + 128 * (1 - c);
  return ColorFilter.matrix(<double>[
    (sr + sat) * c, sg * c, sb * c, 0, offset,
    sr * c, (sg + sat) * c, sb * c, 0, offset,
    sr * c, sg * c, (sb + sat) * c, 0, offset,
    0, 0, 0, 1, 0,
  ]);
}

ColorFilter _imageFilter(String name) {
  switch (name) {
    case 'Mono':
      return const ColorFilter.matrix(<double>[
        .2126, .7152, .0722, 0, 0,
        .2126, .7152, .0722, 0, 0,
        .2126, .7152, .0722, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    case 'Warm':
      return const ColorFilter.matrix(<double>[
        1.12, .04, 0, 0, 8,
        .02, 1.02, 0, 0, 2,
        0, 0, .86, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    case 'Cool':
      return const ColorFilter.matrix(<double>[
        .92, 0, 0, 0, 0,
        0, 1.02, 0, 0, 0,
        0, 0, 1.14, 0, 8,
        0, 0, 0, 1, 0,
      ]);
    case 'Vintage':
      return const ColorFilter.matrix(<double>[
        .9, .1, .02, 0, 8,
        .08, .88, .04, 0, 4,
        .04, .12, .72, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    case 'Invert':
      return const ColorFilter.matrix(<double>[
        -1, 0, 0, 0, 255,
        0, -1, 0, 0, 255,
        0, 0, -1, 0, 255,
        0, 0, 0, 1, 0,
      ]);
    default:
      return const ColorFilter.mode(Colors.transparent, BlendMode.dst);
  }
}

class _DrawPainter extends CustomPainter {
  const _DrawPainter({required this.strokes, required this.color, required this.strokeWidth});
  final List<List<Offset>> strokes;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = Path()..moveTo(stroke.first.dx * size.width, stroke.first.dy * size.height);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * size.width, stroke[i].dy * size.height);
      }
      if (stroke.length == 1) {
        canvas.drawCircle(Offset(stroke.first.dx * size.width, stroke.first.dy * size.height),
          strokeWidth / 2, Paint()..color = color);
      } else {
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawPainter oldDelegate) =>
    oldDelegate.strokes != strokes || oldDelegate.color != color ||
    oldDelegate.strokeWidth != strokeWidth;
}

class _BezierPainter extends CustomPainter {
  const _BezierPainter({required this.points, required this.color,
    required this.closed, required this.strokeWidth});
  final List<Offset> points;
  final Color color;
  final bool closed;
  final double strokeWidth;

  Path buildPath(Size size) {
    final path = Path();
    if (points.isEmpty) return path;
    Offset scaled(Offset point) => Offset(point.dx * size.width, point.dy * size.height);
    final first = scaled(points.first);
    path.moveTo(first.dx, first.dy);
    if (points.length == 1) {
      path.addOval(Rect.fromCircle(center: first, radius: 3));
      return path;
    }
    for (var i = 1; i < points.length; i++) {
      final previous = scaled(points[i - 1]);
      final current = scaled(points[i]);
      final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
      path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
      if (i == points.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
    }
    if (closed && points.length > 2) path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildPath(size);
    if (closed && points.length > 2) {
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: .22)..style = PaintingStyle.fill);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    for (final point in points) {
      canvas.drawCircle(Offset(point.dx * size.width, point.dy * size.height), 3.5,
        Paint()..color = studioBlue);
    }
  }

  @override
  bool shouldRepaint(covariant _BezierPainter oldDelegate) =>
    oldDelegate.points != points || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.strokeWidth != strokeWidth;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({required this.type, required this.color, required this.selected, this.strokeWidth = 0, this.strokeColor = Colors.black});
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.fill;
    final rect = Offset.zero & size;
    if (type == 'Circle') {
      canvas.drawCircle(rect.center, size.shortestSide * .46, paint);
      if (strokeWidth > 0) canvas.drawCircle(rect.center, size.shortestSide * .46, Paint()..color = strokeColor..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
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
      if (strokeWidth > 0) canvas.drawPath(path, Paint()..color = strokeColor..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
    } else {
      final shapeRect = RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4));
      canvas.drawRRect(shapeRect, paint);
      if (strokeWidth > 0) canvas.drawRRect(shapeRect, Paint()..color = strokeColor..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
    }
    if (selected) {
      final outline = Paint()..color = studioBlue..style = PaintingStyle.stroke..strokeWidth = 2;
      canvas.drawRect(rect.deflate(1), outline);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color || oldDelegate.selected != selected || oldDelegate.strokeWidth != strokeWidth || oldDelegate.strokeColor != strokeColor;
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
