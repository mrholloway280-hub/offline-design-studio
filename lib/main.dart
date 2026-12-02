import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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

class _StudioHomePageState extends State<StudioHomePage> {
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
  StateSetter? _toolPanelSetState;
  bool exportingCanvas = false;
  final Map<String, String> installedFonts = {};
  final List<Color> studioSwatches = const [Color(0xFFF4F1E8), Color(0xFF171920), Color(0xFFD5F36A), Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5), Color(0xFF6AA8FF), Color(0xFFFFC857)];
  bool grid = false;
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
        .replaceFirst(RegExp(r'\.(ttf|otf), caseSensitive: false), '')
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
      'Poppins': 'https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/Poppins%5Bwght%5D.ttf',
      'Montserrat': 'https://raw.githubusercontent.com/google/fonts/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf',
      'Oswald': 'https://raw.githubusercontent.com/google/fonts/main/ofl/oswald/Oswald%5Bwght%5D.ttf',
      'Lato': 'https://raw.githubusercontent.com/google/fonts/main/ofl/lato/Lato%5Bwght%5D.ttf',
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
    setState(() { selectedId = id; selectedIds..clear()..add(id); });
  }

  void toggleLayerSelection(int id) {
    setState(() {
      if (selectedIds.contains(id)) { if (selectedIds.length > 1) selectedIds.remove(id); }
      else { selectedIds.add(id); }
      selectedId = id;
    });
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
    });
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
    'canvas': {'width': 1080, 'height': 1080,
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
      });
    } catch (error) { toast('Could not import image: $error'); }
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
          elements.add('<g transform="$transform" opacity="$opacity"><text x="0" y="0" text-anchor="$anchor" font-family="${_xml(layer.fontFamily)}" font-size="${layer.fontSize}" font-weight="$weight" font-style="$italic" letter-spacing="${layer.letterSpacing}" fill="#${layer.color.value.toRadixString(16).substring(2)}">${_xml(layer.text)}</text></g>');
        } else if (layer.kind == LayerKind.image && layer.imageData != null) {
          elements.add('<g transform="$transform" opacity="$opacity"><image x="0" y="0" width="160" height="160" preserveAspectRatio="xMidYMid meet" href="data:image/png;base64,${layer.imageData}"/></g>');
        } else if (layer.kind == LayerKind.shape) {
          final fill = '#${layer.color.value.toRadixString(16).substring(2)}';
          final stroke = layer.shapeStrokeWidth > 0 ? '#${layer.shapeStrokeColor.value.toRadixString(16).substring(2)}' : 'none';
          String shape;
          switch (layer.shapeType) {
            case 'Circle': shape = '<circle cx="56" cy="56" r="51" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            case 'Triangle': shape = '<polygon points="56,4 108,108 4,108" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            case 'Star': shape = '<polygon points="56,2 69,39 108,40 77,64 88,105 56,81 24,105 35,64 4,40 43,39" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            default: shape = '<rect x="4" y="4" width="104" height="104" rx="4" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
          }
          elements.add('<g transform="$transform" opacity="$opacity">$shape</g>');
        }
      }
      final background = '<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#${canvasBackgroundColors.first.value.toRadixString(16).substring(2)}"/><stop offset="1" stop-color="#${canvasBackgroundColors.last.value.toRadixString(16).substring(2)}"/></linearGradient></defs><rect width="1080" height="1080" fill="url(#bg)"/>';
      final svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1080" height="1080" viewBox="0 0 1080 1080">$background${elements.join()}</svg>';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Export editable SVG', fileName: 'design_studio.svg',
        type: FileType.custom, allowedExtensions: ['svg'], bytes: utf8.encode(svg));
      if (path != null) toast('SVG exported successfully.');
    } catch (error) { toast('SVG export failed: $error'); }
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
        _SheetTitle('Create on canvas'),
        _MenuItem(Icons.title, 'Text layer', () { Navigator.pop(sheetContext); add(LayerKind.text); setState(() => activeTab = 1); }),
        _MenuItem(Icons.crop_square, 'Shape layer', () { Navigator.pop(sheetContext); setState(() => activeTab = 2); addShape('Rectangle'); }),
        _MenuItem(Icons.image_outlined, 'Import image', () { Navigator.pop(sheetContext); importImage(); setState(() => activeTab = 3); }),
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
    setState(() => activeTab = 1);
  }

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
    Widget heading(String title, String subtitle) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .4, color: Colors.white)),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: studioMuted)),
        ])),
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
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Add text', Icons.add, () { add(LayerKind.text); })),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Edit content, size and colour'),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextFormField(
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
              Padding(padding: const EdgeInsets.fromLTRB(16, 7, 16, 0), child: Row(children: [
                const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(
                  min: 12, max: 100, divisions: 44, value: layer.fontSize.clamp(12, 100).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.fontSize = value),
                )),
                SizedBox(width: 34, child: Text(layer.fontSize.round().toString(), style: const TextStyle(fontSize: 11, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () { _recordHistory(); _updateToolPanel(() => layer.bold = !layer.bold); }),
                actionChip(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () { _recordHistory(); _updateToolPanel(() => layer.italic = !layer.italic); }),
                actionChip('Align left', Icons.format_align_left, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.left); }),
                actionChip('Center', Icons.format_align_center, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.center); }),
                actionChip('Align right', Icons.format_align_right, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.right); }),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Row(children: [
                const Text('TRACKING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: -2, max: 8, divisions: 20, value: layer.letterSpacing.clamp(-2, 8).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.letterSpacing = value))),
                SizedBox(width: 32, child: Text(layer.letterSpacing.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.gradientEnabled ? 'Gradient on' : 'Gradient fill', Icons.gradient, () { _recordHistory(); _updateToolPanel(() => layer.gradientEnabled = !layer.gradientEnabled); }),
                actionChip(layer.backgroundEnabled ? 'Background on' : 'Text background', Icons.format_color_fill, () { _recordHistory(); _updateToolPanel(() => layer.backgroundEnabled = !layer.backgroundEnabled); }),
                actionChip(layer.shadowEnabled ? 'Shadow on' : 'Shadow', Icons.blur_on, () { _recordHistory(); _updateToolPanel(() => layer.shadowEnabled = !layer.shadowEnabled); }),
                actionChip(layer.outlineWidth > 0 ? 'Outline on' : 'Outline', Icons.border_color, () { _recordHistory(); _updateToolPanel(() => layer.outlineWidth = layer.outlineWidth > 0 ? 0 : 2); }),
                actionChip(layer.uppercase ? 'lowercase' : 'UPPERCASE', Icons.text_fields, () { _recordHistory(); _updateToolPanel(() => layer.uppercase = !layer.uppercase); }),
              ])),
              if (layer.gradientEnabled) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT START', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientStart, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientStart = color); })),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT END', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientEnd, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientEnd = color); })),
              ],
              if (layer.backgroundEnabled) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.textBackgroundColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.textBackgroundColor = color); })),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                  const Text('PADDING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                  Expanded(child: Slider(min: 0, max: 24, divisions: 12, value: layer.backgroundPadding.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundPadding = v))),
                  SizedBox(width: 28, child: Text(layer.backgroundPadding.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
                ])),
              ],
              if (layer.shadowEnabled) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('SHADOW', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 24, divisions: 24, value: layer.shadowBlur.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.shadowBlur = v))),
                SizedBox(width: 28, child: Text(layer.shadowBlur.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('STROKE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 1, max: 8, divisions: 14, value: layer.outlineWidth.clamp(1, 8).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineWidth = v))),
                SizedBox(width: 28, child: Text(layer.outlineWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0)
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(
                  active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.outlineColor = color); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.opacity.clamp(0, 1).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.opacity = value))),
                SizedBox(width: 34, child: Text('${(layer.opacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 5), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip('Import font', Icons.upload_file, importFont),
                actionChip('Download fonts', Icons.download, showFontLibrary),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [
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
            children: ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon'].map((name) => Padding(
              padding: const EdgeInsets.only(right: 9),
              child: actionChip(name, name == 'Circle' ? Icons.circle_outlined : name == 'Triangle' ? Icons.change_history : name == 'Star' ? Icons.star_outline : name == 'Polygon' ? Icons.hexagon_outlined : Icons.crop_square, () => addShape(name)),
            )).toList(),
          )),
          if (layer != null && layer.kind == LayerKind.shape) ...[
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
              active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Wrap(spacing: 7, children: [
              actionChip(layer.shapeStrokeWidth > 0 ? 'Remove outline' : 'Add outline', Icons.border_outer,
                () { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3); }),
            ])),
            if (layer.shapeStrokeWidth > 0)
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.shapeStrokeColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeColor = color); })),
          ],
        ]);
        break;
      case 3:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('IMAGE WORKSPACE', 'Import and position images on your canvas'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, runSpacing: 7, children: [
            actionChip('Import image', Icons.add_photo_alternate_outlined, importImage),
            if (layer != null && layer.kind == LayerKind.image) ...[
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
              actionChip('Scale +', Icons.zoom_in, () => transformSelected(scaleFactor: 1.12)),
              actionChip('Scale −', Icons.zoom_out, () => transformSelected(scaleFactor: .89)),
              actionChip('Flip horizontal', Icons.flip, () { _recordHistory(); _updateToolPanel(() => layer.flipHorizontal = !layer.flipHorizontal); }),
            ],
          ])),
          if (layer != null && layer.kind == LayerKind.image) ...[
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 2), child: const Text('IMAGE LOOKS', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
              for (final filter in ['Original', 'Mono', 'Warm', 'Cool', 'Vintage', 'Invert'])
                actionChip(filter, Icons.filter_vintage, () { _recordHistory(); _updateToolPanel(() => layer.imageFilter = filter); }),
            ])),
            ...[
              ('BRIGHTNESS', layer.brightness, -1.0, 1.0, (double v) => layer.brightness = v),
              ('CONTRAST', layer.contrast, -1.0, 1.0, (double v) => layer.contrast = v),
              ('SATURATION', layer.saturation, -1.0, 1.0, (double v) => layer.saturation = v),
              ('BLUR', layer.blur, 0.0, 12.0, (double v) => layer.blur = v),
            ].map((setting) => Padding(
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
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Row(children: [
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
          Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
            actionChip('Select multiple', Icons.library_add_check, () => toast('Long-press layer cards to add or remove them from the selection.')),
            if (selectedIds.length > 1 && groupedIds.isEmpty) actionChip('Group selected', Icons.group_work, groupSelected),
            if (groupedIds.isNotEmpty) actionChip('Ungroup', Icons.workspaces_outline, ungroupSelected),
            if (selectedIds.length > 1) actionChip('Delete selected', Icons.delete_outline, () { for (final id in selectedIds.toList()) { deleteLayer(id); } }),
          ])),
          if (layer != null) ...[
            heading('ALIGN & TRANSFORM', 'Position and resize the selected object'),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
              for (final item in [
                ('Left', Icons.align_horizontal_left), ('Center', Icons.align_horizontal_center), ('Right', Icons.align_horizontal_right),
                ('Top', Icons.vertical_align_top), ('Middle', Icons.vertical_align_center), ('Bottom', Icons.vertical_align_bottom),
              ]) actionChip(item.$1, item.$2, () => alignSelected(item.$1)),
            ])),
            Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 2), child: Row(children: [
              const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
              Expanded(child: Slider(min: .2, max: 4, divisions: 38, value: layer.scale.clamp(.2, 4).toDouble(),
                onChangeStart: (_) => _recordHistory(),
                onChanged: (value) => _updateToolPanel(() => layer.scale = value))),
              SizedBox(width: 38, child: Text('${(layer.scale * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
            ])),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, children: [
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
            ])),
          ],
        ]);
        break;
      default:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('CANVAS & BACKGROUND', 'Choose a colour or gradient for your artboard'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
            actionChip('Ivory', Icons.circle, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)])),
            actionChip('Midnight', Icons.dark_mode, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF111827), const Color(0xFF273449)])),
            actionChip('Sunset', Icons.wb_twilight, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFFF8066), const Color(0xFFFFC857)])),
            actionChip('Ocean', Icons.water, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF123C69), const Color(0xFF2A9D8F)])),
            actionChip('Violet', Icons.gradient, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF42275A), const Color(0xFF734B6D)])),
          ])),
          Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 0), child: Text('BACKGROUND COLOURS', style: const TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
            active: canvasBackgroundColors.first,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [color, canvasBackgroundColors.last]))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
            active: canvasBackgroundColors.last,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [canvasBackgroundColors.first, color]))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Export editable SVG', Icons.code, exportSvg)),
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

  void _openToolPanel(int index) {
    setState(() => activeTab = index);
    final titles = ['DESIGN & CANVAS', 'TEXT TOOLS', 'SHAPE TOOLS', 'IMAGE TOOLS', 'LAYERS & POSITION'];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) {
        _toolPanelSetState = setSheetState;
        return DraggableScrollableSheet(
        expand: false,
        initialChildSize: .58,
        minChildSize: .32,
        maxChildSize: .9,
        builder: (context, scrollController) => Column(children: [
          const SizedBox(height: 10),
          Container(width: 38, height: 4, decoration: BoxDecoration(
            color: Colors.white30, borderRadius: BorderRadius.circular(8))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
            child: Row(children: [
              Expanded(child: Text(titles[index], style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800,
                letterSpacing: 1.1))),
              IconButton(
                tooltip: 'Close tools panel',
                onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close, color: Colors.white70),
              ),
            ]),
          ),
          const Divider(height: 1, color: Color(0xFF353B48)),
          Expanded(child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.only(bottom: 24),
            child: _buildToolPanel(),
          )),
        ]),
        );
      }),
    ).whenComplete(() => _toolPanelSetState = null);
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
        onMore: () => showOptions('More tools', ['Open projects', 'Export project file', 'Export SVG', 'Rotate left', 'Rotate right', 'Scale up', 'Scale down', 'Canvas size', 'Export settings', 'Preferences']),
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        onZoom: () => setState(() => zoom = zoom >= 1.5 ? .75 : zoom + .25),
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: editText, onShape: () => add(LayerKind.shape))),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, onSelect: (id) { selectLayer(id); final item = layers.firstWhere((entry) => entry.id == id); setState(() => activeTab = item.kind == LayerKind.text ? 1 : item.kind == LayerKind.shape ? 2 : 3); }, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: selectLayer)),
          ])
        : _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: selectedId, zoom: zoom, grid: grid, backgroundColors: canvasBackgroundColors, onSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer)),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onMore, required this.onUndo, required this.onDelete, required this.onZoom,
    required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onMore, onUndo, onZoom, onGrid, onLayers;
  final VoidCallback? onDelete;

  double get compactWidth => 36;

  Widget _toolButton({required String tooltip, required IconData icon, required VoidCallback onPressed}) =>
    IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: BoxConstraints.tightFor(width: compactWidth, height: 42),
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white70, size: 19),
    );

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 390;
    return Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: const BoxDecoration(
      color: Color(0xFF111318),
      border: Border(bottom: BorderSide(color: Color(0xFF282D37), width: 1)),
    ),
    child: Row(children: [
      Container(
        width: 30, height: 30,
        decoration: BoxDecoration(color: studioBlue, borderRadius: BorderRadius.circular(9)),
        child: const Icon(Icons.auto_awesome, color: Color(0xFF111318), size: 17),
      ),
      const SizedBox(width: 9),
      Expanded(child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STUDIO', style: TextStyle(fontSize: 12, letterSpacing: 1.8,
            color: Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
          if (!compact) ...[
            const SizedBox(height: 2),
            const Text('CREATIVE WORKSPACE', style: TextStyle(fontSize: 8,
              letterSpacing: 1.1, color: studioMuted, fontWeight: FontWeight.w600)),
          ],
        ],
      )),
      _toolButton(tooltip: 'Undo', icon: Icons.undo_rounded, onPressed: onUndo),
      IconButton(
        tooltip: 'Delete selected object',
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 42),
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF8066), size: 19),
      ),
      _toolButton(tooltip: 'Add object', icon: Icons.add_rounded, onPressed: onAdd),
      _toolButton(tooltip: 'Save project', icon: Icons.save_outlined, onPressed: onSave),
      const SizedBox(width: 3),
      SizedBox(height: 36, child: FilledButton.icon(
        onPressed: onShare,
        style: FilledButton.styleFrom(
          backgroundColor: studioBlue,
          foregroundColor: const Color(0xFF111318),
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.file_download_outlined, size: 16),
        label: compact ? const SizedBox.shrink() : const Text('Export', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
      )),
      _toolButton(tooltip: 'More tools', icon: Icons.more_horiz_rounded, onPressed: onMore),
    ]),
  );
  }
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.grid, required this.backgroundColors, required this.onSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool grid;
  final List<Color> backgroundColors;
  final ValueChanged<int> onSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final double? verticalGuideX;
  final double? horizontalGuideY;
  final void Function(int, double) onResize;
  final void Function(int, double) onRotate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final side = (constraints.maxWidth - 36).clamp(120.0, constraints.maxHeight - 56);
    final visible = layers.where((item) => item.visible).toList();
    return Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF171A21), Color(0xFF111318)])), child: Stack(children: [
      Center(child: Transform.scale(scale: zoom, child: RepaintBoundary(key: repaintKey, child: Container(
        width: side, height: side, clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
        child: Stack(children: [
          if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          ...visible.reversed.map((layer) => _CanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, onTap: () => onSelect(layer.id), onMove: (delta) => onMove(layer.id, delta, side), onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta), onRotate: (delta) => onRotate(layer.id, delta))),
          if (verticalGuideX != null || horizontalGuideY != null)
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
        ]),
      )))),
      Positioned(left: 12, bottom: 8, child: Text('1080 × 1080 px  •  ' + (zoom * 100).round().toString() + '%',
        style: const TextStyle(color: Colors.white54, fontSize: 11))),
    ]));
  });
}

class _CanvasLayer extends StatelessWidget {
  const _CanvasLayer({required this.layer, required this.selected, required this.canvasSide, required this.onTap, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final VoidCallback onTap;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final ValueChanged<double> onResize;
  final ValueChanged<double> onRotate;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (layer.kind == LayerKind.shape) {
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
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasSide,
      child: GestureDetector(onTap: onTap, onPanStart: (_) { onTap(); onMoveStart(); },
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
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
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
, caseSensitive: false), '')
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
      'Poppins': 'https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/Poppins%5Bwght%5D.ttf',
      'Montserrat': 'https://raw.githubusercontent.com/google/fonts/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf',
      'Oswald': 'https://raw.githubusercontent.com/google/fonts/main/ofl/oswald/Oswald%5Bwght%5D.ttf',
      'Lato': 'https://raw.githubusercontent.com/google/fonts/main/ofl/lato/Lato%5Bwght%5D.ttf',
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
    setState(() { selectedId = id; selectedIds..clear()..add(id); });
  }

  void toggleLayerSelection(int id) {
    setState(() {
      if (selectedIds.contains(id)) { if (selectedIds.length > 1) selectedIds.remove(id); }
      else { selectedIds.add(id); }
      selectedId = id;
    });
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
    });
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
    'canvas': {'width': 1080, 'height': 1080,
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
      });
    } catch (error) { toast('Could not import image: $error'); }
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
          elements.add('<g transform="$transform" opacity="$opacity"><text x="0" y="0" text-anchor="$anchor" font-family="${_xml(layer.fontFamily)}" font-size="${layer.fontSize}" font-weight="$weight" font-style="$italic" letter-spacing="${layer.letterSpacing}" fill="#${layer.color.value.toRadixString(16).substring(2)}">${_xml(layer.text)}</text></g>');
        } else if (layer.kind == LayerKind.image && layer.imageData != null) {
          elements.add('<g transform="$transform" opacity="$opacity"><image x="0" y="0" width="160" height="160" preserveAspectRatio="xMidYMid meet" href="data:image/png;base64,${layer.imageData}"/></g>');
        } else if (layer.kind == LayerKind.shape) {
          final fill = '#${layer.color.value.toRadixString(16).substring(2)}';
          final stroke = layer.shapeStrokeWidth > 0 ? '#${layer.shapeStrokeColor.value.toRadixString(16).substring(2)}' : 'none';
          String shape;
          switch (layer.shapeType) {
            case 'Circle': shape = '<circle cx="56" cy="56" r="51" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            case 'Triangle': shape = '<polygon points="56,4 108,108 4,108" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            case 'Star': shape = '<polygon points="56,2 69,39 108,40 77,64 88,105 56,81 24,105 35,64 4,40 43,39" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>'; break;
            default: shape = '<rect x="4" y="4" width="104" height="104" rx="4" fill="$fill" stroke="$stroke" stroke-width="${layer.shapeStrokeWidth}"/>';
          }
          elements.add('<g transform="$transform" opacity="$opacity">$shape</g>');
        }
      }
      final background = '<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#${canvasBackgroundColors.first.value.toRadixString(16).substring(2)}"/><stop offset="1" stop-color="#${canvasBackgroundColors.last.value.toRadixString(16).substring(2)}"/></linearGradient></defs><rect width="1080" height="1080" fill="url(#bg)"/>';
      final svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1080" height="1080" viewBox="0 0 1080 1080">$background${elements.join()}</svg>';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Export editable SVG', fileName: 'design_studio.svg',
        type: FileType.custom, allowedExtensions: ['svg'], bytes: utf8.encode(svg));
      if (path != null) toast('SVG exported successfully.');
    } catch (error) { toast('SVG export failed: $error'); }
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
        _SheetTitle('Create on canvas'),
        _MenuItem(Icons.title, 'Text layer', () { Navigator.pop(sheetContext); add(LayerKind.text); setState(() => activeTab = 1); }),
        _MenuItem(Icons.crop_square, 'Shape layer', () { Navigator.pop(sheetContext); setState(() => activeTab = 2); addShape('Rectangle'); }),
        _MenuItem(Icons.image_outlined, 'Import image', () { Navigator.pop(sheetContext); importImage(); setState(() => activeTab = 3); }),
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
    setState(() => activeTab = 1);
  }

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
    Widget heading(String title, String subtitle) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .4, color: Colors.white)),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: studioMuted)),
        ])),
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
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Add text', Icons.add, () { add(LayerKind.text); })),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Edit content, size and colour'),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextFormField(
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
              Padding(padding: const EdgeInsets.fromLTRB(16, 7, 16, 0), child: Row(children: [
                const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(
                  min: 12, max: 100, divisions: 44, value: layer.fontSize.clamp(12, 100).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.fontSize = value),
                )),
                SizedBox(width: 34, child: Text(layer.fontSize.round().toString(), style: const TextStyle(fontSize: 11, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 6), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () { _recordHistory(); _updateToolPanel(() => layer.bold = !layer.bold); }),
                actionChip(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () { _recordHistory(); _updateToolPanel(() => layer.italic = !layer.italic); }),
                actionChip('Align left', Icons.format_align_left, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.left); }),
                actionChip('Center', Icons.format_align_center, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.center); }),
                actionChip('Align right', Icons.format_align_right, () { _recordHistory(); _updateToolPanel(() => layer.textAlign = TextAlign.right); }),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Row(children: [
                const Text('TRACKING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: -2, max: 8, divisions: 20, value: layer.letterSpacing.clamp(-2, 8).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.letterSpacing = value))),
                SizedBox(width: 32, child: Text(layer.letterSpacing.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip(layer.gradientEnabled ? 'Gradient on' : 'Gradient fill', Icons.gradient, () { _recordHistory(); _updateToolPanel(() => layer.gradientEnabled = !layer.gradientEnabled); }),
                actionChip(layer.backgroundEnabled ? 'Background on' : 'Text background', Icons.format_color_fill, () { _recordHistory(); _updateToolPanel(() => layer.backgroundEnabled = !layer.backgroundEnabled); }),
                actionChip(layer.shadowEnabled ? 'Shadow on' : 'Shadow', Icons.blur_on, () { _recordHistory(); _updateToolPanel(() => layer.shadowEnabled = !layer.shadowEnabled); }),
                actionChip(layer.outlineWidth > 0 ? 'Outline on' : 'Outline', Icons.border_color, () { _recordHistory(); _updateToolPanel(() => layer.outlineWidth = layer.outlineWidth > 0 ? 0 : 2); }),
                actionChip(layer.uppercase ? 'lowercase' : 'UPPERCASE', Icons.text_fields, () { _recordHistory(); _updateToolPanel(() => layer.uppercase = !layer.uppercase); }),
              ])),
              if (layer.gradientEnabled) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT START', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientStart, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientStart = color); })),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Text('GRADIENT END', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.gradientEnd, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.gradientEnd = color); })),
              ],
              if (layer.backgroundEnabled) ...[
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(active: layer.textBackgroundColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.textBackgroundColor = color); })),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                  const Text('PADDING', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                  Expanded(child: Slider(min: 0, max: 24, divisions: 12, value: layer.backgroundPadding.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundPadding = v))),
                  SizedBox(width: 28, child: Text(layer.backgroundPadding.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
                ])),
              ],
              if (layer.shadowEnabled) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('SHADOW', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 24, divisions: 24, value: layer.shadowBlur.clamp(0, 24).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.shadowBlur = v))),
                SizedBox(width: 28, child: Text(layer.shadowBlur.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('STROKE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 1, max: 8, divisions: 14, value: layer.outlineWidth.clamp(1, 8).toDouble(), onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineWidth = v))),
                SizedBox(width: 28, child: Text(layer.outlineWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              if (layer.outlineWidth > 0)
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: swatches(
                  active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.outlineColor = color); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.opacity.clamp(0, 1).toDouble(),
                  onChanged: (value) => _updateToolPanel(() => layer.opacity = value))),
                SizedBox(width: 34, child: Text('${(layer.opacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 5), child: Wrap(spacing: 7, runSpacing: 6, children: [
                actionChip('Import font', Icons.upload_file, importFont),
                actionChip('Download fonts', Icons.download, showFontLibrary),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [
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
            children: ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon'].map((name) => Padding(
              padding: const EdgeInsets.only(right: 9),
              child: actionChip(name, name == 'Circle' ? Icons.circle_outlined : name == 'Triangle' ? Icons.change_history : name == 'Star' ? Icons.star_outline : name == 'Polygon' ? Icons.hexagon_outlined : Icons.crop_square, () => addShape(name)),
            )).toList(),
          )),
          if (layer != null && layer.kind == LayerKind.shape) ...[
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
              active: layer.color, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.color = color); })),
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Wrap(spacing: 7, children: [
              actionChip(layer.shapeStrokeWidth > 0 ? 'Remove outline' : 'Add outline', Icons.border_outer,
                () { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3); }),
            ])),
            if (layer.shapeStrokeWidth > 0)
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
                active: layer.shapeStrokeColor, onPick: (color) { _recordHistory(); _updateToolPanel(() => layer.shapeStrokeColor = color); })),
          ],
        ]);
        break;
      case 3:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('IMAGE WORKSPACE', 'Import and position images on your canvas'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, runSpacing: 7, children: [
            actionChip('Import image', Icons.add_photo_alternate_outlined, importImage),
            if (layer != null && layer.kind == LayerKind.image) ...[
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
              actionChip('Scale +', Icons.zoom_in, () => transformSelected(scaleFactor: 1.12)),
              actionChip('Scale −', Icons.zoom_out, () => transformSelected(scaleFactor: .89)),
              actionChip('Flip horizontal', Icons.flip, () { _recordHistory(); _updateToolPanel(() => layer.flipHorizontal = !layer.flipHorizontal); }),
            ],
          ])),
          if (layer != null && layer.kind == LayerKind.image) ...[
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 2), child: const Text('IMAGE LOOKS', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
              for (final filter in ['Original', 'Mono', 'Warm', 'Cool', 'Vintage', 'Invert'])
                actionChip(filter, Icons.filter_vintage, () { _recordHistory(); _updateToolPanel(() => layer.imageFilter = filter); }),
            ])),
            ...[
              ('BRIGHTNESS', layer.brightness, -1.0, 1.0, (double v) => layer.brightness = v),
              ('CONTRAST', layer.contrast, -1.0, 1.0, (double v) => layer.contrast = v),
              ('SATURATION', layer.saturation, -1.0, 1.0, (double v) => layer.saturation = v),
              ('BLUR', layer.blur, 0.0, 12.0, (double v) => layer.blur = v),
            ].map((setting) => Padding(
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
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 2), child: Row(children: [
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
          Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
            actionChip('Select multiple', Icons.library_add_check, () => toast('Long-press layer cards to add or remove them from the selection.')),
            if (selectedIds.length > 1 && groupedIds.isEmpty) actionChip('Group selected', Icons.group_work, groupSelected),
            if (groupedIds.isNotEmpty) actionChip('Ungroup', Icons.workspaces_outline, ungroupSelected),
            if (selectedIds.length > 1) actionChip('Delete selected', Icons.delete_outline, () { for (final id in selectedIds.toList()) { deleteLayer(id); } }),
          ])),
          if (layer != null) ...[
            heading('ALIGN & TRANSFORM', 'Position and resize the selected object'),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
              for (final item in [
                ('Left', Icons.align_horizontal_left), ('Center', Icons.align_horizontal_center), ('Right', Icons.align_horizontal_right),
                ('Top', Icons.vertical_align_top), ('Middle', Icons.vertical_align_center), ('Bottom', Icons.vertical_align_bottom),
              ]) actionChip(item.$1, item.$2, () => alignSelected(item.$1)),
            ])),
            Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 2), child: Row(children: [
              const Text('SIZE', style: TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted)),
              Expanded(child: Slider(min: .2, max: 4, divisions: 38, value: layer.scale.clamp(.2, 4).toDouble(),
                onChangeStart: (_) => _recordHistory(),
                onChanged: (value) => _updateToolPanel(() => layer.scale = value))),
              SizedBox(width: 38, child: Text('${(layer.scale * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
            ])),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, children: [
              actionChip('Rotate −15°', Icons.rotate_left, () => transformSelected(rotationDelta: -math.pi / 12)),
              actionChip('Rotate +15°', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12)),
            ])),
          ],
        ]);
        break;
      default:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('CANVAS & BACKGROUND', 'Choose a colour or gradient for your artboard'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
            actionChip('Ivory', Icons.circle, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)])),
            actionChip('Midnight', Icons.dark_mode, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF111827), const Color(0xFF273449)])),
            actionChip('Sunset', Icons.wb_twilight, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFFF8066), const Color(0xFFFFC857)])),
            actionChip('Ocean', Icons.water, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF123C69), const Color(0xFF2A9D8F)])),
            actionChip('Violet', Icons.gradient, () => _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF42275A), const Color(0xFF734B6D)])),
          ])),
          Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 0), child: Text('BACKGROUND COLOURS', style: const TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
            active: canvasBackgroundColors.first,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [color, canvasBackgroundColors.last]))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
            active: canvasBackgroundColors.last,
            onPick: (color) => _updateToolPanel(() => canvasBackgroundColors = [canvasBackgroundColors.first, color]))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Export editable SVG', Icons.code, exportSvg)),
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

  void _openToolPanel(int index) {
    setState(() => activeTab = index);
    final titles = ['DESIGN & CANVAS', 'TEXT TOOLS', 'SHAPE TOOLS', 'IMAGE TOOLS', 'LAYERS & POSITION'];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) {
        _toolPanelSetState = setSheetState;
        return DraggableScrollableSheet(
        expand: false,
        initialChildSize: .58,
        minChildSize: .32,
        maxChildSize: .9,
        builder: (context, scrollController) => Column(children: [
          const SizedBox(height: 10),
          Container(width: 38, height: 4, decoration: BoxDecoration(
            color: Colors.white30, borderRadius: BorderRadius.circular(8))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
            child: Row(children: [
              Expanded(child: Text(titles[index], style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800,
                letterSpacing: 1.1))),
              IconButton(
                tooltip: 'Close tools panel',
                onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close, color: Colors.white70),
              ),
            ]),
          ),
          const Divider(height: 1, color: Color(0xFF353B48)),
          Expanded(child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.only(bottom: 24),
            child: _buildToolPanel(),
          )),
        ]),
        );
      }),
    ).whenComplete(() => _toolPanelSetState = null);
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
        onMore: () => showOptions('More tools', ['Open projects', 'Export project file', 'Export SVG', 'Rotate left', 'Rotate right', 'Scale up', 'Scale down', 'Canvas size', 'Export settings', 'Preferences']),
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        onZoom: () => setState(() => zoom = zoom >= 1.5 ? .75 : zoom + .25),
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: editText, onShape: () => add(LayerKind.shape))),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, onSelect: (id) { selectLayer(id); final item = layers.firstWhere((entry) => entry.id == id); setState(() => activeTab = item.kind == LayerKind.text ? 1 : item.kind == LayerKind.shape ? 2 : 3); }, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: selectLayer)),
          ])
        : _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: selectedId, zoom: zoom, grid: grid, backgroundColors: canvasBackgroundColors, onSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer)),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onMore, required this.onUndo, required this.onDelete, required this.onZoom,
    required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onMore, onUndo, onZoom, onGrid, onLayers;
  final VoidCallback? onDelete;

  double get compactWidth => 36;

  Widget _toolButton({required String tooltip, required IconData icon, required VoidCallback onPressed}) =>
    IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: BoxConstraints.tightFor(width: compactWidth, height: 42),
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white70, size: 19),
    );

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 390;
    return Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: const BoxDecoration(
      color: Color(0xFF111318),
      border: Border(bottom: BorderSide(color: Color(0xFF282D37), width: 1)),
    ),
    child: Row(children: [
      Container(
        width: 30, height: 30,
        decoration: BoxDecoration(color: studioBlue, borderRadius: BorderRadius.circular(9)),
        child: const Icon(Icons.auto_awesome, color: Color(0xFF111318), size: 17),
      ),
      const SizedBox(width: 9),
      Expanded(child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STUDIO', style: TextStyle(fontSize: 12, letterSpacing: 1.8,
            color: Colors.white, fontWeight: FontWeight.w900, height: 1.1)),
          if (!compact) ...[
            const SizedBox(height: 2),
            const Text('CREATIVE WORKSPACE', style: TextStyle(fontSize: 8,
              letterSpacing: 1.1, color: studioMuted, fontWeight: FontWeight.w600)),
          ],
        ],
      )),
      _toolButton(tooltip: 'Undo', icon: Icons.undo_rounded, onPressed: onUndo),
      IconButton(
        tooltip: 'Delete selected object',
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 42),
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF8066), size: 19),
      ),
      _toolButton(tooltip: 'Add object', icon: Icons.add_rounded, onPressed: onAdd),
      _toolButton(tooltip: 'Save project', icon: Icons.save_outlined, onPressed: onSave),
      const SizedBox(width: 3),
      SizedBox(height: 36, child: FilledButton.icon(
        onPressed: onShare,
        style: FilledButton.styleFrom(
          backgroundColor: studioBlue,
          foregroundColor: const Color(0xFF111318),
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.file_download_outlined, size: 16),
        label: compact ? const SizedBox.shrink() : const Text('Export', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
      )),
      _toolButton(tooltip: 'More tools', icon: Icons.more_horiz_rounded, onPressed: onMore),
    ]),
  );
  }
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.grid, required this.backgroundColors, required this.onSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool grid;
  final List<Color> backgroundColors;
  final ValueChanged<int> onSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final double? verticalGuideX;
  final double? horizontalGuideY;
  final void Function(int, double) onResize;
  final void Function(int, double) onRotate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final side = (constraints.maxWidth - 36).clamp(120.0, constraints.maxHeight - 56);
    final visible = layers.where((item) => item.visible).toList();
    return Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF171A21), Color(0xFF111318)])), child: Stack(children: [
      Center(child: Transform.scale(scale: zoom, child: RepaintBoundary(key: repaintKey, child: Container(
        width: side, height: side, clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
        child: Stack(children: [
          if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          ...visible.reversed.map((layer) => _CanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, onTap: () => onSelect(layer.id), onMove: (delta) => onMove(layer.id, delta, side), onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta), onRotate: (delta) => onRotate(layer.id, delta))),
          if (verticalGuideX != null || horizontalGuideY != null)
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
        ]),
      )))),
      Positioned(left: 12, bottom: 8, child: Text('1080 × 1080 px  •  ' + (zoom * 100).round().toString() + '%',
        style: const TextStyle(color: Colors.white54, fontSize: 11))),
    ]));
  });
}

class _CanvasLayer extends StatelessWidget {
  const _CanvasLayer({required this.layer, required this.selected, required this.canvasSide, required this.onTap, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final VoidCallback onTap;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final ValueChanged<double> onResize;
  final ValueChanged<double> onRotate;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (layer.kind == LayerKind.shape) {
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
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasSide,
      child: GestureDetector(onTap: onTap, onPanStart: (_) { onTap(); onMoveStart(); },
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
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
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
