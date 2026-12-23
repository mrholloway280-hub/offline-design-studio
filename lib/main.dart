import 'dart:async';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'lumina_auth.dart';
import 'lumina_onboarding.dart';
import 'bezier_engine.dart';
import 'gradient_model.dart';
import 'gradient_editor.dart';
import 'intelligent_trace_engine.dart';
import 'creative_intelligence.dart';
import 'creative_intelligence_engines.dart';
import 'harmony_ads/harmony_ads_banner.dart';

import 'package:file_picker/file_picker.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' as fw;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'font_directory_stub.dart'
    if (dart.library.io) 'font_directory_io.dart'
    if (dart.library.html) 'font_directory_web.dart' as font_directory;

Future<Box<String>>? _fontAssetsBoxFuture;

Future<Box<String>> _openFontAssetsBox() {
  return _fontAssetsBoxFuture ??= () async {
    await Hive.initFlutter();
    return Hive.openBox<String>('veltrix_font_assets');
  }();
}

/// Converts pointer movement from screen pixels into the canvas' normalized
/// coordinate system. X and Y must use their own canvas dimensions because
/// the artboard may not be square.
Offset canvasDragDeltaToNormalized(Offset delta, double canvasWidth, double canvasHeight) {
  if (canvasWidth <= 0 || canvasHeight <= 0) return Offset.zero;
  return Offset(delta.dx / canvasWidth, delta.dy / canvasHeight);
}

/// Converts a pointer movement measured in global screen pixels back into
/// the unscaled artboard coordinate space. Measuring in global coordinates
/// avoids shrinking/rotating the drag delta by the selected object's own
/// scale or rotation transform.
Offset globalDragDeltaToCanvas(Offset globalDelta, double canvasZoom) {
  if (canvasZoom <= 0) return Offset.zero;
  return globalDelta / canvasZoom;
}

const _luminaSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://dtsmfhyupobhhjmptwdv.supabase.co',
);
const _luminaSupabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_PlVrkgKZQ2trmJYLezFD2A_r_3QIDwI',
);
bool _luminaSupabaseReady = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(
      url: _luminaSupabaseUrl,
      publishableKey: _luminaSupabasePublishableKey,
    );
    _luminaSupabaseReady = true;
  } catch (error) {
    debugPrint('LUMINA PIXEL account service unavailable; offline editor remains enabled: $error');
  }
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF101012),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF101012),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DesignStudioApp());
}

// Official VELTRIX STUDIO identity: Quantum Opal, Quantum collection Gradient 27.
const studioBlue = Color(0xFFE34B55);
const studioAccent = Color(0xFFD13A49);
const studioSurface = Color(0xFF55121D);
const studioBorder = Color(0xFF38272A);
const studioDark = Color(0xFF101012);
const studioPanel = Color(0xFF191719);
const studioMuted = Color(0xFFD8DDF0);
const studioGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFFE34B55), Color(0xFFA51C2B), Color(0xFF7A1420), Color(0xFFD13A49)],
  stops: [0, .34, .68, 1],
);

/// Encodes Flutter ARGB colours as SVG/CSS RRGGBBAA hex so alpha survives export.
String svgColorHex(Color color) {
  String channel(int value) => value.toRadixString(16).padLeft(2, '0');
  return '${channel(color.red)}${channel(color.green)}${channel(color.blue)}${channel(color.alpha)}';
}


// Keep expensive raster and serialization work off the UI isolate on native
// platforms. Flutter's compute() uses a worker isolate on Android/iOS/desktop.
Uint8List _decodeBase64Image(String value) => base64Decode(value);
String _encodeBase64Image(Uint8List bytes) => base64Encode(bytes);

Map<String, int> _readImageDimensions(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported or damaged image.');
  return {'width': decoded.width, 'height': decoded.height};
}

Uint8List _cropImageToPng(Map<String, Object?> payload) {
  final bytes = payload['bytes'] as Uint8List;
  final source = img.decodeImage(bytes);
  if (source == null) throw const FormatException('Unsupported or damaged image.');
  final left = (payload['left'] as int).clamp(0, source.width - 1).toInt();
  final top = (payload['top'] as int).clamp(0, source.height - 1).toInt();
  final right = (payload['right'] as int).clamp(left + 1, source.width).toInt();
  final bottom = (payload['bottom'] as int).clamp(top + 1, source.height).toInt();
  final cropped = img.copyCrop(source, x: left, y: top,
    width: right - left, height: bottom - top);
  return Uint8List.fromList(img.encodePng(cropped));
}

Uint8List _encodeJpegInWorker(Uint8List pngBytes) {
  final decoded = img.decodeImage(pngBytes);
  if (decoded == null) throw const FormatException('Could not decode the exported image.');
  return Uint8List.fromList(img.encodeJpg(decoded, quality: 92));
}

Uint8List _eraseImageStrokeInWorker(Map<String, Object?> payload) {
  final decoded = img.decodeImage(payload['bytes'] as Uint8List);
  if (decoded == null) throw const FormatException('Could not decode the image for erasing.');
  final points = (payload['points'] as List).map((v) => (v as List).cast<num>()).toList();
  final canvasWidth = (payload['canvasWidth'] as num).toDouble();
  final brushSize = (payload['brushSize'] as num).toDouble();
  final hardness = (payload['hardness'] as num).toDouble().clamp(0.0, 1.0);
  final radius = (brushSize / canvasWidth * decoded.width / 2).clamp(1.0, decoded.width.toDouble());
  final radiusSquared = radius * radius;
  void eraseAt(double nx, double ny) {
    final cx = (nx * decoded.width).round().clamp(0, decoded.width - 1).toInt();
    final cy = (ny * decoded.height).round().clamp(0, decoded.height - 1).toInt();
    final r = radius.ceil();
    for (var y = (cy-r).clamp(0, decoded.height-1).toInt(); y <= (cy+r).clamp(0, decoded.height-1).toInt(); y++) {
      final dy = y-cy;
      for (var x = (cx-r).clamp(0, decoded.width-1).toInt(); x <= (cx+r).clamp(0, decoded.width-1).toInt(); x++) {
        final dx = x-cx;
        final d2 = (dx*dx+dy*dy).toDouble();
        if (d2 > radiusSquared) continue;
        final edge = (1-math.sqrt(d2)/radius).clamp(0.0,1.0);
        final pixel = decoded.getPixel(x,y);
        decoded.setPixelRgba(x,y,pixel.r.toInt(),pixel.g.toInt(),pixel.b.toInt(),
          (pixel.a*(1-edge*hardness)).round());
      }
    }
  }
  if (points.isNotEmpty) {
    var previous=points.first;
    eraseAt(previous[0].toDouble(),previous[1].toDouble());
    for (final point in points.skip(1)) {
      final dx=(point[0]-previous[0]).toDouble(), dy=(point[1]-previous[1]).toDouble();
      final distance=math.sqrt(dx*dx*decoded.width*decoded.width+dy*dy*decoded.height*decoded.height);
      final steps=math.max(1,(distance/math.max(1.0,radius*.45)).ceil());
      for(var i=1;i<=steps;i++){final t=i/steps;eraseAt(
        (previous[0]+(point[0]-previous[0])*t).toDouble(),
        (previous[1]+(point[1]-previous[1])*t).toDouble());}
      previous=point;
    }
  }
  return Uint8List.fromList(img.encodePng(decoded));
}




class DesignStudioApp extends StatelessWidget {
  const DesignStudioApp({super.key, this.startInEditor = false});
  final bool startInEditor;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: luminaThemeMode,
    builder: (context, mode, _) => MaterialApp(
    title: 'LUMINA PIXEL — Create Without Limits.',
    debugShowCheckedModeBanner: false,
    themeMode: mode,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF7F5F4),
      cardColor: Colors.white,
      dividerColor: const Color(0xFFE5DFE0),
      colorScheme: ColorScheme.fromSeed(seedColor: studioBlue, brightness: Brightness.light).copyWith(
        primary: studioBlue, secondary: studioAccent, surface: Colors.white, outline: const Color(0xFFE5DFE0)),
    ),
    darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: studioDark,
      cardColor: studioPanel,
      dividerColor: studioBorder,
      colorScheme: ColorScheme.fromSeed(seedColor: studioBlue, brightness: Brightness.dark).copyWith(
        primary: studioBlue, onPrimary: studioDark, secondary: studioAccent,
        onSecondary: studioDark, surface: studioPanel, outline: studioBorder),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: studioBlue, foregroundColor: studioDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
      chipTheme: ChipThemeData(
        backgroundColor: studioSurface, selectedColor: studioBlue.withValues(alpha: .24),
        side: const BorderSide(color: studioBorder), labelStyle: const TextStyle(color: Color(0xFFF4F1EA))),
    ),
    home: _luminaSupabaseReady
        ? LuminaAuthGate(child: StudioHomePage(startInEditor: startInEditor))
        : StudioHomePage(startInEditor: startInEditor),
  ));
}

BlendMode _layerBlendMode(String name) => switch (name) {
  'Multiply' => BlendMode.multiply, 'Screen' => BlendMode.screen,
  'Overlay' => BlendMode.overlay, 'Darken' => BlendMode.darken,
  'Lighten' => BlendMode.lighten, 'Color Dodge' => BlendMode.colorDodge,
  'Color Burn' => BlendMode.colorBurn, 'Hard Light' => BlendMode.hardLight,
  'Soft Light' => BlendMode.softLight, 'Difference' => BlendMode.difference,
  'Exclusion' => BlendMode.exclusion, 'Hue' => BlendMode.hue,
  'Saturation' => BlendMode.saturation, 'Color' => BlendMode.color,
  'Luminosity' => BlendMode.luminosity, _ => BlendMode.dst,
};

enum LayerKind { text, shape, image, bezier }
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
  Color outlineColor = const Color(0xFF111113);
  bool outlineGradientEnabled = false;
  Color outlineGradientStart = const Color(0xFFFFB347);
  Color outlineGradientEnd = const Color(0xFFFF4D8D);
  bool shadowEnabled = false;
  Color shadowColor = const Color(0xFF111113);
  bool shadowGradientEnabled = false;
  Color shadowGradientStart = const Color(0xFFFFB347);
  Color shadowGradientEnd = const Color(0xFFFF4D8D);
  double shadowBlur = 6;
  double shadowOpacity = .6;
  double outlineOpacity = 1;
  double backgroundStrokeWidth = 0;
  Color backgroundStrokeColor = const Color(0xFF111113);
  bool backgroundStrokeGradientEnabled = false;
  Color backgroundStrokeGradientStart = const Color(0xFFFFB347);
  Color backgroundStrokeGradientEnd = const Color(0xFFFF4D8D);
  double backgroundStrokeOpacity = 1;
  bool gradientEnabled = false;
  Color gradientStart = const Color(0xFFFFB347);
  Color gradientEnd = const Color(0xFFFF4D8D);
  StudioGradientConfig? gradientConfig;
  bool backgroundEnabled = false;
  Color textBackgroundColor = const Color(0xFF302044);
  double backgroundPadding = 8;
  double backgroundRadius = 8;
  bool uppercase = false;
  bool visible = true;
  bool locked = false;
  String? imageData;
  String shapeType = 'Rectangle';
  double shapeRadius = 0;
  List<Offset> bezierPoints = [];
  List<List<Offset>> bezierSubpaths = [];
  List<BezierNode> bezierNodes = [];
  bool bezierClosed = false;
  bool bezierAutoRefine = true;
  bool bezierShowNodes = true;
  bool bezierNeedsApproval = false;
  int? bezierReferenceLayerId;
  double bezierStrokeWidth = 5;
  double bezierEdgeSmooth = 25;
  double shapeStrokeWidth = 0;
  Color shapeStrokeColor = const Color(0xFF111113);
  bool shapeGradientEnabled = false;
  double gradientStartOpacity = 1;
  double gradientEndOpacity = 0;
  String shapeBlendMode = 'Normal';
  String blendModeName = 'Normal';
  Color blendColor = const Color(0xFFFFFFFF);
  String imageFilter = 'Original';
  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  double blur = 0;
  bool flipHorizontal = false;
  double rotation = 0;
  double scale = 1;
  // Independent horizontal stretch controlled by the right-middle node.
  double widthScale = 1;
  List<Map<String, dynamic>> eraseStrokes = [];
  // Stable render key used by the text rotation handle to measure the layer centre.
  final GlobalKey selectionBoundsKey = GlobalKey();

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'kind': kind.name, 'text': text,
    'x': x, 'y': y, 'fontSize': fontSize, 'color': color.value,
    'bold': bold, 'italic': italic, 'fontFamily': fontFamily,
    'letterSpacing': letterSpacing, 'textAlign': textAlign.name,
    'opacity': opacity, 'outlineWidth': outlineWidth, 'outlineColor': outlineColor.value,
    'outlineGradientEnabled': outlineGradientEnabled, 'outlineGradientStart': outlineGradientStart.value, 'outlineGradientEnd': outlineGradientEnd.value,
    'shadowEnabled': shadowEnabled, 'shadowColor': shadowColor.value, 'shadowGradientEnabled': shadowGradientEnabled,
    'shadowGradientStart': shadowGradientStart.value, 'shadowGradientEnd': shadowGradientEnd.value, 'shadowBlur': shadowBlur,
    'shadowOpacity': shadowOpacity, 'outlineOpacity': outlineOpacity,
    'backgroundStrokeWidth': backgroundStrokeWidth,
    'backgroundStrokeColor': backgroundStrokeColor.value,
    'backgroundStrokeGradientEnabled': backgroundStrokeGradientEnabled,
    'backgroundStrokeGradientStart': backgroundStrokeGradientStart.value,
    'backgroundStrokeGradientEnd': backgroundStrokeGradientEnd.value,
    'backgroundStrokeOpacity': backgroundStrokeOpacity,
    'gradientEnabled': gradientEnabled, 'gradientStart': gradientStart.value, 'gradientEnd': gradientEnd.value,
    'gradientConfig': gradientConfig?.toJson(),
    'backgroundEnabled': backgroundEnabled, 'textBackgroundColor': textBackgroundColor.value,
    'backgroundPadding': backgroundPadding, 'backgroundRadius': backgroundRadius, 'uppercase': uppercase,
    'visible': visible, 'locked': locked, 'imageData': imageData, 'shapeType': shapeType, 'shapeRadius': shapeRadius,
    'bezierPoints': bezierPoints.map((point) => {'x': point.dx, 'y': point.dy}).toList(),
    'bezierSubpaths': bezierSubpaths.map((path) => path.map((point) => {'x': point.dx, 'y': point.dy}).toList()).toList(),
    'bezierNodes': bezierNodes.map((node) => node.toJson()).toList(),
    'bezierClosed': bezierClosed, 'bezierAutoRefine': bezierAutoRefine,
    'bezierShowNodes': bezierShowNodes, 'bezierNeedsApproval': bezierNeedsApproval,
    'bezierReferenceLayerId': bezierReferenceLayerId,
    'bezierStrokeWidth': bezierStrokeWidth, 'bezierEdgeSmooth': bezierEdgeSmooth,
    'shapeStrokeWidth': shapeStrokeWidth, 'shapeStrokeColor': shapeStrokeColor.value,
    'shapeGradientEnabled': shapeGradientEnabled,
    'gradientStartOpacity': gradientStartOpacity, 'gradientEndOpacity': gradientEndOpacity,
    'shapeBlendMode': shapeBlendMode,
    'blendModeName': blendModeName, 'blendColor': blendColor.value,
    'imageFilter': imageFilter, 'brightness': brightness, 'contrast': contrast,
    'saturation': saturation, 'blur': blur, 'flipHorizontal': flipHorizontal,
    'rotation': rotation, 'scale': scale, 'widthScale': widthScale,
    'eraseStrokes': eraseStrokes,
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
      ..shapeRadius = (json['shapeRadius'] as num?)?.toDouble() ?? 0
     ..bezierPoints = ((json['bezierPoints'] as List?) ?? []).map((point) {
       final data = Map<String, dynamic>.from(point as Map);
       return Offset((data['x'] as num).toDouble(), (data['y'] as num).toDouble());
     }).toList()
     ..bezierSubpaths = ((json['bezierSubpaths'] as List?) ?? []).map((path) => (path as List).map((point) {
       final data = Map<String, dynamic>.from(point as Map);
       return Offset((data['x'] as num).toDouble(), (data['y'] as num).toDouble());
     }).toList()).toList()
     ..bezierNodes = ((json['bezierNodes'] as List?) ?? []).map((node) => BezierNode.fromJson(Map<String, dynamic>.from(node as Map))).toList()
     ..bezierClosed = json['bezierClosed'] as bool? ?? false
      ..bezierAutoRefine = json['bezierAutoRefine'] as bool? ?? true
     ..bezierShowNodes = json['bezierShowNodes'] as bool? ?? true
     ..bezierNeedsApproval = json['bezierNeedsApproval'] as bool? ?? false
     ..bezierReferenceLayerId = (json['bezierReferenceLayerId'] as num?)?.toInt()
     ..bezierStrokeWidth = (json['bezierStrokeWidth'] as num?)?.toDouble() ?? 5
     ..bezierEdgeSmooth = (json['bezierEdgeSmooth'] as num?)?.toDouble() ?? 25
     ..shapeStrokeWidth = (json['shapeStrokeWidth'] as num?)?.toDouble() ?? 0
     ..shapeStrokeColor = Color((json['shapeStrokeColor'] as num?)?.toInt() ?? 0xFF050414)
     ..shapeGradientEnabled = json['shapeGradientEnabled'] as bool? ?? false
     ..gradientStartOpacity = (json['gradientStartOpacity'] as num?)?.toDouble() ?? 1
     ..gradientEndOpacity = (json['gradientEndOpacity'] as num?)?.toDouble() ?? 0
     ..shapeBlendMode = json['shapeBlendMode'] as String? ?? 'Normal'
     ..blendModeName = json['blendModeName'] as String? ?? 'Normal'
     ..blendColor = Color((json['blendColor'] as num?)?.toInt() ?? 0xFFFFFFFF)
     ..imageFilter = json['imageFilter'] as String? ?? 'Original'
     ..brightness = (json['brightness'] as num?)?.toDouble() ?? 0
     ..contrast = (json['contrast'] as num?)?.toDouble() ?? 0
     ..saturation = (json['saturation'] as num?)?.toDouble() ?? 0
     ..blur = (json['blur'] as num?)?.toDouble() ?? 0
     ..flipHorizontal = json['flipHorizontal'] as bool? ?? false
     ..rotation = (json['rotation'] as num?)?.toDouble() ?? 0
     ..scale = (json['scale'] as num?)?.toDouble() ?? 1
      ..widthScale = (json['widthScale'] as num?)?.toDouble() ?? 1
     ..eraseStrokes = ((json['eraseStrokes'] as List?) ?? []).map((v) => Map<String, dynamic>.from(v as Map)).toList()
     ..bold = json['bold'] as bool? ?? true
     ..italic = json['italic'] as bool? ?? false
     ..fontFamily = json['fontFamily'] as String? ?? 'Roboto'
     ..letterSpacing = (json['letterSpacing'] as num?)?.toDouble() ?? 0
     ..textAlign = TextAlign.values.firstWhere((value) => value.name == (json['textAlign'] as String? ?? 'center'), orElse: () => TextAlign.center)
     ..opacity = (json['opacity'] as num?)?.toDouble() ?? 1
     ..outlineWidth = (json['outlineWidth'] as num?)?.toDouble() ?? 0
     ..outlineColor = Color((json['outlineColor'] as num?)?.toInt() ?? 0xFF050414)
     ..outlineGradientEnabled = json['outlineGradientEnabled'] as bool? ?? false
     ..outlineGradientStart = Color((json['outlineGradientStart'] as num?)?.toInt() ?? 0xFFFFB347)
     ..outlineGradientEnd = Color((json['outlineGradientEnd'] as num?)?.toInt() ?? 0xFFFF4D8D)
     ..shadowEnabled = json['shadowEnabled'] as bool? ?? false
     ..shadowColor = Color((json['shadowColor'] as num?)?.toInt() ?? 0xFF050414)
     ..shadowGradientEnabled = json['shadowGradientEnabled'] as bool? ?? false
     ..shadowGradientStart = Color((json['shadowGradientStart'] as num?)?.toInt() ?? 0xFFFFB347)
     ..shadowGradientEnd = Color((json['shadowGradientEnd'] as num?)?.toInt() ?? 0xFFFF4D8D)
     ..shadowBlur = (json['shadowBlur'] as num?)?.toDouble() ?? 6
     ..shadowOpacity = (json['shadowOpacity'] as num?)?.toDouble() ?? .6
     ..outlineOpacity = (json['outlineOpacity'] as num?)?.toDouble() ?? 1
     ..backgroundStrokeWidth = (json['backgroundStrokeWidth'] as num?)?.toDouble() ?? 0
     ..backgroundStrokeColor = Color((json['backgroundStrokeColor'] as num?)?.toInt() ?? 0xFF050414)
     ..backgroundStrokeGradientEnabled = json['backgroundStrokeGradientEnabled'] as bool? ?? false
     ..backgroundStrokeGradientStart = Color((json['backgroundStrokeGradientStart'] as num?)?.toInt() ?? 0xFFFFB347)
     ..backgroundStrokeGradientEnd = Color((json['backgroundStrokeGradientEnd'] as num?)?.toInt() ?? 0xFFFF4D8D)
     ..backgroundStrokeOpacity = (json['backgroundStrokeOpacity'] as num?)?.toDouble() ?? 1
     ..gradientEnabled = json['gradientEnabled'] as bool? ?? false
     ..gradientStart = Color((json['gradientStart'] as num?)?.toInt() ?? 0xFFFFB347)
     ..gradientEnd = Color((json['gradientEnd'] as num?)?.toInt() ?? 0xFFFF4D8D)
     ..gradientConfig = json['gradientConfig'] is Map ? StudioGradientConfig.fromJson(Map<String, dynamic>.from(json['gradientConfig'] as Map)) : null
     ..backgroundEnabled = json['backgroundEnabled'] as bool? ?? false
     ..textBackgroundColor = Color((json['textBackgroundColor'] as num?)?.toInt() ?? 0xFF252A35)
     ..backgroundPadding = (json['backgroundPadding'] as num?)?.toDouble() ?? 8
     ..backgroundRadius = (json['backgroundRadius'] as num?)?.toDouble() ?? 8
     ..uppercase = json['uppercase'] as bool? ?? false;
  }
}

class _EditorHistorySnapshot {
  _EditorHistorySnapshot({required this.layers, required this.groupedIds, required this.canvasWidth, required this.canvasHeight, required this.backgroundColors, required this.backgroundImageData, required this.preset});
  final List<DesignLayer> layers;
  final Set<int> groupedIds;
  final int canvasWidth;
  final int canvasHeight;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
  final String preset;
}
class _NamedDesignCheckpoint {
  _NamedDesignCheckpoint({required this.name, required this.createdAt, required this.snapshot});
  final String name;
  final DateTime createdAt;
  final _EditorHistorySnapshot snapshot;
}

class StudioHomePage extends StatefulWidget {
  const StudioHomePage({super.key, this.startInEditor = false});
  final bool startInEditor;
  @override
  State<StudioHomePage> createState() => _StudioHomePageState();
}

class _StudioHomePageState extends fw.State<StudioHomePage> {
  bool _showWelcome = true;
  Timer? _welcomeTimer;
  final List<DesignLayer> layers = [
    DesignLayer(1, 'Headline', LayerKind.text, text: 'YOUR DESIGN\nSTARTS HERE', x: .5, y: .5, fontSize: 18)..widthScale = .65,
  ];
  int selectedId = 1;
  final Set<int> selectedIds = {1};
  final Set<int> groupedIds = {};
  int nextId = 2;
  final List<_EditorHistorySnapshot> undoStack = [];
  final List<_EditorHistorySnapshot> redoStack = [];
  final List<_NamedDesignCheckpoint> _designCheckpoints = [];
  final GlobalKey canvasKey = GlobalKey();
  String projectTitle = 'Untitled design';
  int activeTab = 1;
  int _textInspectorTab = 0;
  bool _focusMode = false;
  bool _mobileRailHidden = false;
  String _measurementUnit = 'px';
  // Retained for the existing Orbit navigation state.
  // ignore: unused_field
  bool _orbitHidden = false;

  @override
  void initState() {
    super.initState();
    // Open the editor immediately; the introductory welcome screen is removed
    // from the startup flow so users land directly in the design workspace.
    _showWelcome = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startDeferredStartupTasks();
    });
  }

  void _startDeferredStartupTasks() {
    if (!mounted) return;
    // Both operations handle their own failures and are intentionally kept
    // off the first-frame path.
    _initializeFonts();
    unawaited(_restoreFocusMode());
  }

  Future<void> _restoreFocusMode() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _focusMode = preferences.getBool('veltrix_focus_mode') ?? false);
      await _loadLuminaWorkspaceDefaults();
    } catch (_) {
      // Focus mode remains available for this editor session if persistence is unavailable.
    }
  }

  Future<void> _loadLuminaWorkspaceDefaults() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final profile = await Supabase.instance.client.from('lumina_profiles')
        .select('default_canvas_width,default_canvas_height,workspace_layout,measurement_unit')
        .eq('user_id', user.id).maybeSingle();
      if (!mounted || profile == null) return;
      final width = (profile['default_canvas_width'] as num?)?.toInt() ?? 1080;
      final height = (profile['default_canvas_height'] as num?)?.toInt() ?? 1440;
      final layout = profile['workspace_layout']?.toString() ?? 'standard';
      final unit = profile['measurement_unit']?.toString() ?? 'px';
      setState(() {
        _measurementUnit = const ['px', 'in', 'cm', 'mm'].contains(unit) ? unit : 'px';
        canvasWidth = width.clamp(16, 12000).toInt();
        canvasHeight = height.clamp(16, 12000).toInt();
        draftCanvasWidth = canvasWidth;
        draftCanvasHeight = canvasHeight;
        canvasWidthController.text = _formatWorkspaceDimension(canvasWidth);
        canvasHeightController.text = _formatWorkspaceDimension(canvasHeight);
        if (layout == 'focused') _focusMode = true;
        if (layout == 'compact') _mobileRailHidden = true;
      });
    } catch (_) {
      // Workspace defaults are optional and must not block editor startup.
    }
  }

  double _pixelsPerWorkspaceUnit() => switch (_measurementUnit) {
    'in' => 96.0,
    'cm' => 96.0 / 2.54,
    'mm' => 96.0 / 25.4,
    _ => 1.0,
  };

  String _formatWorkspaceDimension(int pixels) {
    final value = pixels / _pixelsPerWorkspaceUnit();
    if (_measurementUnit == 'px') return pixels.toString();
    return value.toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\\.$'), '');
  }

  int _workspaceDimensionToPixels(String raw) {
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value <= 0) return 0;
    return (value * _pixelsPerWorkspaceUnit()).round().clamp(1, 12000).toInt();
  }

  Future<void> _toggleFocusMode() async {
    final next = !_focusMode;
    setState(() => _focusMode = next);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('veltrix_focus_mode', next);
    } catch (_) {
      // A storage failure must never interrupt the editor interaction.
    }
  }

  void _startNewProject() {
    // Enter a clean editor workspace. Adding an object is an explicit action
    // from the NEW toolbar control, not an automatic modal on project launch.
    setState(() => _showWelcome = false);
  }

  void _openWelcomeProjects() {
    setState(() => _showWelcome = false);
    openProject();
  }

  Widget _buildWelcomeScreen(BuildContext context, double availableWidth) {
    final wide = availableWidth >= 700;
    return Scaffold(
      backgroundColor: const Color(0xFF101012),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 520 : 620),
        child: LayoutBuilder(builder: (context, bounds) {
          final compact = bounds.maxHeight < 680;
          final markHeight = (bounds.maxHeight * (compact ? .27 : .34)).clamp(180.0, 310.0);
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 22, vertical: compact ? 8 : 18),
            child: Column(children: [
              const Spacer(flex: 2),
              FittedBox(fit: BoxFit.scaleDown, child: RichText(text: const TextSpan(children: [
                TextSpan(text: 'VELTRIX STUDIO', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 4)),
              ]))),
              const SizedBox(height: 18),
              const Text('C R E A T E   W I T H O U T   L I M I T S', textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFD8DDF0), fontSize: 12, letterSpacing: 2.4, fontWeight: FontWeight.w500)),
              Container(width: 212, height: 3, margin: const EdgeInsets.only(top: 14),
                decoration: BoxDecoration(gradient: studioGradient, borderRadius: BorderRadius.circular(8))),
              const Spacer(flex: 2),
              SizedBox(height: markHeight, width: double.infinity,
                child: const CustomPaint(painter: _VeltrixWelcomeMarkPainter())),
              const Spacer(flex: 2),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _welcomeAction(Icons.add_rounded, 'NEW PROJECT', const Color(0xFFE34B55), _startNewProject, 'welcome-new-project'),
                _welcomeAction(Icons.folder_outlined, 'MY PROJECTS', const Color(0xFF8B4DFF), _openWelcomeProjects, 'welcome-my-projects'),
                _welcomeAction(Icons.access_time_rounded, 'RECENT', const Color(0xFFD13A49), _openWelcomeProjects, 'welcome-recent'),
              ]),
              const Spacer(flex: 1),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 34, height: 5, decoration: BoxDecoration(color: studioBlue, borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Container(width: 34, height: 5, decoration: BoxDecoration(color: const Color(0xFF38272A), borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Container(width: 34, height: 5, decoration: BoxDecoration(color: const Color(0xFF38272A), borderRadius: BorderRadius.circular(8))),
              ]),
              const Spacer(flex: 2),
            ]),
          );
        }),
      ))),
    );
  }

  Widget _welcomeAction(IconData icon, String label, Color color, VoidCallback onTap, String keyName) =>
    Semantics(button: true, label: label, child: InkWell(
      key: ValueKey(keyName), onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: SizedBox(width: MediaQuery.sizeOf(context).width < 390 ? 98 : 112, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: MediaQuery.sizeOf(context).width < 390 ? 68 : 76, height: MediaQuery.sizeOf(context).width < 390 ? 68 : 76, decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF30364D), width: 1.5)),
          child: Icon(icon, size: 38, color: color)),
        const SizedBox(height: 12),
        FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(
          color: Color(0xFFE5E8F4), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1.2))),
      ])),
    ));
  bool showContextToolbar = false;
  String? inlineEditor;
  String? quickTool;
  int _colorStudioTab = 0;
  int _colorStudioActiveStop = 0;
  Color _colorStudioColor = Colors.white;
  Color _colorStudioStart = Colors.white;
  Color _colorStudioEnd = Colors.black;
  double _colorStudioHue = 0;
  double _colorStudioSaturation = 1;
  double _colorStudioBrightness = 1;
  double _colorStudioOpacity = 1;
  bool _colorTheoryOpen = false;
  bool _colorStudioForBackground = false;
  String? _activeUniversalEffect;
  String? _colorStudioReturnEditor;
  ValueChanged<Color>? _inlineColorChanged;
  ValueChanged<List<Color>>? _inlineGradientChanged;
  int canvasWidth = 1080;
  int canvasHeight = 1440;
  int draftCanvasWidth = 1080;
  int draftCanvasHeight = 1440;
  bool lockCanvasRatio = true;
  double draftCanvasRatio = .75;
  final TextEditingController canvasWidthController = TextEditingController(text: '1080');
  final TextEditingController canvasHeightController = TextEditingController(text: '1440');
  StateSetter? _toolPanelSetState;
  bool exportingCanvas = false;
  final Map<String, String> installedFonts = {};
  final Set<String> userImportedFonts = {};
  final Map<String, String> appFontCatalog = {};
  final Set<String> _loadedBundledFonts = {};
  final List<Color> studioSwatches = const [Color(0xFF111113), Color(0xFFB313F3), Color(0xFFED21D3), Color(0xFFF4F1EA), Color(0xFF100B26), Color(0xFF8F829F), Color(0xFFB8B99C), Color(0xFFFFFFFF)];
  bool grid = false;
  bool layersPanelOpen = false;
  double? verticalGuideX;
  double? horizontalGuideY;
  double zoom = 1.0;
  double _zoomGestureStart = 1.0;
  bool _zoomGestureUsesPinch = false;
  bool zoomMode = false;
  String preset = 'Default';
  String? canvasBackgroundImageData;
  List<Color> canvasBackgroundColors = [Colors.white, Colors.white];

  void resetCanvasZoom() {
    if (mounted) setState(() {
      zoom = 1.0;
      zoomMode = false;
    });
  }

  void _beginCanvasZoom(ScaleStartDetails details) {
    _zoomGestureStart = zoom;
    _zoomGestureUsesPinch = details.pointerCount > 1;
  }

  void _applyCanvasZoomScale(ScaleUpdateDetails details) {
    if (details.pointerCount > 1) _zoomGestureUsesPinch = true;
    if (_zoomGestureUsesPinch) {
      _updateCanvasZoom(_zoomGestureStart * details.scale);
      return;
    }
    // One-finger vertical movement zooms without moving the editor viewport.
    // Upward increases magnification; downward moves toward the 100% floor.
    final verticalDrag = details.focalPointDelta.dy;
    if (verticalDrag != 0) {
      _updateCanvasZoom(zoom * math.exp(-verticalDrag / 240));
    }
  }

  void _updateCanvasZoom(double value) {
    if (!mounted) return;
    // 100% is the fixed canvas baseline; zooming can enlarge it up to 400%.
    setState(() => zoom = value.clamp(1.0, 4.0).toDouble());
  }

  void _initializeFonts() {
    _loadFontCatalog();
    _restoreInstalledFonts();
  }

  List<String> get availableFonts => {
    'Roboto', 'Serif', 'Monospace', 'Cursive',
    ...layers.where((layer) => layer.kind == LayerKind.text).map((layer) => layer.fontFamily),
  }.toList();

  Future<void> _loadFontCatalog() async {
    // Bundled families are declared in pubspec.yaml. Flutter registers them
    // from the app asset bundle before the first frame, so do not run a
    // second FontLoader here: that emits asynchronous system-font change
    // notifications while widget tests may already be disposing the tree.
    const bundledFonts = <String, String>{
      'Roboto': 'assets/fonts/Roboto.ttf',
      'Open Sans': 'assets/fonts/OpenSans.ttf',
      'Montserrat': 'assets/fonts/Montserrat.ttf',
      'Playfair Display': 'assets/fonts/PlayfairDisplay.ttf',
      'Oswald': 'assets/fonts/Oswald.ttf',
    };
    appFontCatalog
      ..clear()
      ..addAll(bundledFonts);
    installedFonts
      ..removeWhere((family, _) => appFontCatalog.containsKey(family))
      ..addAll({for (final family in bundledFonts.keys) family: 'bundled'});
    _loadedBundledFonts.addAll(bundledFonts.keys);

    // Release builds add a generated manifest and 1,000+ licensed TTF assets.
    // Local development and tests retain the five source-controlled fallbacks.
    try {
      final manifest = jsonDecode(
        await rootBundle.loadString('assets/fonts/offline_font_catalog.json'),
      ) as List<dynamic>;
      for (final rawEntry in manifest) {
        final entry = Map<String, dynamic>.from(rawEntry as Map);
        final family = entry['family'] as String?;
        final asset = entry['asset'] as String?;
        if (family == null || asset == null || family.isEmpty || asset.isEmpty) continue;
        appFontCatalog.putIfAbsent(family, () => asset);
        installedFonts.putIfAbsent(family, () => 'bundled');
      }
      if (mounted) _updateToolPanel(() {});
    } catch (_) {
      // The five permanently bundled fallback families remain available.
    }
  }

  Future<bool> _ensureBundledFontLoaded(String family) async {
    if (_loadedBundledFonts.contains(family)) return true;
    // Personal fonts are already registered by the import/restore pipeline.
    if (installedFonts.containsKey(family) && !appFontCatalog.containsKey(family)) return true;
    final asset = appFontCatalog[family];
    if (asset == null) return false;
    try {
      final data = await rootBundle.load(asset);
      final loader = FontLoader(family)..addFont(Future.value(data));
      await loader.load();
      _loadedBundledFonts.add(family);
      return true;
    } catch (_) {
      toast('Could not load $family. Choose another font.');
      return false;
    }
  }

  @override
  void dispose() {
    _welcomeTimer?.cancel();
    canvasWidthController.dispose();
    canvasHeightController.dispose();
    super.dispose();
  }

  Future<void> _restoreInstalledFonts() async {
    try {
      final box = await _openFontAssetsBox();
      final prefs = await SharedPreferences.getInstance();
      final saved = <String, String>{};

      // Migrate legacy SharedPreferences font data into the larger local
      // database. New imports are written directly to this database.
      final legacy = prefs.getString('studio_custom_fonts_v1');
      if (legacy != null) {
        final old = Map<String, dynamic>.from(jsonDecode(legacy) as Map);
        for (final entry in old.entries) {
          if (entry.value is String) {
            final key = 'font:${Uri.encodeComponent(entry.key)}';
            await box.put(key, entry.value as String);
            await box.put('user:${Uri.encodeComponent(entry.key)}', '1');
          }
        }
      }

      const prefix = 'studio_custom_font_v2_';
      for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
        final family = Uri.decodeComponent(key.substring(prefix.length));
        final value = prefs.getString(key);
        if (value != null) {
          await box.put('font:${Uri.encodeComponent(family)}', value);
        }
        if (prefs.getBool('studio_user_font_${Uri.encodeComponent(family)}') ?? false) {
          await box.put('user:${Uri.encodeComponent(family)}', '1');
        }
      }

      for (final key in box.keys.whereType<String>().where((key) => key.startsWith('font:'))) {
        final family = Uri.decodeComponent(key.substring('font:'.length));
        final value = box.get(key);
        if (value != null) saved[family] = value;
        if (box.get('user:${Uri.encodeComponent(family)}') == '1') {
          userImportedFonts.add(family);
        }
      }

      // Remove the old copies only after the migration has been committed.
      if (legacy != null) await prefs.remove('studio_custom_fonts_v1');
      for (final key in prefs.getKeys().where((key) =>
          key.startsWith(prefix) || key.startsWith('studio_user_font_')).toList()) {
        await prefs.remove(key);
      }

      for (final entry in saved.entries) {
        try {
          final bytes = base64Decode(entry.value);
          final loader = FontLoader(entry.key)
            ..addFont(Future.value(ByteData.sublistView(bytes)));
          await loader.load();
          installedFonts[entry.key] = entry.value;
          if (!userImportedFonts.contains(entry.key) &&
              !appFontCatalog.containsKey(entry.key)) {
            userImportedFonts.add(entry.key);
          }
        } catch (_) {
          // Skip invalid font files without blocking editor startup.
        }
      }
      if (mounted) _updateToolPanel(() {});
    } catch (_) {
      // Built-in fonts remain available if local font data cannot be restored.
    }
  }

  Future<bool> _installFont(String family, Uint8List bytes,
      {bool userImported = false, bool showFeedback = true}) async {
    if (bytes.isEmpty) { if (showFeedback) toast('The selected font file is empty.'); return false; }
    if (installedFonts.containsKey(family) || availableFonts.contains(family) &&
        !appFontCatalog.containsKey(family)) {
      if (showFeedback) toast('$family is already available in VELTRIX Font Studio.');
      return false;
    }
    try {
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      final encoded = base64Encode(bytes);
      final box = await _openFontAssetsBox();
      await box.put('font:${Uri.encodeComponent(family)}', encoded);
      if (userImported) {
        await box.put('user:${Uri.encodeComponent(family)}', '1');
        userImportedFonts.add(family);
      }
      installedFonts[family] = encoded;
      if (showFeedback && mounted) { _updateToolPanel(() {}); toast('$family installed for offline use.'); }
      return true;
    } catch (error) {
      if (showFeedback) toast('Could not install $family: $error');
      return false;
    }
  }

  Future<void> _importFontBatch(
    Future<void> Function(Future<void> Function(String, Uint8List) importOne) loadItems,
  ) async {
    var imported = 0, skipped = 0, failed = 0;
    Future<void> importOne(String filename, Uint8List bytes) async {
      if (bytes.isEmpty) { failed++; return; }
      final leafName = filename.split(RegExp(r'[/\\]')).last;
      final family = leafName.replaceFirst(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
      if (family.isEmpty || installedFonts.containsKey(family)) { skipped++; return; }
      if (await _installFont(family, bytes, userImported: true, showFeedback: false)) { imported++; } else { failed++; }
    }
    try {
      await loadItems(importOne);
      if (mounted) { _updateToolPanel(() {}); toast('Font import complete: $imported added, $skipped skipped, $failed failed.'); }
    } catch (error) { if (mounted) toast('Font import failed: $error'); }
  }

  Future<Uint8List?> _readPickedFontBytes(PlatformFile file) async {
    final stream = file.readStream;
    if (stream != null) {
      final builder = BytesBuilder(copy: false);
      await for (final chunk in stream) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      return bytes.isEmpty ? null : bytes;
    }
    if (file.path != null && file.path!.isNotEmpty) {
      try {
        return await font_directory.readFontFile(file.path!);
      } on UnsupportedError {
        // Browser platforms fall back to picker-provided bytes.
      }
    }
    final bytes = file.bytes;
    return bytes == null || bytes.isEmpty ? null : bytes;
  }

  Future<void> importFont() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf', 'zip'],
        allowMultiple: true,
        // Browsers have no filesystem path or reliable read stream for
        // selected files, so request their bytes from the picker. Native
        // platforms stream one file at a time to avoid loading the whole batch.
        withData: kIsWeb,
        withReadStream: !kIsWeb,
      );
      if (picked == null || picked.files.isEmpty) return;
      await _importFontBatch((importOne) async {
        for (final file in picked.files) {
          final bytes = await _readPickedFontBytes(file);
          if (bytes == null || bytes.isEmpty) {
            // Count unreadable selections as failures instead of silently
            // reporting a successful import with missing fonts.
            await importOne(file.name, Uint8List(0));
            continue;
          }
          if (file.name.toLowerCase().endsWith('.zip')) {
            final archive = ZipDecoder().decodeBytes(bytes);
            for (final entry in archive.files) {
              if (!entry.isFile || !RegExp(r'\.(ttf|otf)$', caseSensitive: false).hasMatch(entry.name)) continue;
              final data = entry.readBytes();
              if (data != null && data.isNotEmpty) {
                await importOne(entry.name, Uint8List.fromList(data));
              }
            }
          } else {
            await importOne(file.name, bytes);
          }
        }
      });
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> importFontFolder() async {
    try {
      if (kIsWeb) {
        // The web picker uses the browser's directory-upload control
        // (webkitdirectory) and reads each selected font individually.
        await _importFontBatch(
          (importOne) => font_directory.importFontDirectory('', importOne),
        );
      } else {
        final folder = await FilePicker.platform.getDirectoryPath(
          dialogTitle: 'Select your fonts folder',
        );
        if (folder == null || folder.isEmpty) return;
        await _importFontBatch(
          (importOne) => font_directory.importFontDirectory(folder, importOne),
        );
      }
    } catch (error) {
      toast('Folder import failed: $error');
    }
  }

  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String appFontSearch = '';
    String? selectedUserFont;

    Future<void> applySelectedFont(String family, BuildContext sheetContext) async {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
      if (!await _ensureBundledFontLoaded(family)) return;
      _recordHistory();
      _updateToolPanel(() => layer.fontFamily = family);
      Navigator.pop(sheetContext);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => DefaultTabController(
          length: 2,
          initialIndex: initialTab,
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .82,
            child: Column(children: [
              const SizedBox(height: 12),
              Container(width: 42, height: 4, decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(8))),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Row(children: [
                  Icon(Icons.folder_open_rounded, color: studioAccent),
                  SizedBox(width: 10),
                  Text('VELTRIX FONT LIBRARY', style: TextStyle(
                    color: Color(0xFFF4F1EA), fontSize: 13,
                    fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                ]),
              ),
              const TabBar(
                tabs: [Tab(text: 'App Fonts'), Tab(text: 'My Fonts')],
                labelColor: studioAccent,
                unselectedLabelColor: studioMuted,
                indicatorColor: studioAccent,
              ),
              Expanded(child: TabBarView(children: [
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('${appFontCatalog.length} typefaces are included in VELTRIX STUDIO and ready to use offline.',
                        style: const TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: TextField(
                      onChanged: (value) => setSheetState(() => appFontSearch = value.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search ${appFontCatalog.length} font families',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true, fillColor: studioDark,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(child: Builder(builder: (context) {
                    final families = appFontCatalog.keys.where((family) =>
                      family.toLowerCase().contains(appFontSearch)).toList()..sort();
                    return ListView.builder(
                      itemCount: families.length,
                      itemBuilder: (context, index) {
                        final family = families[index];
                        final installed = installedFonts.containsKey(family);
                        final isSelected = selectedAppFont == family;
                        return ListTile(
                          selected: isSelected,
                          leading: Icon(Icons.text_fields,
                            color: isSelected ? studioAccent : studioMuted),
                          title: Text(family, style: TextStyle(
                            color: Colors.white, fontFamily: installed ? family : null)),
                          subtitle: const Text('Bundled family · available offline'),
                          trailing: Icon(isSelected
                            ? Icons.radio_button_checked
                            : installed ? Icons.check_circle_outline : Icons.circle_outlined,
                            color: isSelected ? studioAccent : installed ? studioBlue : studioMuted),
                          onTap: () async {
                            if (await _ensureBundledFontLoaded(family)) {
                              setSheetState(() => selectedAppFont = family);
                            }
                          },
                        );
                      },
                    );
                  })),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                      child: Text('The quick brown fox jumps over the lazy dog',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: selectedAppFont, fontSize: 17, color: Colors.white)),
                    ),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          await applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SizedBox(width: double.infinity, child: FilledButton.icon(
                      onPressed: importFontFolder,
                      icon: const Icon(Icons.drive_folder_upload_outlined),
                      label: const Text('Import entire fonts folder'),
                    )),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Select multiple fonts or ZIP files'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Import a whole fonts folder, select multiple files, or choose a ZIP archive.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: studioMuted)))
                    : ListView.builder(
                        itemCount: userImportedFonts.length,
                        itemBuilder: (context, index) {
                          final family = userImportedFonts.elementAt(index);
                          final isSelected = selectedUserFont == family;
                          return ListTile(
                            selected: isSelected,
                            leading: Icon(Icons.font_download_outlined,
                              color: isSelected ? studioAccent : studioMuted),
                            title: Text(family, style: TextStyle(
                              color: Colors.white, fontFamily: family)),
                            subtitle: const Text('Your font · Stored on this device'),
                            trailing: Icon(isSelected
                              ? Icons.radio_button_checked : Icons.circle_outlined,
                              color: isSelected ? studioAccent : studioMuted),
                            onTap: () => setSheetState(() => selectedUserFont = family),
                          );
                        },
                      )),
                  if (selectedUserFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async => applySelectedFont(selectedUserFont!, sheetContext),
                      )),
                    ),
                ]),
              ])),
            ]),
          ),
        ),
      ),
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

  _EditorHistorySnapshot _captureEditorState() => _EditorHistorySnapshot(
    layers: _copyLayers(),
    groupedIds: Set<int>.from(groupedIds),
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    backgroundColors: List<Color>.from(canvasBackgroundColors),
    backgroundImageData: canvasBackgroundImageData,
    preset: preset,
  );

  void _applyEditorState(_EditorHistorySnapshot snapshot) {
    layers..clear()..addAll(snapshot.layers);
    groupedIds..clear()..addAll(snapshot.groupedIds);
    groupedIds.removeWhere((id) => !layers.any((layer) => layer.id == id));
    canvasWidth = snapshot.canvasWidth;
    canvasHeight = snapshot.canvasHeight;
    canvasBackgroundColors = List<Color>.from(snapshot.backgroundColors);
    canvasBackgroundImageData = snapshot.backgroundImageData;
    preset = snapshot.preset;
    selectedId = layers.isEmpty ? -1 : layers.first.id;
    selectedIds..clear();
    if (selectedId >= 0) selectedIds.add(selectedId);
    nextId = layers.fold<int>(0, (value, item) => item.id > value ? item.id : value) + 1;
  }

  void _recordHistory() {
    undoStack.add(_captureEditorState());
    if (undoStack.length > 60) undoStack.removeAt(0);
    redoStack.clear();
  }

  void undo() {
    if (undoStack.isEmpty) { toast('Nothing to undo yet.'); return; }
    setState(() {
      redoStack.add(_captureEditorState());
      _applyEditorState(undoStack.removeLast());
    });
  }

  void redo() {
    if (redoStack.isEmpty) { toast('Nothing to redo yet.'); return; }
    setState(() {
      undoStack.add(_captureEditorState());
      _applyEditorState(redoStack.removeLast());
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

  // Tapping empty canvas space hides selection nodes without changing the
  // editor viewport. Keep the active tool shelf mounted: removing its height
  // would enlarge the Expanded canvas and make every object jump on screen.
  void clearCanvasSelection() {
    if (selectedId < 0 && selectedIds.isEmpty) return;
    setState(() {
      selectedId = -1;
      selectedIds.clear();
    });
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
    _recordHistory();
    setState(() { groupedIds..clear()..addAll(selectedIds); });
    toast('Objects grouped. Drag any selected object to move them together.');
  }

  void ungroupSelected() {
    if (groupedIds.isEmpty) return;
    _recordHistory();
    setState(() { groupedIds.clear(); });
    toast('Group separated.');
  }

  void add(LayerKind kind) {
    _recordHistory();
    setState(() {
      final label = kind == LayerKind.text ? 'New text' :
          kind == LayerKind.shape ? 'New shape' : 'Image placeholder';
      // New text is anchored at the exact centre of the artboard. The canvas
      // renderer positions text layers by their centre, so this keeps the
      // first typed line visible in the middle rather than near an edge.
      final isText = kind == LayerKind.text;
      final item = DesignLayer(nextId++, label, kind,
        x: isText ? .5 : .06,
        y: isText ? .5 : .58,
        text: isText ? 'DOUBLE TAP TO EDIT' : '');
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
      activeTab = 2;
      inlineEditor = 'shape';
      showContextToolbar = true;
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
  }

  Future<void> _openEraser(int id) async {
    final index = layers.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final layer = layers[index];
    if (layer.locked) { toast('Unlock this layer before erasing.'); return; }
    if (layer.kind == LayerKind.image) {
      if (layer.imageData == null || layer.imageData!.isEmpty) return;
      final imageBytes = await compute(_decodeBase64Image, layer.imageData!,
        debugLabel: 'Prepare image for eraser');
      final dimensions = await compute(_readImageDimensions, imageBytes,
        debugLabel: 'Read eraser image dimensions');
      if (!mounted) return;
      final result = await showDialog<Map<String, dynamic>>(context: context, barrierDismissible: false,
        builder: (_) => _ImageEraserDialog(imageBytes: imageBytes, initialBlur: layer.blur,
          imageAspectRatio: dimensions['width']! / dimensions['height']!));
      if (!mounted || result == null) return;
      final edited = result['image'] as Uint8List?;
      final encodedEdited = edited != null && edited.isNotEmpty
          ? await compute(_encodeBase64Image, edited, debugLabel: 'Save erased image')
          : null;
      if (!mounted) return;
      _recordHistory();
      setState(() {
        if (encodedEdited != null) layer.imageData = encodedEdited;
        layer.blur = (result['blur'] as num?)?.toDouble() ?? layer.blur;
      });
    } else {
      final result = await showDialog<Map<String, dynamic>>(context: context, barrierDismissible: false,
        builder: (_) => _VectorEraserDialog(layer: layer));
      if (!mounted || result == null) return;
      final strokes = (result['strokes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _recordHistory();
      setState(() {
        layer.eraseStrokes = [...layer.eraseStrokes, ...strokes];
        layer.blur = (result['blur'] as num?)?.toDouble() ?? layer.blur;
      });
    }
    _toolPanelSetState?.call(() {});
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

    // Keep each object's anchor inside the artboard. This prevents imported
    // images and other layers from being dragged completely off-canvas, where
    // they become difficult to recover on touch devices. A small 2% inset
    // preserves edge access while still allowing near-full-bleed placement.
    // Apply the same constraint to grouped selections so their relative
    // spacing is preserved and the group remains recoverable.
    final movingIds = groupedIds.contains(id)
        ? groupedIds.toSet()
        : (selectedIds.contains(id) && selectedIds.length > 1
            ? selectedIds.toSet()
            : <int>{id});
    final movingLayers = layers
        .where((layer) => movingIds.contains(layer.id) && !layer.locked)
        .toList();
    if (movingLayers.isEmpty) return;

    final canvasHeightOnScreen =
        side * canvasHeight.toDouble() / canvasWidth.toDouble();
    final normalizedDelta = canvasDragDeltaToNormalized(
      delta, side, canvasHeightOnScreen);

    setState(() {
      for (final item in movingLayers) {
        item.x = (item.x + normalizedDelta.dx).clamp(0.02, 0.98).toDouble();
        item.y = (item.y + normalizedDelta.dy).clamp(0.02, 0.98).toDouble();
      }
      verticalGuideX = null;
      horizontalGuideY = null;
    });
  }

  void endLayerMove() {
    if (verticalGuideX == null && horizontalGuideY == null) return;
    setState(() {
      verticalGuideX = null;
      horizontalGuideY = null;
    });
  }

  void resizeLayer(int id, double delta, double canvasSide,
      double canvasHeightOnScreen) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked ||
        canvasSide <= 0 || canvasHeightOnScreen <= 0) return;
    final layer = matches.first;
    final maxScale = layer.kind == LayerKind.image ? 12.0 : 8.0;
    final previousScale = layer.scale;
    final nextScale = (previousScale + delta * .008)
        .clamp(.05, maxScale).toDouble();
    setState(() {
      // The image transform already scales around its frame centre.
      // Keep the Positioned origin stable; shifting x/y here double-counts
      // that centre offset and pins full-bleed images against the top-left.
      layer.scale = nextScale;
    });
  }

  void stretchLayerWidth(int id, double delta, double canvasSide) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked || canvasSide <= 0) return;
    final layer = matches.first;
    final maxWidthScale = layer.kind == LayerKind.image ? 12.0 : 8.0;
    final nextScale = (layer.widthScale + delta * .005)
        .clamp(.05, maxWidthScale).toDouble();

    // Text layers are positioned by their centre, while the right-side
    // handle is expected to resize from a fixed left edge. Compensate the
    // centre anchor by half the rendered width change so the left edge stays
    // stationary as the text box grows or shrinks.
    var anchorCorrection = 0.0;
    if (layer.kind == LayerKind.text && nextScale != layer.widthScale) {
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final style = TextStyle(
        fontSize: layer.fontSize,
        height: 1,
        fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
        fontStyle: layer.italic ? FontStyle.italic : FontStyle.normal,
        fontFamily: layer.fontFamily,
        letterSpacing: layer.letterSpacing,
      );
      final painter = TextPainter(
        text: TextSpan(text: displayText, style: style),
        textAlign: layer.textAlign,
        textDirection: Directionality.of(context),
      )..layout();
      final textPadding = 10.0 +
          (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0) +
          layer.backgroundStrokeWidth * 2;
      // Text boxes must remain stretchable beyond the artboard edge, just
      // like image and shape layers. Do not clamp at 90% of the canvas: that
      // makes the right handle appear dead once the initial text reaches it.
      final maxTextWidth = math.max(1.0, canvasSide * 4.0 - textPadding);
      final oldWidth = (painter.width * layer.widthScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble() + textPadding;
      final newWidth = (painter.width * nextScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble() + textPadding;
      anchorCorrection = (newWidth - oldWidth) / (2 * canvasSide);
    }

    setState(() {
      layer.widthScale = nextScale;
      if (anchorCorrection != 0) {
        layer.x = (layer.x + anchorCorrection).clamp(0.0, 1.0).toDouble();
      }
    });
  }

  void rotateLayer(int id, double angleDeltaRadians) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked) return;
    setState(() => matches.first.rotation += angleDeltaRadians);
  }

  void alignSelected(String alignment) {
    if (selected == null || selected!.locked) return;
    _recordHistory();
    setState(() {
      switch (alignment) {
        case 'Left': selected!.x = .04; break;
        case 'Center': selected!.x = .50; break;
        case 'Right': selected!.x = .96; break;
        case 'Top': selected!.y = .04; break;
        case 'Middle': selected!.y = .50; break;
        case 'Bottom': selected!.y = .96; break;
      }
    });
    _toolPanelSetState?.call(() {});
  }

  void bringSelectedToFront() => _moveLayerToEdge(selectedId, 0);
  void sendSelectedToBack() => _moveLayerToEdge(selectedId, layers.length - 1);

  void _reorderLayers(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= layers.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= layers.length || newIndex == oldIndex) return;
    _recordHistory();
    setState(() {
      final moved = layers.removeAt(oldIndex);
      layers.insert(newIndex, moved);
    });
    _toolPanelSetState?.call(() {});
  }

  void _moveLayerToEdge(int id, int destination) {
    if (selected == null || selected!.locked) return;
    final index = layers.indexWhere((item) => item.id == id);
    if (index < 0 || index == destination) return;
    _recordHistory();
    setState(() {
      final item = layers.removeAt(index);
      final target = destination.clamp(0, layers.length);
      layers.insert(target, item);
    });
    _toolPanelSetState?.call(() {});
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
    'preset': preset,
    'groupedIds': groupedIds.toList(),
    'layers': layers.map((item) => item.toJson()).toList(),
  };

  void showSaveMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: studioPanel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 38, height: 4,
            decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8)))),
          const SizedBox(height: 16),
          const Text('SAVE YOUR DESIGN', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 5),
          const Text('Keep an editable project or export a finished design.',
            style: TextStyle(color: studioMuted, fontSize: 12)),
          const SizedBox(height: 14),
          _saveMenuTile(sheetContext, Icons.save_outlined, 'Save',
            'Save this editable project on this device', () => saveProject()),
          _saveMenuTile(sheetContext, Icons.drive_file_rename_outline, 'Save As Project',
            'Name and export an editable VELTRIX project file', () => saveAsProject()),
          const Divider(color: studioBorder, height: 18),
          const Text('EXPORT DESIGN', style: TextStyle(
            color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 8),
          Wrap(spacing: 9, runSpacing: 9, children: [
            _formatTile('PNG', Icons.image_outlined, () => exportPng()),
            _formatTile('JPG', Icons.photo_outlined, () => exportJpg()),
            _formatTile('SVG', Icons.code_rounded, () => exportSvg()),
          ]),
          const SizedBox(height: 8),
        ]),
      )),
    );
  }

  Widget _saveMenuTile(BuildContext sheetContext, IconData icon, String title,
      String subtitle, VoidCallback action) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(width: 42, height: 42,
      decoration: BoxDecoration(color: studioBlue.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: studioBlue)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle, style: const TextStyle(color: studioMuted, fontSize: 11)),
    trailing: const Icon(Icons.chevron_right_rounded, color: studioMuted),
    onTap: () { Navigator.pop(sheetContext); action(); },
  );

  Widget _formatTile(String label, IconData icon, VoidCallback action) => InkWell(
    onTap: () { Navigator.pop(context); action(); },
    borderRadius: BorderRadius.circular(12),
    child: Container(width: 92, padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(color: studioSurface,
        border: Border.all(color: studioBorder),
        borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Icon(icon, color: studioBlue, size: 22),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
      ]),
    ),
  );

  Future<void> saveAsProject() async {
    final controller = TextEditingController(text: projectTitle);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: studioPanel,
        title: const Text('Save As Project'),
        content: TextField(controller: controller, autofocus: true,
          decoration: const InputDecoration(labelText: 'Project name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL')),
          FilledButton(onPressed: () {
            final value = controller.text.trim();
            if (value.isNotEmpty) Navigator.pop(dialogContext, value);
          }, child: const Text('CONTINUE')),
        ],
      ),
    );
    final safeName = name?.trim();
    if (safeName == null || safeName.isEmpty || !mounted) {
      controller.dispose();
      return;
    }
    setState(() => projectTitle = safeName);
    await saveProject();
    await exportProjectFile();
    controller.dispose();
  }

  Future<Uint8List> _captureCanvasBytes() async {
    if (mounted) setState(() => exportingCanvas = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = canvasKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw Exception('Canvas is not ready to export yet.');
      }
      final logicalSide = renderObject.size.width;
      if (logicalSide <= 0) throw Exception('Canvas has no exportable size.');
      final image = await renderObject.toImage(pixelRatio: canvasWidth / logicalSide);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw Exception('Image encoding failed.');
      return byteData.buffer.asUint8List();
    } finally {
      if (mounted) setState(() => exportingCanvas = false);
    }
  }

  void showShareMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SHARE YOUR DESIGN', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 5),
          const Text('Choose a platform. Your device will show apps that can receive the design.',
            style: TextStyle(color: studioMuted, fontSize: 12)),
          const SizedBox(height: 18),
          Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 18, spacing: 8, children: [
            _socialShareTile('WhatsApp', FaIcon(FontAwesomeIcons.whatsapp, color: const Color(0xFF25D366), size: 23), sheetContext),
            _socialShareTile('Facebook', FaIcon(FontAwesomeIcons.facebookF, color: const Color(0xFF1877F2), size: 23), sheetContext),
            _socialShareTile('Instagram', FaIcon(FontAwesomeIcons.instagram, color: const Color(0xFFE4405F), size: 23), sheetContext),
            _socialShareTile('Messenger', FaIcon(FontAwesomeIcons.facebookMessenger, color: const Color(0xFF168AFF), size: 23), sheetContext),
            _socialShareTile('Telegram', FaIcon(FontAwesomeIcons.telegram, color: const Color(0xFF2AABEE), size: 23), sheetContext),
            _socialShareTile('TikTok', const FaIcon(FontAwesomeIcons.tiktok, color: Colors.white, size: 23), sheetContext),
            _socialShareTile('Pinterest', FaIcon(FontAwesomeIcons.pinterestP, color: const Color(0xFFE60023), size: 23), sheetContext),
            _socialShareTile('More apps', const Icon(Icons.more_horiz_rounded, color: studioBlue, size: 23), sheetContext),
          ]),
        ]),
      )),
    );
  }

  Widget _socialShareTile(String label, Widget icon, BuildContext sheetContext) =>
    SizedBox(width: 76, child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.pop(sheetContext);
        shareDesign(preferredPlatform: label == 'More apps' ? null : label);
      },
      child: Column(children: [
        Container(width: 48, height: 48,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07),
            border: Border.all(color: studioBorder),
            borderRadius: BorderRadius.circular(15)),
          child: Center(child: icon)),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
      ]),
    ));

  Future<void> shareDesign({String? preferredPlatform}) async {
    try {
      final bytes = await _captureCanvasBytes();
      final safeTitle = projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png',
          name: '${safeTitle.isEmpty ? 'veltrix_design' : safeTitle}.png')],
        subject: projectTitle,
        text: preferredPlatform == null
          ? 'Created with VELTRIX STUDIO — Create Without Limits.'
          : 'Share to $preferredPlatform — Created with VELTRIX STUDIO.',
      );
    } catch (error) {
      if (mounted) toast('Could not share design: $error');
    }
  }

  Future<void> saveProject() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('studio_projects_v1') ?? <String>[];
      final document = _projectDocument();
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      final serializedEntry = jsonEncode({
        'id': id, 'title': projectTitle,
        'savedAt': DateTime.now().toIso8601String(), 'document': document,
      });
      saved.removeWhere((entry) {
        try { return (jsonDecode(entry) as Map<String, dynamic>)['id'] == id; }
        catch (_) { return false; }
      });
      saved.insert(0, serializedEntry);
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
      canvasBackgroundImageData = canvas['backgroundImageData'] as String?;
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
        backgroundColor: const Color(0xFF100B26),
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
      final imageBytes = file.bytes!;
      if (imageBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Images must be 20 MB or smaller to keep editing responsive.');
        return;
      }
      final encodedImage = await compute(_encodeBase64Image, imageBytes,
        debugLabel: 'Prepare imported image');
      if (!mounted) return;
      _recordHistory();
      setState(() {
        final item = DesignLayer(nextId++, file.name, LayerKind.image, x: .12, y: .18);
        item.imageData = encodedImage;
        layers.insert(0, item);
        selectedId = item.id;
        selectedIds..clear()..add(item.id);
      });
      _toolPanelSetState?.call(() {});
    } catch (error) { toast('Could not import image: $error'); }
  }

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;

      // Require a deliberate logo-only selection before analysis. This keeps
      // book, paper, desk and other surrounding objects outside the trace.
      final sourceBytes = file.bytes!;
      if (sourceBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Trace images must be 20 MB or smaller to keep the editor responsive.');
        return;
      }
      final dimensions = await compute(_readImageDimensions, sourceBytes,
        debugLabel: 'Inspect logo image dimensions');
      if (!mounted) return;
      final imageWidth = dimensions['width']!;
      final imageHeight = dimensions['height']!;
      final selection = await showDialog<Rect>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _LogoTraceSelectionDialog(
          imageBytes: sourceBytes,
          imageWidth: imageWidth,
          imageHeight: imageHeight,
        ),
      );
      if (selection == null || !mounted) return;
      final left = (selection.left * imageWidth).floor().clamp(0, imageWidth - 1).toInt();
      final top = (selection.top * imageHeight).floor().clamp(0, imageHeight - 1).toInt();
      final right = (selection.right * imageWidth).ceil().clamp(left + 1, imageWidth).toInt();
      final bottom = (selection.bottom * imageHeight).ceil().clamp(top + 1, imageHeight).toInt();
      final traceBytes = await compute(_cropImageToPng, <String, Object?>{
        'bytes': sourceBytes, 'left': left, 'top': top,
        'right': right, 'bottom': bottom,
      }, debugLabel: 'Crop logo image for tracing');
      if (!mounted) return;

      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TRACE SELECTED LOGO', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Only the area you selected will be traced. Everything outside it is excluded.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'INTELLIGENT TRACE', 'Reconstruct the selected logo as one editable vector design.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep the selected logo crop as a reference and draw the path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = await compute(_encodeBase64Image, traceBytes, debugLabel: 'Prepare traced logo reference');
      if (mode == 'auto') {
        final cleanup = await showDialog<TraceCleanup>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: studioPanel,
            title: const Text('INTELLIGENT TRACE QUALITY'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                leading: const Icon(Icons.tune_rounded, color: studioBlue),
                title: const Text('Light Cleanup'),
                subtitle: const Text('Keeps more of the original sketch detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.light),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: studioBlue),
                title: const Text('Balanced Cleanup'),
                subtitle: const Text('Balances smoothness and detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.balanced),
              ),
              ListTile(
                leading: const Icon(Icons.center_focus_strong_rounded, color: studioBlue),
                title: const Text('Precision Cleanup'),
                subtitle: const Text('Preserves fine contour detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.precision),
              ),
            ]),
          ),
        );
        if (cleanup == null || !mounted) return;
        toast('Tracing the selected logo…');
        final analysis = await _traceSketch(traceBytes, cleanup: cleanup);
        if (!mounted) return;
        if (analysis.elements.isEmpty) {
          toast('No clear logo outline was found inside that selection. Select the logo more closely and try again.');
          return;
        }

        // One logo = one vector layer. The largest contour is the main path;
        // every other detected contour and enclosed counter is attached to
        // that same compound path, never emitted as a duplicate layer.
        toast('Building one editable logo…');
        final mainElement = analysis.elements.first;
        final allSubpaths = <List<Offset>>[
          ...mainElement.subpaths,
          for (final element in analysis.elements.skip(1)) element.points,
          for (final element in analysis.elements.skip(1))
            ...element.subpaths,
        ];
        final reference = DesignLayer(nextId++, '${file.name} — selected sketch reference', LayerKind.image, x: .12, y: .18);
        reference.imageData = encoded;
        reference.opacity = .32;
        final vector = DesignLayer(
          nextId++,
          '${file.name} — Logo',
          LayerKind.bezier,
          x: .12,
          y: .18,
          color: mainElement.color,
        );
        vector.bezierReferenceLayerId = reference.id;
        vector.bezierNeedsApproval = true;
        vector.bezierShowNodes = false;
        vector.bezierPoints = mainElement.points;
        vector.bezierSubpaths = allSubpaths;
        vector.bezierNodes = mainElement.nodes;
        vector.bezierClosed = mainElement.closed;
        vector.bezierAutoRefine = true;
        vector.bezierStrokeWidth = mainElement.isLine ? 1.8 : 2.4;
        if (!mounted) return;
        _recordHistory();
        setState(() {
          layers.insert(0, reference);
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('One logo vector created from the selected area. No surrounding page or book area was traced.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — selected tracing reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, 'Manual logo trace', LayerKind.bezier, x: .12, y: .18);
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierAutoRefine = true;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Manual trace ready. Only the selected logo crop is retained as the reference.');
      }
    } catch (error) {
      if (mounted) toast('Could not process logo: $error');
    }
  }

  void cancelBezierArtwork() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) return;
    final referenceId = path.bezierReferenceLayerId;
    _recordHistory();
    setState(() {
      if (referenceId != null) {
        layers.removeWhere((item) =>
          item.kind == LayerKind.bezier && item.bezierReferenceLayerId == referenceId);
        final references = layers.where((item) => item.id == referenceId);
        final reference = references.isEmpty ? null : references.first;
        if (reference != null) {
          reference.visible = true;
          reference.locked = false;
          reference.opacity = 1;
          selectedId = reference.id;
          selectedIds..clear()..add(reference.id);
        }
      } else {
        layers.removeWhere((item) => item.id == path.id);
        selectedId = layers.isEmpty ? -1 : layers.first.id;
        selectedIds..clear();
        if (layers.isNotEmpty) selectedIds.add(selectedId);
      }
      inlineEditor = null;
    });
    _toolPanelSetState?.call(() {});
    toast('Trace cancelled. Your original sketch is preserved.');
  }

  void showBezierComparison() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) return;
    final referenceId = path.bezierReferenceLayerId;
    final references = referenceId == null
        ? <DesignLayer>[]
        : layers.where((item) => item.id == referenceId).toList();
    if (references.isEmpty || references.first.imageData == null) {
      toast('The original sketch reference is unavailable.');
      return;
    }
    final reference = references.first;
    final vectors = layers.where((item) =>
      item.kind == LayerKind.bezier &&
      item.bezierReferenceLayerId == referenceId).toList().reversed.toList();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: studioPanel,
        title: const Text('BEFORE / AFTER COMPARISON'),
        content: SizedBox(
          width: math.min(620.0, MediaQuery.of(dialogContext).size.width * .88),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('ORIGINAL SKETCH', style: TextStyle(
                  color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: Colors.white,
                    alignment: Alignment.center,
                    child: Image.memory(
                      base64Decode(reference.imageData!),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('RECONSTRUCTED VECTOR', style: TextStyle(
                  color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: Colors.white,
                    alignment: Alignment.center,
                    child: Stack(
                      fit: StackFit.expand,
                      children: vectors.map((vector) => CustomPaint(
                        painter: _BezierPainter(
                          points: vector.bezierPoints,
                          subpaths: vector.bezierSubpaths,
                          nodes: vector.bezierNodes,
                          color: vector.color,
                          closed: vector.bezierClosed,
                          autoRefine: vector.bezierAutoRefine,
                          showNodes: false,
                          strokeWidth: vector.bezierStrokeWidth,
                          edgeSmooth: vector.bezierEdgeSmooth,
                        ),
                      )).toList(),
                    ),
                  ),
                ),
              ])),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CLOSE'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              finalizeBezierArtwork();
            },
            child: const Text('APPLY VECTOR'),
          ),
        ],
      ),
    );
  }

  void finalizeBezierArtwork() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) {
      toast('Select the traced logo first.');
      return;
    }
    if (path.bezierPoints.length < 3) {
      toast('Add at least three points before finishing the logo.');
      return;
    }
    _recordHistory();
    setState(() {
      final referenceId = path.bezierReferenceLayerId;
      if (referenceId != null) {
        final references = layers.where((item) => item.id == referenceId);
        final reference = references.isEmpty ? null : references.first;
        if (reference != null) {
          reference.name = 'Original sketch — reference';
          reference.visible = false;
          reference.locked = true;
          reference.opacity = 1;
        }
      }
      final approvedPaths = referenceId == null
          ? <DesignLayer>[path]
          : layers.where((item) =>
              item.kind == LayerKind.bezier &&
              item.bezierReferenceLayerId == referenceId).toList();
      for (final vector in approvedPaths) {
        vector.bezierReferenceLayerId = null;
        vector.bezierNeedsApproval = false;
        vector.bezierShowNodes = false;
        vector.name = vector.name
            .replaceAll(' — vector trace', '')
            .replaceAll('Manual logo trace', 'Logo');
      }
      selectedId = path.id;
      selectedIds..clear()..add(path.id);
      inlineEditor = null;
    });
    _toolPanelSetState?.call(() {});
    toast('Logo finished. Anchor nodes and the sketch reference are hidden; the vector remains editable and recolourable.');
  }

  Widget _sketchModeTile(BuildContext sheetContext, String title, String description,
      IconData icon, String value) => Material(
    color: studioSurface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pop(sheetContext, value),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(
            gradient: studioGradient, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .6)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(color: studioMuted, fontSize: 12, height: 1.35)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: studioMuted),
        ]),
      ),
    ),
  );

  Future<TraceAnalysis> _traceSketch(Uint8List bytes, {TraceCleanup cleanup = TraceCleanup.balanced}) async {
    // Deterministic on-device analysis; each detected connected region becomes
    // its own Bezier layer and remains editable in the existing layer stack.
    return IntelligentTraceEngine.analyze(
      bytes,
      settings: TraceSettings(cleanup: cleanup),
      // Preserve the full-detail tracing resolution used by the original
      // Bezier workflow. CPU-heavy analysis runs through compute() so native
      // editor interactions remain responsive while every detected region,
      // contour and negative-space detail is retained.
      maximumDimension: 1600,
    );
  }

  Future<void> importCanvasBackground() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final bytes = picked.files.single.bytes!;
      if (bytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Background images must be 20 MB or smaller.');
        return;
      }
      final encoded = await compute(_encodeBase64Image, bytes,
        debugLabel: 'Prepare canvas background');
      if (!mounted) return;
      _recordHistory();
      setState(() => canvasBackgroundImageData = encoded);
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    _recordHistory();
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
  }

  Future<void> replaceSelectedImage() async {
    if (selected == null || selected!.kind != LayerKind.image) return;
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      final imageBytes = file.bytes!;
      if (imageBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Replacement images must be 20 MB or smaller to keep editing responsive.');
        return;
      }
      final encoded = await compute(_encodeBase64Image, imageBytes,
        debugLabel: 'Prepare replacement image');
      if (!mounted || selected == null || selected!.kind != LayerKind.image) return;
      _recordHistory();
      setState(() {
        selected!.imageData = encoded;
        selected!.name = file.name;
      });
      _toolPanelSetState?.call(() {});
      toast('Image replaced.');
    } catch (error) { toast('Could not replace image: $error'); }
  }

  Future<void> exportPng() async {
    try {
      final bytes = await _captureCanvasBytes();
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as PNG',
        fileName: '${projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.png',
        type: FileType.custom,
        allowedExtensions: ['png'],
        bytes: bytes,
      );
      if (savedPath != null) toast('PNG exported successfully.');
    } catch (error) {
      toast('PNG export failed: $error');
    }
  }

  Future<void> exportJpg() async {
    try {
      final pngBytes = await _captureCanvasBytes();
      final bytes = await compute(_encodeJpegInWorker, pngBytes,
        debugLabel: 'Encode exported JPG');
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as JPG',
        fileName: '${projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.jpg',
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg'],
        bytes: bytes,
      );
      if (savedPath != null) toast('JPG exported successfully.');
    } catch (error) {
      toast('JPG export failed: $error');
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

  String _svgGradientDefinition(String id, StudioGradientConfig? config, Color start, Color end) {
    final spec = config ?? StudioGradientConfig(stops: [
      StudioGradientStop(id: 'legacy-start', color: start, position: 0),
      StudioGradientStop(id: 'legacy-end', color: end, position: 1),
    ]);
    final ordered = [...spec.stops]..sort((a, b) => a.position.compareTo(b.position));
    final stopMarkup = <String>[];
    for (var i = 0; i < ordered.length; i++) {
      final stop = ordered[i];
      stopMarkup.add('<stop offset="${(stop.position * 100).toStringAsFixed(3)}%" stop-color="#${svgColorHex(stop.color)}" stop-opacity="${stop.color.opacity.toStringAsFixed(4)}"/>');
      if (i < ordered.length - 1) {
        final next = ordered[i + 1];
        final midpoint = stop.position + (next.position - stop.position) * stop.midpoint.clamp(.05, .95);
        if (midpoint > stop.position && midpoint < next.position) {
          final blend = Color.lerp(stop.color, next.color, .5)!;
          stopMarkup.add('<stop offset="${(midpoint * 100).toStringAsFixed(3)}%" stop-color="#${svgColorHex(blend)}" stop-opacity="${blend.opacity.toStringAsFixed(4)}"/>');
        }
      }
    }
    final stops = stopMarkup.join();
    if (spec.type == StudioGradientType.radial) {
      return '<radialGradient id="$id" cx="${spec.center.dx * 100}%" cy="${spec.center.dy * 100}%" r="${spec.radius * 100}%" gradientUnits="objectBoundingBox">$stops</radialGradient>';
    }
    if (spec.type == StudioGradientType.conic) {
      // SVG 1.1 has no native conic-gradient primitive. Preserve the stop
      // colours in a standards-compliant linear fallback rather than emitting
      // invalid SVG markup; PNG/JPG retain the true conic rendering.
      return '<linearGradient id="$id" x1="0%" y1="0%" x2="100%" y2="0%">$stops</linearGradient>';
    }
    return '<linearGradient id="$id" x1="${spec.start.dx * 100}%" y1="${spec.start.dy * 100}%" x2="${spec.end.dx * 100}%" y2="${spec.end.dy * 100}%" gradientUnits="objectBoundingBox">$stops</linearGradient>';
  }

  Future<void> exportSvg() async {
    try {
      final elements = <String>[];
      final definitions = <String>[];
      for (final layer in layers.where((item) => item.visible)) {
        final x = (layer.x * canvasWidth).round();
        final y = (layer.y * canvasHeight).round();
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
          final framePadding = (layer.backgroundEnabled ? layer.backgroundPadding : 0.0) +
              layer.backgroundStrokeWidth;
          final backgroundX = anchor == 'start' ? -framePadding :
              anchor == 'middle' ? -estimatedWidth / 2 - framePadding :
              -estimatedWidth - framePadding;
          final backgroundFill = layer.backgroundEnabled
              ? '#${svgColorHex(layer.textBackgroundColor)}' : 'none';
          final backgroundStroke = layer.backgroundStrokeWidth > 0
              ? '#${svgColorHex(layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0.0, 1.0)))}'
              : 'none';
          final textBackground = (layer.backgroundEnabled || layer.backgroundStrokeWidth > 0)
              ? '<rect x="$backgroundX" y="${-layer.fontSize * .88 - framePadding}" width="${estimatedWidth + framePadding * 2}" height="${lines.length * layer.fontSize * 1.2 + framePadding * 2}" rx="${layer.backgroundRadius}" fill="$backgroundFill" stroke="$backgroundStroke" stroke-width="${layer.backgroundStrokeWidth}"/>'
              : '';
          String fill = '#${svgColorHex(layer.color)}';
          if (layer.gradientEnabled) {
            final gradientId = 'text-gradient-${layer.id}';
            definitions.add(_svgGradientDefinition(gradientId, layer.gradientConfig, layer.gradientStart, layer.gradientEnd));
            fill = 'url(#$gradientId)';
          }
          final stroke = layer.outlineWidth > 0
              ? '#${svgColorHex(layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0.0, 1.0)))}'
              : 'none';
          final shadowId = 'text-shadow-${layer.id}';
          final filter = layer.shadowEnabled
              ? ' filter="url(#$shadowId)"' : '';
          if (layer.shadowEnabled) {
            definitions.add('<filter id="$shadowId" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="3" dy="3" stdDeviation="${layer.shadowBlur / 2}" flood-color="#${svgColorHex(layer.shadowColor)}" flood-opacity="${layer.shadowOpacity.clamp(0.0, 1.0)}"/></filter>');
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
          final imageShadowId = 'image-shadow-${layer.id}';
          final imageFilter = layer.shadowEnabled ? ' filter="url(#$imageShadowId)"' : '';
          if (layer.shadowEnabled) {
            definitions.add('<filter id="$imageShadowId" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="3" dy="3" stdDeviation="${layer.shadowBlur / 2}" flood-color="#${svgColorHex(layer.shadowColor)}" flood-opacity="${layer.shadowOpacity.clamp(0.0, 1.0)}"/></filter>');
          }
          final imageFrame = layer.backgroundStrokeWidth > 0
              ? '<rect x="-${layer.backgroundStrokeWidth}" y="-${layer.backgroundStrokeWidth}" width="${160 + layer.backgroundStrokeWidth * 2}" height="${160 + layer.backgroundStrokeWidth * 2}" fill="#${svgColorHex(layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0.0, 1.0)))}"/>'
              : '';
          final imageOutline = layer.outlineWidth > 0
              ? '<rect x="0" y="0" width="160" height="160" fill="none" stroke="#${svgColorHex(layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0.0, 1.0)))}" stroke-width="${layer.outlineWidth}"/>'
              : '';
          elements.add('<g transform="$transform" opacity="$opacity"$imageFilter>$imageFrame<image x="0" y="0" width="160" height="160" preserveAspectRatio="xMidYMid meet" href="data:$mime;base64,${layer.imageData}"/>$imageOutline</g>');
        } else if (layer.kind == LayerKind.bezier) {
          if (layer.bezierNodes.isNotEmpty || layer.bezierPoints.isNotEmpty) {
            final commands = <String>[];
            if (layer.bezierNodes.isNotEmpty) {
              final nodes = layer.bezierNodes;
              final first = nodes.first.anchor * 180;
              commands.add('M ${first.dx.toStringAsFixed(2)} ${first.dy.toStringAsFixed(2)}');
              final segments = layer.bezierClosed ? nodes.length : nodes.length - 1;
              for (var index = 0; index < segments; index++) {
                final a = nodes[index], b = nodes[(index + 1) % nodes.length];
                final c1 = (a.anchor + a.outHandle) * 180;
                final c2 = (b.anchor + b.inHandle) * 180;
                final end = b.anchor * 180;
                commands.add('C ${c1.dx.toStringAsFixed(2)} ${c1.dy.toStringAsFixed(2)} ${c2.dx.toStringAsFixed(2)} ${c2.dy.toStringAsFixed(2)} ${end.dx.toStringAsFixed(2)} ${end.dy.toStringAsFixed(2)}');
              }
            } else {
              final points = layer.bezierPoints.map((point) => Offset(point.dx * 180, point.dy * 180)).toList();
              final first = points.first;
              commands.add('M ${first.dx.toStringAsFixed(2)} ${first.dy.toStringAsFixed(2)}');
              for (var index = 1; index < points.length; index++) {
                final previous = points[index - 1], current = points[index];
                final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
                commands.add('Q ${previous.dx.toStringAsFixed(2)} ${previous.dy.toStringAsFixed(2)} ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)}');
                if (index == points.length - 1) commands.add('Q ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)} ${current.dx.toStringAsFixed(2)} ${current.dy.toStringAsFixed(2)}');
              }
            }
            if (layer.bezierClosed && commands.isNotEmpty) commands.add('Z');
            for (final subpath in layer.bezierSubpaths) {
              if (subpath.length < 3) continue;
              final firstHole = subpath.first * 180;
              commands.add('M ${firstHole.dx.toStringAsFixed(2)} ${firstHole.dy.toStringAsFixed(2)}');
              for (final point in subpath.skip(1)) {
                final scaled = point * 180;
                commands.add('L ${scaled.dx.toStringAsFixed(2)} ${scaled.dy.toStringAsFixed(2)}');
              }
              commands.add('Z');
            }
            final fill = layer.bezierClosed ? '#${svgColorHex(layer.color)}' : 'none';
            final pathData = commands.join(' ');
            elements.add('<g transform="$transform" opacity="$opacity"><path d="$pathData" fill="$fill" fill-opacity="1" fill-rule="evenodd" stroke="#${svgColorHex(layer.color)}" stroke-width="${layer.bezierStrokeWidth}" stroke-linecap="round" stroke-linejoin="round"/></g>');
          }
        } else if (layer.kind == LayerKind.shape) {
          String fill = '#${svgColorHex(layer.color)}';
          if (layer.shapeGradientEnabled) {
            final gradientId = 'shape-gradient-${layer.id}';
            definitions.add(_svgGradientDefinition(gradientId, layer.gradientConfig, layer.gradientStart, layer.gradientEnd));
            fill = 'url(#$gradientId)';
          }
          final stroke = layer.shapeStrokeWidth > 0
              ? '#${svgColorHex(layer.shapeStrokeColor)}' : 'none';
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
      final background = '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#${svgColorHex(canvasBackgroundColors.first)}" stop-opacity="${canvasBackgroundColors.first.opacity}"/><stop offset="1" stop-color="#${svgColorHex(canvasBackgroundColors.last)}" stop-opacity="${canvasBackgroundColors.last.opacity}"/></linearGradient>';
      final defs = '<defs>$background${definitions.join()}</defs>';
      String backgroundImage = '';
      if (canvasBackgroundImageData != null) {
        final bytes = base64Decode(canvasBackgroundImageData!);
        final isJpeg = bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
        final isWebp = bytes.length >= 12 && String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
        final mime = isJpeg ? 'image/jpeg' : isWebp ? 'image/webp' : 'image/png';
        backgroundImage = '<image x="0" y="0" width="$canvasWidth" height="$canvasHeight" preserveAspectRatio="xMidYMid slice" href="data:$mime;base64,$canvasBackgroundImageData"/>';
      }
      final svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="$canvasWidth" height="$canvasHeight" viewBox="0 0 $canvasWidth $canvasHeight">$defs<rect width="$canvasWidth" height="$canvasHeight" fill="url(#bg)"/>$backgroundImage ${elements.join()}</svg>';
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
    final controller = TextEditingController(text: existing?.text ?? 'New text');
    final focusNode = FocusNode();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final availableHeight = (media.size.height - media.viewInsets.bottom - 28)
            .clamp(260.0, media.size.height * .90).toDouble();

        Widget actionButton({
          required Widget child,
          required VoidCallback onPressed,
          Color color = studioBlue,
          double? width,
        }) => SizedBox(
          width: width,
          height: 52,
          child: FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            ),
            child: child,
          ),
        );

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
          child: SizedBox(
            width: double.infinity,
            height: availableHeight,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                  child: Row(
                    children: [
                      actionButton(
                        width: 50,
                        child: const Text('Tt', style: TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white)),
                        onPressed: () => focusNode.requestFocus(),
                      ),
                      const SizedBox(width: 8),
                      actionButton(
                        width: 50,
                        color: studioAccent,
                        child: const Icon(Icons.delete_outline_rounded, size: 25),
                        onPressed: () {
                          if (existing != null) {
                            deleteLayer(existing.id);
                            Navigator.pop(dialogContext);
                          } else {
                            controller.clear();
                            focusNode.requestFocus();
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: FilledButton.styleFrom(
                              backgroundColor: studioBlue,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
                            ),
                            child: const Text('CANCEL', style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      actionButton(
                        width: 54,
                        color: studioAccent,
                        child: const Text('OK', style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                        onPressed: () {
                          final value = controller.text;
                          if (existing != null) {
                            if (existing.text != value) {
                              _recordHistory();
                              setState(() => existing.text = value);
                            }
                          } else if (value.trim().isNotEmpty) {
                            add(LayerKind.text);
                            final created = selected;
                            if (created != null) {
                              setState(() {
                                created.text = value;
                                created.name = 'Text';
                              });
                            }
                          }
                          _toolPanelSetState?.call(() {});
                          Navigator.pop(dialogContext);
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    expands: true,
                    minLines: null,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(
                      color: Color(0xFF111111),
                      fontSize: 25,
                      height: 1.25,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Type your text here',
                      hintStyle: TextStyle(color: Color(0xFF777777)),
                      filled: true,
                      fillColor: Colors.white,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.fromLTRB(12, 10, 12, 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      // Wait for the dialog's reverse transition to detach the editor before
      // disposing the objects still referenced by TextField and EditableText.
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        controller.dispose();
        focusNode.dispose();
      });
    });
  }

  void editShape() {
    final layer = selected;
    if (layer == null || layer.kind != LayerKind.shape) {
      toast('Select a shape to edit.');
      return;
    }
    setState(() {
      activeTab = 2;
      quickTool = null;
      inlineEditor = 'shape';
      showContextToolbar = true;
    });
  }


  Future<Color?> _pickGradientStopColor(Color initial) async {
    var hsv = HSVColor.fromColor(initial);
    var alpha = initial.opacity;
    final hexController = TextEditingController(
      text: '#${initial.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
    );
    try {
      return await showDialog<Color>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) {
          final current = hsv.withAlpha(alpha).toColor();
          final size = MediaQuery.sizeOf(context);
          final wheelSize = math.min(size.width - 92, 270.0).clamp(170.0, 270.0).toDouble();
          return Dialog(
            backgroundColor: Colors.white,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('COLOR THEORY', style: TextStyle(color: Color(0xFF292929), fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  Container(width: 48, height: 48, decoration: BoxDecoration(color: current, shape: BoxShape.circle, border: Border.all(color: Colors.black26))),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: wheelSize,
                    height: wheelSize,
                    child: GestureDetector(
                      onPanDown: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize), (h, s) {
                        refresh(() { hsv = hsv.withHue(h).withSaturation(s); hexController.text = '#${hsv.withAlpha(alpha).toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'; });
                      }),
                      onPanUpdate: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize), (h, s) {
                        refresh(() { hsv = hsv.withHue(h).withSaturation(s); hexController.text = '#${hsv.withAlpha(alpha).toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'; });
                      }),
                      child: CustomPaint(painter: _ColorWheelPainter(hue: hsv.hue, saturation: hsv.saturation)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      key: const ValueKey('gradient-stop-pure-black'),
                      avatar: const CircleAvatar(
                        radius: 9,
                        backgroundColor: Color(0xFF000000),
                        foregroundColor: Colors.white,
                        child: Icon(Icons.check, size: 11),
                      ),
                      label: const Text('BLACK  #000000'),
                      onPressed: () {
                        const black = Color(0xFF000000);
                        refresh(() {
                          hsv = HSVColor.fromColor(black);
                          alpha = 1;
                          hexController.text = '#000000';
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: hexController,
                    style: const TextStyle(color: Color(0xFF333333)),
                    decoration: const InputDecoration(labelText: 'HEX colour', labelStyle: TextStyle(color: Color(0xFF666666))),
                    onSubmitted: (value) {
                      final raw = value.trim().replaceAll('#', '');
                      final parsed = int.tryParse(raw, radix: 16);
                      if (parsed != null && (raw.length == 6 || raw.length == 8)) {
                        final color = raw.length == 6 ? Color(0xFF000000 | parsed) : Color(parsed);
                        refresh(() { hsv = HSVColor.fromColor(color); alpha = color.opacity; });
                      }
                    },
                  ),
                  Row(children: [
                    const SizedBox(width: 55, child: Text('Opacity', style: TextStyle(color: Color(0xFF444444), fontSize: 11))),
                    Expanded(child: Slider(value: alpha.clamp(0.0, 1.0).toDouble(), onChanged: (v) => refresh(() => alpha = v))),
                    Text('${(alpha * 100).round()}%', style: const TextStyle(color: Color(0xFF444444), fontSize: 11)),
                  ]),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: () => Navigator.pop(dialogContext, hsv.withAlpha(alpha).toColor()), child: const Text('APPLY')),
                  ]),
                ]),
              ),
            ),
          );
        }),
      );
    } finally {
      hexController.dispose();
    }
  }

  Future<void> _openAdvancedGradientEditor(DesignLayer layer) async {
    _recordHistory();
    final previousConfig = layer.gradientConfig?.copy();
    final previousStart = layer.gradientStart;
    final previousEnd = layer.gradientEnd;
    final previousStartOpacity = layer.gradientStartOpacity;
    final previousEndOpacity = layer.gradientEndOpacity;
    final previousTextEnabled = layer.gradientEnabled;
    final previousShapeEnabled = layer.shapeGradientEnabled;
    final initial = previousConfig ?? StudioGradientConfig(stops: [
      StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
      StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
    ]);
    void applyPreview(StudioGradientConfig config) {
      if (!mounted) return;
      _updateToolPanel(() {
        layer.gradientConfig = config;
        if (layer.kind == LayerKind.text || layer.kind == LayerKind.image || layer.kind == LayerKind.bezier) {
          layer.gradientEnabled = true;
        }
        if (layer.kind == LayerKind.shape) layer.shapeGradientEnabled = true;
        layer.gradientStart = config.stops.first.color;
        layer.gradientEnd = config.stops.last.color;
        layer.gradientStartOpacity = config.stops.first.color.opacity;
        layer.gradientEndOpacity = config.stops.last.color.opacity;
      });
    }
    final result = await showStudioGradientEditor(
      context: context,
      initial: initial,
      pickColor: _pickGradientStopColor,
      onPreview: applyPreview,
    );
    if (!mounted) return;
    if (result == null) {
      _updateToolPanel(() {
        layer.gradientConfig = previousConfig;
        layer.gradientStart = previousStart;
        layer.gradientEnd = previousEnd;
        layer.gradientStartOpacity = previousStartOpacity;
        layer.gradientEndOpacity = previousEndOpacity;
        layer.gradientEnabled = previousTextEnabled;
        layer.shapeGradientEnabled = previousShapeEnabled;
      });
      return;
    }
    applyPreview(result);
  }

  void _showColorStudio({
    required Color initialColor,
    required ValueChanged<Color> onColor,
    ValueChanged<List<Color>>? onGradient,
    bool forBackground = false,
    bool startWithGradient = false,
  }) {
    final hsv = HSVColor.fromColor(initialColor);
    setState(() {
      _colorStudioColor = initialColor;
      _colorStudioStart = initialColor;
      _colorStudioEnd = hsv.withHue((hsv.hue + 115) % 360).toColor();
      _colorStudioHue = hsv.hue;
      _colorStudioSaturation = hsv.saturation;
      _colorStudioBrightness = hsv.value;
      _colorStudioOpacity = initialColor.opacity;
      _colorStudioActiveStop = 0;
      _colorStudioTab = startWithGradient ? 1 : 0;
      _colorTheoryOpen = false;
      _colorStudioForBackground = forBackground;
      _colorStudioReturnEditor = inlineEditor;
      if (forBackground) activeTab = 0;
      _inlineColorChanged = onColor;
      _inlineGradientChanged = onGradient;
      quickTool = null;
      inlineEditor = 'colorStudio';
      showContextToolbar = true;
    });
  }

  void _showWheelColorPicker({
    required Color initialColor,
    required ValueChanged<Color> onColor,
    ValueChanged<List<Color>>? onGradient,
    bool startWithGradient = false,
  }) {
    showDialog<Color>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final startHsv = HSVColor.fromColor(initialColor);
        double hue = startHsv.hue, saturation = startHsv.saturation;
        double brightness = startHsv.value, opacity = initialColor.opacity;
        bool editingHex = false;
        final hexController = TextEditingController(
          text: '#${initialColor.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
        );
        Color draft() => HSVColor.fromAHSV(opacity, hue, saturation, brightness).toColor();
        void syncHex(Color c) {
          hexController.text = '#${c.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
        }
        return StatefulBuilder(builder: (context, refresh) {
          final current = draft();
          final size = MediaQuery.of(context).size;
          final wheelSize = math.min(size.width - 86, size.height * .39).clamp(190.0, 330.0).toDouble();
          Widget gradientSlider(double value, double min, double max, List<Color> colors,
              ValueChanged<double> changed, {bool checkerboard = false}) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: SizedBox(height: 42, child: Stack(alignment: Alignment.center, children: [
              Positioned(left: 12, right: 12, child: Container(
                height: 22,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFF999999), width: 1.2),
                ),
                child: Stack(fit: StackFit.expand, children: [
                  if (checkerboard)
                    CustomPaint(painter: _TransparencyCheckerboardPainter(color: colors.last)),
                  if (!checkerboard)
                    DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: colors))),
                ]),
              )),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 22, activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent, thumbColor: Colors.white,
                  overlayColor: Colors.transparent,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
                ),
                child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max,
                  onChanged: changed),
              ),
            ])));
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 620, maxHeight: size.height * .9),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 68,
                    height: 68,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black38, width: 1.5),
                    ),
                    child: Stack(fit: StackFit.expand, children: [
                      CustomPaint(
                        painter: _TransparencyCheckerboardPainter(
                          color: current,
                          showRamp: false,
                        ),
                      ),
                      ColoredBox(color: current),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Container(height: 52, padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: const Color(0xFFF5F5F5),
                      border: Border.all(color: const Color(0xFFD7D7D7))),
                    child: Row(children: [
                      Expanded(child: editingHex
                        ? TextField(controller: hexController, autofocus: true,
                            style: const TextStyle(color: Color(0xFF555555), fontSize: 14),
                            decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: '#RRGGBB'),
                            onSubmitted: (value) {
                              final raw = value.trim().replaceAll('#', '');
                              if (raw.length == 6 || raw.length == 8) {
                                final parsed = int.tryParse(raw, radix: 16);
                                if (parsed != null) {
                                  final c = raw.length == 6 ? Color(0xFF000000 | parsed) : Color(parsed);
                                  final hsv = HSVColor.fromColor(c);
                                  refresh(() { hue=hsv.hue; saturation=hsv.saturation; brightness=hsv.value; opacity=c.opacity; editingHex=false; });
                                }
                              }
                            })
                        : Text(
                          '#${current.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}  -  (${current.alpha},${current.red},${current.green},${current.blue})',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF666666), fontSize: 13))),
                      IconButton(tooltip: 'Sample selected layer colour',
                        onPressed: () {
                          final c = selected?.color ?? initialColor;
                          final hsv = HSVColor.fromColor(c);
                          refresh(() { hue=hsv.hue; saturation=hsv.saturation; brightness=hsv.value; opacity=c.opacity; syncHex(c); });
                        },
                        icon: const Icon(Icons.colorize, color: Colors.white),
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF707070))),
                      IconButton(tooltip: 'Edit hexadecimal colour',
                        onPressed: () => refresh(() => editingHex = !editingHex),
                        icon: const Icon(Icons.edit, color: Colors.white),
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF707070))),
                    ])),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('color-theory-transparent'),
                    onPressed: () => refresh(() {
                      // PixelLab-style transparent choice: preserve a true zero
                      // alpha value and let the normal OK/apply callback commit it.
                      opacity = 0;
                      syncHex(draft());
                    }),
                    icon: const Icon(Icons.grid_on, size: 17),
                    label: const Text('TRANSPARENT'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF333333),
                      side: BorderSide(
                        color: opacity == 0 ? const Color(0xFF008577) : const Color(0xFFB8B8B8),
                        width: opacity == 0 ? 2 : 1,
                      ),
                      backgroundColor: opacity == 0 ? const Color(0xFFE4F4F1) : Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  if (opacity == 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text('TRANSPARENT SELECTED',
                        key: ValueKey('color-theory-transparent-selected'),
                        style: TextStyle(color: Color(0xFF008577), fontSize: 10,
                          fontWeight: FontWeight.w800, letterSpacing: .5)),
                    ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      ActionChip(
                        key: const ValueKey('color-picker-pure-black'),
                        avatar: const CircleAvatar(
                          backgroundColor: Color(0xFF000000),
                          child: Icon(Icons.check, color: Colors.white, size: 13),
                        ),
                        label: const Text('BLACK  #000000'),
                        onPressed: () => refresh(() {
                          hue = 0;
                          saturation = 0;
                          brightness = 0;
                          opacity = 1;
                          syncHex(const Color(0xFF000000));
                        }),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onPanDown: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize),
                      (h,s) => refresh(() { hue=h; saturation=s; syncHex(draft()); })),
                    onPanUpdate: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize),
                      (h,s) => refresh(() { hue=h; saturation=s; syncHex(draft()); })),
                    child: SizedBox(width: wheelSize, height: wheelSize,
                      child: CustomPaint(painter: _ColorWheelPainter(hue: hue, saturation: saturation))),
                  ),
                  const SizedBox(height: 12),
                  gradientSlider(hue, 0, 360, const [
                    Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
                    Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF),
                    Color(0xFFFF0000),
                  ], (v) => refresh(() { hue=v; syncHex(draft()); })),
                  gradientSlider(brightness, 0, 1,
                    [Colors.black, HSVColor.fromAHSV(1, hue, saturation, 1).toColor()],
                    (v) => refresh(() { brightness=v; syncHex(draft()); })),
                  gradientSlider(opacity, 0, 1,
                    [current.withValues(alpha: 0), current.withValues(alpha: 1)],
                    (v) => refresh(() { opacity=v; syncHex(draft()); }),
                    checkerboard: true),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('CANCEL', style: TextStyle(color: Color(0xFF008577)))),
                    const SizedBox(width: 18),
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(draft()),
                      child: const Text('OK', style: TextStyle(color: Color(0xFF008577), fontWeight: FontWeight.w700))),
                  ]),
                ]),
              ),
            ),
          );
        });
      },
    ).then((picked) {
      if (picked == null) return;
      if (startWithGradient && onGradient != null) {
        onGradient([picked, _colorStudioEnd]);
      } else {
        onColor(picked);
      }
    });
  }

  void _updateColorWheel(Offset point, Size size, void Function(double, double) update) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = point - center;
    final radius = size.width / 2;
    final angle = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
    update(angle, (delta.distance / radius).clamp(0.0, 1.0).toDouble());
  }

  Widget _buildInlineColorStudio() {
    final palette = <Color>[
      ...List<Color>.generate(48, (i) {
        final row = i ~/ 8;
        final col = i % 8;
        return HSVColor.fromAHSV(
          1,
          (col * 43.0 + row * 17.0) % 360,
          (.48 + row * .075).clamp(.0, 1.0),
          (.48 + col * .065).clamp(.0, 1.0),
        ).toColor();
      }),
      const Color(0xFF000000),
    ];
    const gradientPresets = <List<Color>>[
      [Color(0xFF00E5FF), Color(0xFFB000FF)],
      [Color(0xFFFF4D9D), Color(0xFFFFD166)],
      [Color(0xFF00F5A0), Color(0xFFE34B55)],
      [Color(0xFF7B2FF7), Color(0xFFF107A3)],
      [Color(0xFFFC466B), Color(0xFF3F5EFB)],
      [Color(0xFFB8F2E6), Color(0xFFFFC6FF)],
      [Color(0xFFFF6B35), Color(0xFF2EC4B6)],
      [Color(0xFF3A0CA3), Color(0xFF4CC9F0)],
      [Color(0xFF000000), Color(0xFFFFFFFF)],
      [Color(0xFF000000), Color(0xFFB313F3)],
      [Color(0x00000000), Color(0xFF000000)],
    ];

    Color getActiveStop() => _colorStudioActiveStop == 0
        ? _colorStudioStart : _colorStudioEnd;

    void applyColor(Color color) {
      final hsv = HSVColor.fromColor(color);
      setState(() {
        _colorStudioColor = color;
        _colorStudioHue = hsv.hue;
        _colorStudioSaturation = hsv.saturation;
        _colorStudioBrightness = hsv.value;
        _colorStudioOpacity = color.opacity;
      });
      _inlineColorChanged?.call(color);
    }

    void applyGradient(List<Color> colors) {
      if (_inlineGradientChanged == null || colors.length < 2) return;
      setState(() {
        _colorStudioStart = colors[0];
        _colorStudioEnd = colors[1];
        _colorStudioActiveStop = 0;
        _colorStudioOpacity = colors[0].opacity;
      });
      _inlineGradientChanged?.call(List<Color>.from(colors));
    }

    void applyStopColor(Color color) {
      // The wheel picker already returns the chosen colour with its selected
      // alpha. Do not replace that alpha with the previous slider value here:
      // doing so made transparent gradient stops look correct in the picker
      // but remain opaque on the canvas after pressing OK.
      final adjusted = color;
      final start = _colorStudioActiveStop == 0 ? adjusted : _colorStudioStart;
      final end = _colorStudioActiveStop == 1 ? adjusted : _colorStudioEnd;
      setState(() {
        if (_colorStudioActiveStop == 0) {
          _colorStudioStart = adjusted;
        } else {
          _colorStudioEnd = adjusted;
        }
        final hsv = HSVColor.fromColor(adjusted);
        _colorStudioHue = hsv.hue;
        _colorStudioSaturation = hsv.saturation;
        _colorStudioBrightness = hsv.value;
        _colorStudioOpacity = adjusted.opacity;
      });
      _inlineGradientChanged?.call([start, end]);
    }

    void updateOpacity(double value) {
      final opacity = value.clamp(0.0, 1.0).toDouble();
      setState(() {
        _colorStudioOpacity = opacity;
        if (_colorStudioTab == 0) {
          _colorStudioColor = _colorStudioColor.withValues(alpha: opacity);
        } else {
          // Gradient opacity is a shared control: moving it to either end
          // updates BOTH stops so the gradient can become fully solid again.
          _colorStudioStart = _colorStudioStart.withValues(alpha: opacity);
          _colorStudioEnd = _colorStudioEnd.withValues(alpha: opacity);
        }
      });
      if (_colorStudioTab == 0) {
        _inlineColorChanged?.call(_colorStudioColor);
      } else {
        _inlineGradientChanged?.call([
          _colorStudioStart,
          _colorStudioEnd,
        ]);
      }
    }

    void updateTheory({double? hue, double? saturation, double? brightness}) {
      setState(() {
        if (hue != null) _colorStudioHue = hue;
        if (saturation != null) _colorStudioSaturation = saturation;
        if (brightness != null) _colorStudioBrightness = brightness;
        final adjusted = HSVColor.fromAHSV(
          _colorStudioOpacity,
          _colorStudioHue,
          _colorStudioSaturation,
          _colorStudioBrightness,
        ).toColor();
        if (_colorStudioTab == 0) {
          _colorStudioColor = adjusted;
        } else if (_colorStudioActiveStop == 0) {
          _colorStudioStart = adjusted;
        } else {
          _colorStudioEnd = adjusted;
        }
      });
      if (_colorStudioTab == 0) {
        _inlineColorChanged?.call(_colorStudioColor);
      } else {
        _inlineGradientChanged?.call([_colorStudioStart, _colorStudioEnd]);
      }
    }

    Widget swatch(Color color, VoidCallback onTap, {bool selected = false}) =>
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 25,
            height: 25,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? studioAccent : Colors.white38,
                width: selected ? 2.5 : 1,
              ),
            ),
          ),
        );

    Widget theorySlider(
      String label,
      double value,
      double min,
      double max,
      ValueChanged<double> onChanged,
    ) => SizedBox(
      height: 25,
      child: Row(
        children: [
          SizedBox(
            width: 43,
            child: Text(label, style: const TextStyle(color: studioMuted, fontSize: 9)),
          ),
          Expanded(
            child: Slider(
              min: min,
              max: max,
              value: value.clamp(min, max).toDouble(),
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              value.round().toString(),
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white, fontSize: 9),
            ),
          ),
        ],
      ),
    );

    final title = _colorStudioForBackground ? 'BACKGROUND COLOR' : 'OBJECT COLOR';
    return Container(
      height: _colorTheoryOpen ? 232 : 158,
      color: studioPanel,
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 6),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 22,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: studioBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 28, height: 24),
                  tooltip: 'Close color studio',
                  onPressed: () => setState(() {
                    inlineEditor = _colorStudioReturnEditor;
                    _colorStudioReturnEditor = null;
                    _inlineColorChanged = null;
                    _inlineGradientChanged = null;
                    _colorTheoryOpen = false;
                  }),
                  icon: const Icon(Icons.close, size: 17, color: studioMuted),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 31,
            child: Row(
              children: [
                Expanded(
                  child: _colorModeButton(
                    'COLOR',
                    _colorStudioTab == 0,
                    () => setState(() => _colorStudioTab = 0),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _colorModeButton(
                    'GRADIENT',
                    _colorStudioTab == 1,
                    _inlineGradientChanged == null
                        ? () => toast('Gradient is not available for this object.')
                        : () => setState(() => _colorStudioTab = 1),
                  ),
                ),
                const SizedBox(width: 5),
                SizedBox(
                  width: 31,
                  height: 31,
                  child: IconButton(
                    tooltip: 'Open Color Theory',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    onPressed: () => _showWheelColorPicker(
                      initialColor: _colorStudioTab == 0 ? _colorStudioColor : getActiveStop(),
                      onColor: _colorStudioTab == 0 ? applyColor : applyStopColor,
                      onGradient: applyGradient,
                    ),
                    icon: const Icon(Icons.add_circle_outline, color: studioAccent, size: 23),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 34,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _colorStudioTab == 0
                    ? [
                        for (final color in palette)
                          swatch(
                            color,
                            () => applyColor(color),
                            selected: color.value == _colorStudioColor.value,
                          ),
                      ]
                    : [
                        for (final colors in gradientPresets)
                          GestureDetector(
                            onTap: () => applyGradient(colors),
                            child: Container(
                              width: 62,
                              height: 27,
                              margin: const EdgeInsets.only(right: 7),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: colors),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: studioBorder),
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        for (final color in palette)
                          swatch(
                            color,
                            () => applyStopColor(color),
                            selected: color.value == getActiveStop().value,
                          ),
                      ],
              ),
            ),
          ),
          if (_colorStudioTab == 1 && _inlineGradientChanged != null)
            SizedBox(
              height: 25,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _colorStudioActiveStop = 0;
                        final hsv = HSVColor.fromColor(_colorStudioStart);
                        _colorStudioHue = hsv.hue;
                        _colorStudioSaturation = hsv.saturation;
                        _colorStudioBrightness = hsv.value;
                        _colorStudioOpacity = _colorStudioStart.opacity;
                      }),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: _colorStudioActiveStop == 0 ? studioAccent : studioBorder),
                      ),
                      child: const Text('START STOP', style: TextStyle(fontSize: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _colorStudioActiveStop = 1;
                        final hsv = HSVColor.fromColor(_colorStudioEnd);
                        _colorStudioHue = hsv.hue;
                        _colorStudioSaturation = hsv.saturation;
                        _colorStudioBrightness = hsv.value;
                        _colorStudioOpacity = _colorStudioEnd.opacity;
                      }),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: _colorStudioActiveStop == 1 ? studioAccent : studioBorder),
                      ),
                      child: const Text('END STOP', style: TextStyle(fontSize: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 26,
                    height: 20,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [_colorStudioStart, _colorStudioEnd]),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: 25,
            child: Row(
              children: [
                const SizedBox(
                  width: 61,
                  child: Text('OPACITY', style: TextStyle(color: studioMuted, fontSize: 9, letterSpacing: .5)),
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 1,
                    value: _colorStudioOpacity.clamp(0.0, 1.0).toDouble(),
                    onChanged: updateOpacity,
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text(
                    (_colorStudioOpacity * 100).round().toString() + '%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
          if (_colorTheoryOpen) ...[
            theorySlider('HUE', _colorStudioHue, 0, 360, (value) => updateTheory(hue: value)),
            theorySlider('SAT', _colorStudioSaturation * 100, 0, 100,
                (value) => updateTheory(saturation: value / 100)),
            theorySlider('LIGHT', _colorStudioBrightness * 100, 0, 100,
                (value) => updateTheory(brightness: value / 100)),
          ],
        ],
      ),
    );
  }


  Widget _colorModeButton(String label, bool selected, VoidCallback tap) => InkWell(
    onTap: tap, borderRadius: BorderRadius.circular(10),
    child: Container(height: 38, alignment: Alignment.center,
      decoration: BoxDecoration(color: selected ? studioBlue.withValues(alpha: .2) : studioSurface,
        borderRadius: BorderRadius.circular(10), border: Border.all(color: selected ? studioBlue : studioBorder)),
      child: Text(label, style: TextStyle(color: selected ? Colors.white : studioMuted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .8))),
  );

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
      Color(0xFF111113), Color(0xFFB313F3), Color(0xFFED21D3),
      Color(0xFFF4F1EA), Color(0xFF100B26), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF302044), Color(0xFFC8BDD8), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF100B26),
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
      backgroundColor: const Color(0xFF100B26),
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
      backgroundColor: const Color(0xFF100B26),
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

  // Kept as a reusable legacy layer presentation; editor now uses the dock.
  // ignore: unused_element
  Widget _buildFloatingLayersPanel() => Positioned(
    top: 10, right: 10,
    child: Material(
      color: const Color(0xF21B1E25), elevation: 14,
      borderRadius: BorderRadius.circular(14), clipBehavior: Clip.antiAlias,
      child: SizedBox(width: 224, child: Column(mainAxisSize: MainAxisSize.min, children: [
        fw.Padding(padding: const EdgeInsets.fromLTRB(12, 7, 6, 7), child: Row(children: [
          const Icon(Icons.layers_rounded, color: studioAccent, size: 17),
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
    setState(() {
      layers.clear();
      selectedId = -1;
      selectedIds.clear();
      groupedIds.clear();
      nextId = 1;
      projectTitle = 'Untitled design';
      showContextToolbar = false;
      inlineEditor = null;
    });
  }

  void _openDesignDna() {
    final snapshots = _creativeSnapshots();
    final report = const DesignDnaAnalyzer().analyze(
      objects: snapshots,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      backgroundArgb: canvasBackgroundColors.isEmpty
          ? 0xFFFFFFFF
          : canvasBackgroundColors.first.value,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191719),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .82,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.auto_awesome, color: studioBlue),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('DESIGN DNA',
                    style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1))),
                  IconButton(onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close)),
                ]),
                Text('Composition analysis • ${report.visibleObjectCount} visible objects',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 14),
                Row(children: [
                  Container(width: 72, height: 72,
                    decoration: BoxDecoration(
                      border: Border.all(color: studioBlue, width: 2),
                      shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('${report.overallScore}',
                      style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 14),
                  const Expanded(child: Text(
                    'Design quality indicators are based on measurable layout checks. This score is not a measure of creativity or artistic talent.',
                    style: TextStyle(color: Colors.white70, fontSize: 12))),
                ]),
                const SizedBox(height: 16),
                const Text('CATEGORY SCORES',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                ...report.categoryScores.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(children: [
                    SizedBox(width: 104, child: Text(entry.key.name.toUpperCase(),
                      style: const TextStyle(fontSize: 10, color: Colors.white70))),
                    Expanded(child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: entry.value / 100,
                        minHeight: 6, backgroundColor: Colors.white12,
                        color: entry.value >= 80 ? studioBlue : const Color(0xFFD58B45)))),
                    SizedBox(width: 34, child: Text('${entry.value}',
                      textAlign: TextAlign.end, style: const TextStyle(fontSize: 11))),
                  ]),
                )),
                const SizedBox(height: 8),
                Text('FINDINGS (${report.issues.length})',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                Expanded(child: report.issues.isEmpty
                  ? const Center(child: Text('No measurable issues found in the current checks.',
                      style: TextStyle(color: Colors.white60)))
                  : ListView.separated(
                      itemCount: report.issues.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                      itemBuilder: (context, index) {
                        final issue = report.issues[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.insights, color: studioBlue),
                          title: Text(issue.title, style: const TextStyle(fontSize: 13)),
                          subtitle: Text('${issue.explanation}\\nSuggested: ${issue.recommendation}',
                            style: const TextStyle(fontSize: 11, color: Colors.white60)),
                        );
                      },
                    )),
                const Text('Local deterministic analysis • no external AI service used',
                  style: TextStyle(fontSize: 10, color: Colors.white38)),
              ],
            ),
          ),
        ),
      ),
    );
  }


  List<CreativeObjectSnapshot> _creativeSnapshots() {
    return layers.map((layer) {
      final isText = layer.kind == LayerKind.text;
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final painter = TextPainter(
        text: TextSpan(text: displayText, style: TextStyle(
          fontSize: layer.fontSize, fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
          fontFamily: layer.fontFamily, letterSpacing: layer.letterSpacing)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: canvasWidth.toDouble());
      final width = isText
          ? ((painter.width + 10 + (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0)) * layer.scale * layer.widthScale / canvasWidth).clamp(.015, 1.0).toDouble()
          : ((layer.kind == LayerKind.shape ? 112.0 : layer.kind == LayerKind.image ? 160.0 : 180.0) * layer.scale * layer.widthScale / canvasWidth).clamp(.015, 1.0).toDouble();
      final height = isText
          ? ((painter.height + 10 + (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0)) * layer.scale / canvasHeight).clamp(.015, 1.0).toDouble()
          : ((layer.kind == LayerKind.shape ? 112.0 : layer.kind == LayerKind.image ? 160.0 : 180.0) * layer.scale / canvasHeight).clamp(.015, 1.0).toDouble();
      return CreativeObjectSnapshot(
        id: layer.id, name: layer.name, kind: layer.kind.name,
        left: isText ? layer.x - width / 2 : layer.x,
        top: isText ? layer.y - height / 2 : layer.y,
        width: width, height: height, colorArgb: layer.color.value,
        text: layer.text, fontSize: layer.fontSize,
        visible: layer.visible, locked: layer.locked,
      );
    }).toList(growable: false);
  }

  void _openDesignEcho() {
    final variants = const DesignEchoEngine().generate(_creativeSnapshots());
    if (variants.isEmpty) { toast('Add visible objects before generating composition alternatives.'); return; }
    var active = 0;
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.auto_awesome_mosaic, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('DESIGN ECHO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              const Text('Explore editable composition alternatives. Your current artwork stays untouched until Apply.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              Expanded(child: ListView(children: [
                for (var i = 0; i < variants.length; i++)
                  Card(color: active == i ? studioSurface : const Color(0xFF202024),
                    child: ListTile(
                      leading: Icon(active == i ? Icons.radio_button_checked : Icons.radio_button_off, color: studioBlue),
                      title: Text(variants[i].name),
                      subtitle: Text(variants[i].description, style: const TextStyle(fontSize: 11, color: Colors.white60)),
                      onTap: () => setSheetState(() => active = i),
                    )),
              ])),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () {
                  final chosen = variants[active];
                  _recordHistory();
                  setState(() {
                    for (final object in chosen.objects) {
                      final matches = layers.where((layer) => layer.id == object.id).toList();
                      if (matches.isEmpty) continue;
                      final target = matches.first;
                      if (target.locked) continue;
                      target.x = target.kind == LayerKind.text ? object.left + object.width / 2 : object.left;
                      target.y = target.kind == LayerKind.text ? object.top + object.height / 2 : object.top;
                    }
                  });
                  Navigator.pop(sheetContext);
                  toast('Design Echo composition applied. Use Undo to restore the previous layout.');
                },
                icon: const Icon(Icons.check), label: const Text('Apply editable composition'),
              )),
            ],
          )),
        )),
      ),
    );
  }

  void _openVoidArchitect() {
    final report = const VoidArchitectEngine().analyze(_creativeSnapshots());
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .68,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.crop_free, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('VOID ARCHITECT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              Text('Approximate occupied bounding-box area: ' + (report.occupiedRatio * 100).toStringAsFixed(1) + '%',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              const Text('LARGEST CLEAR REGIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 8),
              Expanded(child: report.regions.isEmpty
                ? const Center(child: Text('No clear region large enough was found.'))
                : ListView.separated(itemCount: report.regions.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                    itemBuilder: (_, i) {
                      final r = report.regions[i];
                      return ListTile(
                        leading: const Icon(Icons.space_dashboard_outlined, color: studioBlue),
                        title: Text('Clear zone ' + (i + 1).toString()),
                        subtitle: Text('Left ' + (r.left * 100).toStringAsFixed(0) + '% · Top ' +
                          (r.top * 100).toStringAsFixed(0) + '% · ' + (r.width * 100).toStringAsFixed(0) +
                          '% × ' + (r.height * 100).toStringAsFixed(0) + '% of artboard'),
                        trailing: Text((r.area * 100).toStringAsFixed(1) + '%', style: const TextStyle(color: studioBlue)),
                      );
                    })),
              const Text('Clear zones are geometric estimates from object bounds, not pixel-level segmentation.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openObjectDna() {
    final objects = _creativeSnapshots();
    final report = const ObjectDnaEngine().analyze(objects);
    final names = {for (final o in objects) o.id: o.name};
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .7,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.hub_outlined, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('OBJECT DNA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              Text(report.relationships.length.toString() + ' relationships · ' +
                report.isolatedObjectIds.length.toString() + ' isolated objects',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 10),
              Expanded(child: ListView(children: [
                for (final relation in report.relationships)
                  ListTile(
                    dense: true, leading: const Icon(Icons.link, color: studioBlue),
                    title: Text((names[relation.firstId] ?? 'Object') + ' ↔ ' + (names[relation.secondId] ?? 'Object')),
                    subtitle: Text(relation.type),
                    trailing: Text((relation.strength * 100).round().toString() + '%'),
                    onTap: () {
                      selectLayer(relation.firstId);
                      setState(() => selectedIds..clear()..addAll([relation.firstId, relation.secondId]));
                    },
                  ),
                if (report.isolatedObjectIds.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.circle_outlined, color: Colors.white54),
                    title: const Text('Unconnected objects'),
                    subtitle: Text(report.isolatedObjectIds.map((id) => names[id] ?? 'Object').join(', ')),
                  ),
                if (report.relationships.isEmpty && report.isolatedObjectIds.isEmpty)
                  const ListTile(title: Text('No visible objects to relate.')),
              ])),
              const Text('Relationships are inferred from overlap, shared axes and normalized proximity.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openFocusPath() {
    final report = const FocusPathEngine().analyze(
      _creativeSnapshots(),
      backgroundArgb: canvasBackgroundColors.isEmpty ? 0xFFFFFFFF : canvasBackgroundColors.first.value,
    );
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .68,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.route, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('FOCUS PATH', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              const Text('Estimated visual attention order, from strongest to weakest.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              Expanded(child: report.targets.isEmpty
                ? const Center(child: Text('Add visible objects to analyze visual attention.'))
                : ListView.separated(itemCount: report.targets.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                    itemBuilder: (_, i) {
                      final item = report.targets[i];
                      return ListTile(
                        leading: CircleAvatar(radius: 15, backgroundColor: studioSurface,
                          child: Text((i + 1).toString(), style: const TextStyle(color: studioBlue, fontSize: 12))),
                        title: Text(item.name),
                        subtitle: Text(item.reason + ' · center ' +
                          (item.centerX * 100).round().toString() + '%, ' +
                          (item.centerY * 100).round().toString() + '%'),
                        trailing: Text((item.score * 100).round().toString() + '%'),
                        onTap: () { selectLayer(item.objectId); Navigator.pop(sheetContext); },
                      );
                    })),
              const Text('Attention is a heuristic based on area, position, contrast and text signal; it is not eye-tracking data.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openFormulaZero() {
    final shapeCount = layers.where((layer) => selectedIds.contains(layer.id) && layer.kind == LayerKind.shape).length;
    showModalBottomSheet<void>(context: context, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.polyline, color: studioBlue),
              const SizedBox(width: 10),
              const Expanded(child: Text('FORMULA ZERO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
            ]),
            Text(shapeCount.toString() + ' selected shape objects · Boolean operations create a new editable Bezier layer.',
              style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 12),
            for (final entry in <MapEntry<String, ui.PathOperation>>[
              MapEntry('Union', ui.PathOperation.union),
              MapEntry('Intersect', ui.PathOperation.intersect),
              MapEntry('Subtract', ui.PathOperation.difference),
              MapEntry('Exclusive OR', ui.PathOperation.xor),
            ])
              ListTile(
                dense: true, leading: const Icon(Icons.merge_type, color: studioBlue),
                title: Text(entry.key),
                onTap: () { Navigator.pop(sheetContext); _applyFormulaZero(entry.value, entry.key); },
              ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.gesture, color: studioBlue),
              title: const Text('Draw gesture → Bezier geometry'),
              subtitle: const Text('Sketch a path with your finger, then simplify and create editable nodes.'),
              onTap: () { Navigator.pop(sheetContext); _openGestureGeometry(); },
            ),
          ]),
      )));
  }

  ui.Path _formulaShapePath(DesignLayer layer) {
    final width = 112 * layer.scale * layer.widthScale / canvasWidth;
    final height = 112 * layer.scale / canvasHeight;
    final rect = Rect.fromLTWH(layer.x, layer.y, width, height);

    ui.Path rotated(ui.Path source) {
      if (layer.rotation == 0) return source;
      final cosine = math.cos(layer.rotation);
      final sine = math.sin(layer.rotation);
      final center = rect.center;
      final translateX = center.dx - cosine * center.dx + sine * center.dy;
      final translateY = center.dy - sine * center.dx - cosine * center.dy;
      return source.transform(Float64List.fromList([
        cosine, sine, 0, 0,
        -sine, cosine, 0, 0,
        0, 0, 1, 0,
        translateX, translateY, 0, 1,
      ]));
    }

    final path = ui.Path();
    if (layer.shapeType == 'Circle') {
      path.addOval(Rect.fromCenter(
        center: rect.center,
        width: 112 * layer.scale * .92 * layer.widthScale / canvasWidth,
        height: 112 * layer.scale * .92 / canvasHeight,
      ));
      return rotated(path);
    }
    if (layer.shapeType == 'Triangle' || layer.shapeType == 'Star' || layer.shapeType == 'Polygon') {
      final count = layer.shapeType == 'Triangle' ? 3 : layer.shapeType == 'Star' ? 10 : 6;
      final radiusX = 112 * layer.scale * .46 * layer.widthScale / canvasWidth;
      final radiusY = 112 * layer.scale * .46 / canvasHeight;
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / count;
        final inner = layer.shapeType == 'Star' && i.isOdd;
        final factor = inner ? .21 / .46 : 1.0;
        final point = Offset(
          rect.center.dx + radiusX * factor * math.cos(angle),
          rect.center.dy + radiusY * factor * math.sin(angle),
        );
        if (i == 0) { path.moveTo(point.dx, point.dy); }
        else { path.lineTo(point.dx, point.dy); }
      }
      path.close();
      return rotated(path);
    }
    path.addRect(rect);
    return rotated(path);
  }

  void _applyFormulaZero(ui.PathOperation operation, String label) {
    final selectedShapes = layers.where((layer) =>
      selectedIds.contains(layer.id) && layer.kind == LayerKind.shape && layer.visible).toList();
    if (selectedShapes.length < 2) {
      toast('Select at least two visible shape layers for a Boolean operation.');
      return;
    }
    var combined = _formulaShapePath(selectedShapes.first);
    try {
      for (final layer in selectedShapes.skip(1)) {
        combined = ui.Path.combine(operation, combined, _formulaShapePath(layer));
      }
      final bounds = combined.getBounds();
      if (bounds.isEmpty || bounds.width <= 0 || bounds.height <= 0) {
        toast('That Boolean operation produced an empty shape.');
        return;
      }
      final contours = <List<Offset>>[];
      for (final metric in combined.computeMetrics(forceClosed: true)) {
        final count = math.max(12, math.min(120, (metric.length / .004).round()));
        final contour = <Offset>[];
        for (var i = 0; i < count; i++) {
          final tangent = metric.getTangentForOffset(metric.length * i / count);
          if (tangent != null) {
            contour.add(Offset(
              ((tangent.position.dx - bounds.left) / bounds.width).clamp(0.0, 1.0).toDouble(),
              ((tangent.position.dy - bounds.top) / bounds.height).clamp(0.0, 1.0).toDouble(),
            ));
          }
        }
        if (contour.length >= 3) contours.add(contour);
      }
      if (contours.isEmpty) { toast('The Boolean result could not be converted into editable contours.'); return; }
      _recordHistory();
      setState(() {
        final scaleX = bounds.width * canvasWidth / 180;
        final scaleY = bounds.height * canvasHeight / 180;
        final scale = math.max(scaleX, scaleY).clamp(.05, 8.0).toDouble();
        final result = DesignLayer(nextId++, 'Formula Zero ' + label, LayerKind.bezier,
          x: bounds.left, y: bounds.top, color: selectedShapes.first.color);
        result.bezierPoints = contours.first;
        result.bezierSubpaths = contours.skip(1).toList();
        result.bezierClosed = true;
        result.bezierShowNodes = false;
        result.bezierAutoRefine = false;
        result.bezierStrokeWidth = 0;
        result.scale = scale;
        result.widthScale = scaleX / scale;
        layers.insert(0, result);
        selectedId = result.id;
        selectedIds..clear()..add(result.id);
      });
      toast('Formula Zero ' + label + ' created as an editable Bezier layer.');
    } catch (error) {
      toast('Boolean operation failed: ' + error.toString());
    }
  }

  void _openGestureGeometry() {
    var points = <Offset>[];
    final drawingKey = GlobalKey();
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(child: Padding(
          padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('GESTURE TO GEOMETRY', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 8),
              const Text('Draw a continuous path. Formula Zero simplifies the points while preserving the outline.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              GestureDetector(
                onPanStart: (details) {
                  final box = drawingKey.currentContext!.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  setSheetState(() => points = [Offset(
                    (local.dx / box.size.width).clamp(0.0, 1.0).toDouble(),
                    (local.dy / box.size.height).clamp(0.0, 1.0).toDouble())]);
                },
                onPanUpdate: (details) {
                  final box = drawingKey.currentContext!.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  setSheetState(() => points.add(Offset(
                    (local.dx / box.size.width).clamp(0.0, 1.0).toDouble(),
                    (local.dy / box.size.height).clamp(0.0, 1.0).toDouble())));
                },
                child: Container(key: drawingKey, height: 210, width: double.infinity,
                  decoration: BoxDecoration(color: const Color(0xFF101012),
                    border: Border.all(color: studioBorder), borderRadius: BorderRadius.circular(12)),
                  child: CustomPaint(painter: _BezierPainter(
                    points: points, subpaths: const [], nodes: const [], color: studioBlue,
                    closed: false, autoRefine: true, showNodes: false, strokeWidth: 3, edgeSmooth: 0)),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => setSheetState(() => points.clear()), child: const Text('Clear'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: points.length < 2 ? null : () {
                  final simplified = const FormulaZeroEngine().simplifyGesture(
                    points.map((p) => OffsetPoint(p.dx, p.dy)).toList(),
                  );
                  _recordHistory();
                  setState(() {
                    final layer = DesignLayer(nextId++, 'Gesture path', LayerKind.bezier,
                      x: .03, y: .1, color: studioBlue);
                    layer.widthScale = ((MediaQuery.sizeOf(context).width - 32) / 210).clamp(.7, 2.5).toDouble();
                    layer.bezierPoints = simplified.map((p) => Offset(p.x, p.y)).toList();
                    layer.bezierClosed = false;
                    layer.bezierShowNodes = true;
                    layer.bezierAutoRefine = true;
                    layers.insert(0, layer);
                    selectedId = layer.id;
                    selectedIds..clear()..add(layer.id);
                  });
                  Navigator.pop(sheetContext);
                  toast('Gesture converted into an editable Bezier path.');
                }, child: const Text('Create Bezier'))),
              ]),
            ],
          )),
        )),
      );
  }


  void _openMaterialMind() {
    final layer = selected;
    if (layer == null) { toast('Select a text, shape or image first.'); return; }
    final presets = <String, List<Color>>{
      'Polished gold': [const Color(0xFFFFE7A3), const Color(0xFF9A6414)],
      'Chrome': [const Color(0xFFF4F7FA), const Color(0xFF59636F)],
      'Copper': [const Color(0xFFFFC49A), const Color(0xFF7C351C)],
      'Obsidian': [const Color(0xFF59616D), const Color(0xFF090B10)],
      'Marble': [const Color(0xFFEDEBE6), const Color(0xFF8F969D)],
      'Emerald glass': [const Color(0xFFB8F4DB), const Color(0xFF176B58)],
      'Midnight velvet': [const Color(0xFF67506F), const Color(0xFF17121D)],
      'Warm wood': [const Color(0xFFC88A4B), const Color(0xFF59351F)],
    };
    var chosen = 'Polished gold';
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .76,
          child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.texture, color: studioBlue),
              const SizedBox(width: 10),
              const Expanded(child: Text('MATERIAL MIND', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
            ]),
            Text('Apply an editable 2D material treatment to “${layer.name}”. Geometry is preserved.',
              style: const TextStyle(color: Colors.white60, fontSize: 11)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final entry in presets.entries)
                SizedBox(width: 145, child: InkWell(
                  onTap: () => setSheetState(() => chosen = entry.key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: chosen == entry.key ? studioBlue : Colors.white12, width: chosen == entry.key ? 2 : 1),
                      gradient: LinearGradient(colors: entry.value)),
                    child: Text(entry.key, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
                  ),
                )),
            ]),
            const SizedBox(height: 14),
            const Text('The preset uses editable fill, outline and shadow properties. It is a 2D treatment, not a physically based 3D shader or reconstructed texture.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: () {
                final colors = presets[chosen]!;
                _recordHistory();
                _updateToolPanel(() {
                  if (layer.kind == LayerKind.image) {
                    layer.brightness = chosen == 'Chrome' ? .12 : chosen == 'Obsidian' ? -.08 : .04;
                    layer.contrast = chosen == 'Marble' ? .18 : .28;
                    layer.saturation = chosen == 'Chrome' || chosen == 'Obsidian' ? -.65 : .12;
                  } else {
                    layer.gradientEnabled = true;
                    layer.gradientStart = colors.first;
                    layer.gradientEnd = colors.last;
                    layer.color = colors.first;
                    layer.outlineWidth = chosen == 'Chrome' || chosen == 'Polished gold' ? 1.4 : .7;
                    layer.outlineColor = colors.last;
                    layer.outlineOpacity = .82;
                    layer.shadowEnabled = true;
                    layer.shadowColor = colors.last;
                    layer.shadowBlur = chosen == 'Emerald glass' ? 12 : 7;
                    layer.shadowOpacity = .42;
                  }
                });
                Navigator.pop(sheetContext);
                toast('$chosen treatment applied. Use Undo to restore the previous appearance.');
              },
              icon: const Icon(Icons.check), label: const Text('Apply material treatment'))),
          ],
        )))),
      ),
    );
  }

  void _openDesignShield() {
    final snapshots = _creativeSnapshots().where((o) => o.visible).toList();
    final report = const DesignDnaAnalyzer().analyze(
      objects: snapshots, canvasWidth: canvasWidth, canvasHeight: canvasHeight,
      backgroundArgb: canvasBackgroundColors.isEmpty ? 0xFFFFFFFF : canvasBackgroundColors.first.value);
    final exportWarnings = <String>[];
    if (canvasWidth <= 0 || canvasHeight <= 0) exportWarnings.add('Canvas dimensions are invalid.');
    if (canvasBackgroundImageData != null && canvasBackgroundImageData!.isEmpty) exportWarnings.add('Background image data is empty.');
    for (final layer in layers.where((l) => l.visible && l.kind == LayerKind.image)) {
      if (layer.imageData == null || layer.imageData!.isEmpty) exportWarnings.add('${layer.name}: image data is missing.');
    }
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .8,
        child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.verified_user_outlined, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('DESIGN SHIELD', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          Text('Design health: ${report.overallScore}/100 · ${report.issues.length + exportWarnings.length} review items',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          const Text('Scan results are advisory. Nothing is changed automatically.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 10),
          Expanded(child: ListView(children: [
            for (final issue in report.issues)
              ListTile(dense: true, leading: Icon(issue.severity >= 4 ? Icons.warning_amber : Icons.info_outline,
                color: issue.severity >= 4 ? Colors.orangeAccent : studioBlue),
                title: Text(issue.title, style: const TextStyle(fontSize: 12)),
                subtitle: Text('${issue.explanation}\nSuggested: ${issue.recommendation}',
                  style: const TextStyle(fontSize: 10, color: Colors.white60)),
                onTap: issue.objectId == null ? null : () { selectLayer(issue.objectId!); Navigator.pop(sheetContext); }),
            for (final warning in exportWarnings)
              ListTile(dense: true, leading: const Icon(Icons.error_outline, color: Colors.orangeAccent),
                title: Text(warning, style: const TextStyle(fontSize: 11))),
            if (report.issues.isEmpty && exportWarnings.isEmpty)
              const ListTile(leading: Icon(Icons.check_circle_outline, color: Colors.greenAccent),
                title: Text('No measurable issues found in this scan.'),
                subtitle: Text('Visual judgement and device-specific export checks are still required.')),
          ])),
        ])))));
  }

  void _openLayoutTimeMachine() {
    final nameController = TextEditingController();
    var query = '';
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .8,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.history, color: studioBlue), const SizedBox(width: 10),
              const Expanded(child: Text('LAYOUT TIME MACHINE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
            const Text('Create named in-session checkpoints. Restoring adds the current state to Undo first.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 10),
            TextField(controller: nameController, style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: const InputDecoration(labelText: 'Checkpoint name', hintText: 'e.g. First Revision')),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) { toast('Enter a checkpoint name.'); return; }
                setState(() => _designCheckpoints.add(_NamedDesignCheckpoint(
                  name: name, createdAt: DateTime.now(), snapshot: _captureEditorState())));
                nameController.clear();
                setSheetState(() {});
              }, icon: const Icon(Icons.bookmark_add), label: const Text('Save checkpoint'))),
            TextField(style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search checkpoints'),
              onChanged: (v) => setSheetState(() => query = v.toLowerCase())),
            const SizedBox(height: 8),
            Expanded(child: ListView(children: [
              for (var i = _designCheckpoints.length - 1; i >= 0; i--)
                if (_designCheckpoints[i].name.toLowerCase().contains(query))
                  Card(color: const Color(0xFF242229), child: ListTile(
                    leading: const Icon(Icons.history_toggle_off, color: studioBlue),
                    title: Text(_designCheckpoints[i].name, style: const TextStyle(fontSize: 12)),
                    subtitle: Text('${_designCheckpoints[i].createdAt.toLocal()} · ${_designCheckpoints[i].snapshot.layers.length} layers',
                      style: const TextStyle(fontSize: 9, color: Colors.white54)),
                    trailing: IconButton(tooltip: 'Restore checkpoint', icon: const Icon(Icons.restore),
                      onPressed: () {
                        _recordHistory();
                        setState(() => _applyEditorState(_designCheckpoints[i].snapshot));
                        Navigator.pop(sheetContext);
                        toast('Checkpoint restored. Your previous state is available through Undo.');
                      }),
                  )),
            ])),
          ]))),
        )),
      );
  }

  void _openScaleIntelligence() {
    final presets = <String, (int, int)>{
      'Square post': (1080, 1080), 'Portrait post': (1080, 1350),
      'Story / Reel': (1080, 1920), 'Landscape banner': (1920, 1080),
      'Presentation': (1920, 1080), 'A4 portrait': (2480, 3508),
    };
    var chosen = 'Portrait post';
    var previewWidth = presets[chosen]!.$1;
    var previewHeight = presets[chosen]!.$2;
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.aspect_ratio, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('SCALE INTELLIGENCE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          const Text('Preview a new artboard format. Existing object proportions and normalized positions are retained.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 12),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final entry in presets.entries)
              ChoiceChip(label: Text(entry.key), selected: chosen == entry.key,
                onSelected: (_) => setSheetState(() { chosen = entry.key; previewWidth = entry.value.$1; previewHeight = entry.value.$2; })),
          ]),
          const SizedBox(height: 10),
          Text('$previewWidth × $previewHeight px · ${layers.length} editable layers',
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: () {
              _recordHistory();
              setState(() { canvasWidth = previewWidth; canvasHeight = previewHeight; preset = chosen; });
              Navigator.pop(sheetContext);
              toast('Artboard changed to $chosen. Original layer objects remain editable; inspect margins before export.');
            }, icon: const Icon(Icons.fit_screen), label: const Text('Apply new canvas size'))),
        ]))),
      ),
    );
  }

  void _openDesignForensics() {
    final objects = _creativeSnapshots().where((o) => o.visible).toList();
    final colors = <int, int>{};
    for (final object in objects) { colors[object.colorArgb] = (colors[object.colorArgb] ?? 0) + 1; }
    final textLayers = layers.where((l) => l.visible && l.kind == LayerKind.text).toList();
    final bounds = objects.isEmpty ? null : <double>[
      objects.map((o) => o.left).reduce((a, b) => math.min(a, b).toDouble()), objects.map((o) => o.top).reduce((a, b) => math.min(a, b).toDouble()),
      objects.map((o) => o.right).reduce((a, b) => math.max(a, b).toDouble()), objects.map((o) => o.bottom).reduce((a, b) => math.max(a, b).toDouble())];
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .76,
        child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.manage_search, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('DESIGN FORENSICS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          const Text('Source-aware inspection of editable project layers. Flattened-image decomposition is not available in this scan.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 12),
          Text('${objects.length} visible objects · ${textLayers.length} text layers · ${colors.length} object colours',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (bounds != null) Text('Estimated object bounds: L ${bounds[0].toStringAsFixed(3)} · T ${bounds[1].toStringAsFixed(3)} · R ${bounds[2].toStringAsFixed(3)} · B ${bounds[3].toStringAsFixed(3)}',
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 10),
          Expanded(child: ListView(children: [
            const Text('DOMINANT OBJECT COLOURS', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final entry in colors.entries.toList()..sort((a,b) => b.value.compareTo(a.value)))
              ListTile(dense: true, leading: Container(width: 24, height: 24, decoration: BoxDecoration(
                color: Color(entry.key), borderRadius: BorderRadius.circular(5))),
                title: Text('#${entry.key.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'),
                trailing: Text('${entry.value} objects')),
            const Divider(color: Colors.white12),
            const Text('TYPOGRAPHY INVENTORY', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final layer in textLayers)
              ListTile(dense: true, title: Text(layer.name), subtitle: Text('${layer.fontFamily} · ${layer.fontSize.toStringAsFixed(1)} px · ${layer.bold ? 'Bold' : 'Regular'}')),
            const Divider(color: Colors.white12),
            const Text('GEOMETRY INVENTORY', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final object in objects)
              ListTile(dense: true, title: Text(object.name), subtitle: Text('${object.kind} · x ${object.left.toStringAsFixed(3)} y ${object.top.toStringAsFixed(3)} · w ${object.width.toStringAsFixed(3)} h ${object.height.toStringAsFixed(3)}')),
          ])),
        ])))));
  }

  void _openRealityStage() {
    final visible = layers.where((l) => l.visible).toList();
    var scene = 'Desk presentation';
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.view_in_ar_outlined, color: studioBlue), const SizedBox(width: 10),
              const Expanded(child: Text('REALITY STAGE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
            const Text('Presentation scene preview. The source project remains unchanged.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 12),
            Wrap(spacing: 7, children: [
              for (final item in ['Desk presentation', 'Gallery wall', 'Storefront sign'])
                ChoiceChip(label: Text(item), selected: scene == item, onSelected: (_) => setSheetState(() => scene = item)),
            ]),
            const SizedBox(height: 14),
            Expanded(child: Center(child: AspectRatio(aspectRatio: scene == 'Storefront sign' ? 1.7 : 1.25,
              child: Container(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: scene == 'Gallery wall' ? [const Color(0xFFDDD7CB), const Color(0xFF9A9184)] :
                    scene == 'Storefront sign' ? [const Color(0xFF343B43), const Color(0xFF12171D)] :
                    [const Color(0xFF8A6B4E), const Color(0xFF33261E)]),
                borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 9))]),
                alignment: Alignment.center,
                child: Container(margin: const EdgeInsets.all(28), padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFF5F0E6), borderRadius: BorderRadius.circular(5),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(2, 4))]),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(projectTitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('${visible.length} source objects · ${canvasWidth} × ${canvasHeight}',
                      style: const TextStyle(color: Colors.black54, fontSize: 9)),
                    const SizedBox(height: 6),
                    const Text('PRESENTATION PREVIEW', style: TextStyle(color: Colors.black45, fontSize: 8, letterSpacing: 1)),
                  ]),
                ),
              ),
            ))),
            const Text('This is a scene concept preview, not a perspective-warped render of the actual canvas artwork.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
          ]))),
        )),
      );
  }

  void _openVeltrixLabs() {
    final engines = <({String name, String group, IconData icon, String detail, VoidCallback? action})>[
      (name: 'Design DNA', group: 'CREATIVE INTELLIGENCE', icon: Icons.auto_awesome, detail: 'Analyse composition, alignment, hierarchy and visual balance.', action: _openDesignDna),
      (name: 'Design Echo', group: 'CREATIVE INTELLIGENCE', icon: Icons.auto_awesome_mosaic, detail: 'Explore alternative editable layout arrangements.', action: _openDesignEcho),
      (name: 'Void Architect', group: 'CREATIVE INTELLIGENCE', icon: Icons.crop_free, detail: 'Inspect usable negative space on the artboard.', action: _openVoidArchitect),
      (name: 'Formula Zero', group: 'CREATIVE INTELLIGENCE', icon: Icons.polyline, detail: 'Build and combine supported editable vector paths.', action: _openFormulaZero),
      (name: 'Object DNA', group: 'CREATIVE INTELLIGENCE', icon: Icons.hub_outlined, detail: 'Inspect relationships between selected design objects.', action: _openObjectDna),
      (name: 'Focus Path', group: 'CREATIVE INTELLIGENCE', icon: Icons.route, detail: 'Estimate the visual attention order of artwork.', action: _openFocusPath),
      (name: 'Material Mind', group: 'MATERIAL & SURFACE', icon: Icons.texture, detail: 'Apply editable 2D material treatments to selected text, shapes and images.', action: _openMaterialMind),
      (name: 'Design Shield', group: 'QUALITY & PROTECTION', icon: Icons.verified_user_outlined, detail: 'Scan measurable layout, overlap, contrast and export integrity issues.', action: _openDesignShield),
      (name: 'Layout Time Machine', group: 'HISTORY & RECOVERY', icon: Icons.history, detail: 'Save searchable named checkpoints and restore through Undo.', action: _openLayoutTimeMachine),
      (name: 'Scale Intelligence', group: 'RESPONSIVE DESIGN', icon: Icons.aspect_ratio, detail: 'Adapt the artboard to social, print and presentation formats.', action: _openScaleIntelligence),
      (name: 'Design Forensics', group: 'DESIGN ANALYSIS', icon: Icons.manage_search, detail: 'Inspect editable-layer geometry, object colours and typography metadata.', action: _openDesignForensics),
      (name: 'Reality Stage', group: 'PRESENTATION', icon: Icons.view_in_ar_outlined, detail: 'Preview presentation-scene concepts without altering the source project.', action: _openRealityStage),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .84,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.science_outlined, color: studioBlue, size: 23),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('VELTRIX LABS',
                    style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2))),
                  IconButton(onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close)),
                ]),
                const Text('A dedicated home for VELTRIX creative intelligence engines.',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      for (final group in engines.map((e) => e.group).toSet()) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 14, 2, 7),
                          child: Text(group, style: const TextStyle(
                            color: studioBlue, fontSize: 9, fontWeight: FontWeight.w800,
                            letterSpacing: 1.1)),
                        ),
                        for (final engine in engines.where((e) => e.group == group))
                          Card(
                            color: const Color(0xFF211F24),
                            margin: const EdgeInsets.only(bottom: 7),
                            child: ListTile(
                              leading: Icon(engine.icon, color: studioBlue),
                              title: Text(engine.name, style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                              subtitle: Text(engine.detail,
                                style: const TextStyle(fontSize: 10, color: Colors.white60)),
                              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                              onTap: engine.action == null ? null : () {
                                Navigator.pop(sheetContext);
                                engine.action!();
                              },
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void _openAccountSettings() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LuminaAccountHome(child: widget, returnToPrevious: true),
    ));
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF100B26),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 250, child: Column(children: [
        _SheetTitle(title),
        Expanded(child: ListView(scrollDirection: Axis.horizontal, children: options.map((option) =>
          GestureDetector(onTap: () {
            if (title == 'Design presets') setState(() => preset = option);
            if (title == 'Shapes') addShape(option);
            if (title == 'More tools') {
              if (option == 'Image size') { _openCanvasSizeTool(); Navigator.pop(sheetContext); return; }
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
    setState(() {
      activeTab = 1;
      inlineEditor = null;
      quickTool = null;
      showContextToolbar = true;
    });
    editText();
  }

  void addQuoteText() {
    add(LayerKind.text);
    final quote = selected;
    if (quote != null) {
      setState(() {
        quote.name = 'Quote';
        quote.text = '“Your quote here”';
        quote.fontSize = 34;
        quote.italic = true;
        quote.color = const Color(0xFFF7F2FF);
      });
    }
    _openToolPanel(1);
  }

  void openShapeTool() {
    _openToolPanel(2);
    if (selected != null && selected!.kind == LayerKind.shape) setState(() => inlineEditor = 'shape');
  }

  void openImageTool() => _openToolPanel(3);

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
  Widget _buildToolPanel() {
    final layer = selected;
    Widget swatches({required ValueChanged<Color> onPick, Color? active, bool showGradient = true, ValueChanged<List<Color>>? onGradient}) => SizedBox(
      height: 46,
      child: Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: () => _showColorStudio(initialColor: active ?? Colors.white, onColor: onPick),
          icon: const Icon(Icons.palette_outlined, size: 16), label: const Text('Color'))),
        if (showGradient) ...[
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(
          onPressed: () => _showColorStudio(initialColor: active ?? Colors.white, onColor: onPick,
            startWithGradient: true,
            onGradient: (colors) {
              if (onGradient != null) { onGradient(colors); return; }
              final item = selected;
              if (item != null && item.kind == LayerKind.text) {
                _updateToolPanel(() { item.gradientEnabled = true; item.gradientConfig = null;
                item.gradientStart = colors[0]; item.gradientEnd = colors[1]; item.gradientStartOpacity = colors[0].opacity; item.gradientEndOpacity = colors[1].opacity; });
              } else if (item != null && item.kind == LayerKind.shape) {
                _updateToolPanel(() { item.shapeGradientEnabled = true; item.gradientStart = colors[0]; item.gradientEnd = colors[1]; item.gradientStartOpacity = colors[0].opacity; item.gradientEndOpacity = colors[1].opacity; });
              } else if (activeTab == 0) {
                _updateToolPanel(() => canvasBackgroundColors = colors);
              }
            }),
          icon: const Icon(Icons.gradient, size: 16), label: const Text('Gradient'))),
        ],
      ]),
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
        ]),
      ),
    );
    Widget content;
    switch (activeTab == 6 ? 5 : activeTab) {
      case 1:
        content = layer == null || layer.kind != LayerKind.text
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Create and style editable typography'),
              fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Add text', Icons.add, editText)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Edit content, size and colour'),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
                actionChip('Edit text', Icons.edit, editText),
              actionChip('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id)),
                actionChip('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
                actionChip('Delete', Icons.delete_outline, () => deleteLayer(layer.id)),
              ])),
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
                  active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = false; layer.outlineColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = true; layer.outlineGradientStart = colors[0]; layer.outlineGradientEnd = colors[1]; layer.outlineColor = colors[0]; }); })),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF0D0920),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide.none)),
                  items: availableFonts.map((family) => DropdownMenuItem(
                    value: family, child: Text(family),
                  )).toList(),
                  onChanged: (value) async { if (value != null && await _ensureBundledFontLoaded(value)) { _recordHistory(); _updateToolPanel(() => layer.fontFamily = value); } },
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
              actionChip('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id)),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF0D0920),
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
            heading('POSITION', 'Arrange the selected object on the canvas'),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
              actionChip('Front', Icons.flip_to_front, bringSelectedToFront),
              actionChip('Back', Icons.flip_to_back, sendSelectedToBack),
              actionChip('Left', Icons.align_horizontal_left, () => alignSelected('Left')),
              actionChip('Center', Icons.align_horizontal_center, () => alignSelected('Center')),
              actionChip('Right', Icons.align_horizontal_right, () => alignSelected('Right')),
              actionChip('Top', Icons.vertical_align_top, () => alignSelected('Top')),
              actionChip('Middle', Icons.vertical_align_center, () => alignSelected('Middle')),
              actionChip('Bottom', Icons.vertical_align_bottom, () => alignSelected('Bottom')),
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
      case 5:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('OBJECT EFFECTS', 'Shadow and stroke controls for text and images'),
          if (layer == null || (layer.kind != LayerKind.text && layer.kind != LayerKind.image)) ...[
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Select a text or image object to edit its effects.', style: TextStyle(fontSize: 11, color: studioMuted))),
          ] else ...[
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Wrap(spacing: 7, runSpacing: 7, children: [
                actionChip('Shadow', Icons.blur_on, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'shadow' ? null : 'shadow';
                    if (_activeUniversalEffect == 'shadow') layer.shadowEnabled = true;
                  });
                }),
                actionChip('Stroke', Icons.border_color, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'stroke' ? null : 'stroke';
                    if (_activeUniversalEffect == 'stroke' && layer.outlineWidth == 0) layer.outlineWidth = 2;
                  });
                }),
                actionChip('Text background stroke', Icons.border_outer, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'background' ? null : 'background';
                    if (_activeUniversalEffect == 'background' && layer.backgroundStrokeWidth == 0) layer.backgroundStrokeWidth = 2;
                  });
                }),
              ])),
            if (_activeUniversalEffect == 'shadow') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('BLUR / SIZE', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 32, divisions: 32, value: layer.shadowBlur.clamp(0, 32).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() { layer.shadowEnabled = true; layer.shadowBlur = v; }))),
                SizedBox(width: 30, child: Text(layer.shadowBlur.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
                active: layer.shadowColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.shadowGradientEnabled = false; layer.shadowColor = color; }); },
                onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.shadowGradientEnabled = true; layer.shadowGradientStart = colors[0]; layer.shadowGradientEnd = colors[1]; layer.shadowColor = colors[0]; }); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('INTENSITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.shadowOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() { layer.shadowEnabled = true; layer.shadowOpacity = v; }))),
                SizedBox(width: 34, child: Text('${(layer.shadowOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'stroke') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('THICKNESS', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 16, divisions: 32, value: layer.outlineWidth.clamp(0, 16).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineWidth = v))),
                SizedBox(width: 30, child: Text(layer.outlineWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.outlineOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineOpacity = v))),
                SizedBox(width: 34, child: Text('${(layer.outlineOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'background') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('THICKNESS', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 16, divisions: 32, value: layer.backgroundStrokeWidth.clamp(0, 16).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundStrokeWidth = v))),
                SizedBox(width: 30, child: Text(layer.backgroundStrokeWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.backgroundStrokeOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundStrokeOpacity = v))),
                SizedBox(width: 34, child: Text('${(layer.backgroundStrokeOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'stroke') Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
              active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = false; layer.outlineColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = true; layer.outlineGradientStart = colors[0]; layer.outlineGradientEnd = colors[1]; layer.outlineColor = colors[0]; }); })),
            if (_activeUniversalEffect == 'background') Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
              active: layer.backgroundStrokeColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.backgroundStrokeGradientEnabled = false; layer.backgroundStrokeColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.backgroundStrokeGradientEnabled = true; layer.backgroundStrokeGradientStart = colors[0]; layer.backgroundStrokeGradientEnd = colors[1]; layer.backgroundStrokeColor = colors[0]; }); })),
          ],
        ]);
        break;
      default:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('CANVAS & BACKGROUND', 'Choose a colour or gradient for your artboard'),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
            actionChip('Ivory', Icons.circle, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]); }),
            actionChip('Midnight', Icons.dark_mode, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF111827), const Color(0xFF273449)]); }),
            actionChip('Sunset', Icons.wb_twilight, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFFF8066), const Color(0xFFFFC857)]); }),
            actionChip('Ocean', Icons.water, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF123C69), const Color(0xFF2A9D8F)]); }),
            actionChip('Violet', Icons.gradient, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF42275A), const Color(0xFF734B6D)]); }),
            actionChip('Reset', Icons.restart_alt_rounded, () { _recordHistory(); _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; }); }),
            actionChip('Clear image', Icons.hide_image_outlined, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundImageData = null); }),
          ])),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 0), child: Text('BACKGROUND COLOURS', style: const TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
            active: canvasBackgroundColors.first,
            onPick: (color) { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [color, canvasBackgroundColors.last]); })),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
            active: canvasBackgroundColors.last,
            onPick: (color) { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [canvasBackgroundColors.first, color]); })),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Export editable SVG', Icons.code, exportSvg)),
          heading('DESIGN PRESETS', 'Choose a starting look for your artwork'),
          SizedBox(height: 78, child: ListView(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            children: ['Default', 'Editorial', 'Minimal', 'Bold', 'Neon'].map((name) => GestureDetector(
              onTap: () { _recordHistory(); _updateToolPanel(() => preset = name); },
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


  void _openCanvasSizeTool() {
    setState(() {
      activeTab = 0;
      inlineEditor = null;
      quickTool = 'canvas';
      showContextToolbar = true;
      draftCanvasWidth = canvasWidth;
      draftCanvasHeight = canvasHeight;
      draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
      canvasWidthController.text = '$canvasWidth';
      canvasHeightController.text = '$canvasHeight';
    });
  }


  void _openToolPanel(int index) {
    if (index == 0) {
      _showColorStudio(
        initialColor: canvasBackgroundColors.isNotEmpty
          ? canvasBackgroundColors.first : Colors.white,
        forBackground: true,
        onColor: (color) => setState(() => canvasBackgroundColors = [color, color]),
        onGradient: (colors) => setState(() => canvasBackgroundColors = List<Color>.from(colors)),
      );
      return;
    }
    setState(() {
      activeTab = index;
      inlineEditor = null;
      quickTool = null;
      showContextToolbar = true;
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => SizedBox(
    width: 68, height: 60,
    child: Material(color: Colors.transparent, child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 21, color: studioBlue),
        const SizedBox(height: 5),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8, color: Color(0xFFD8D0E5),
              fontWeight: FontWeight.w600, letterSpacing: .1))),
      ]),
    )),
  );

  Widget _buildTextInspector(DesignLayer layer, Widget Function() closeEditor) {
    const accent = Color(0xFFFF5968);
    const panel = Color(0xFF171719);
    const muted = Color(0xFFBDB8BC);
    const tabs = ['Text', 'Stroke', 'Shadow', 'Background', 'Spacing', 'Align'];

    void mutate(VoidCallback action) {
      _recordHistory();
      setState(action);
    }

    Widget tabButton(String label, int index) => SizedBox(
      width: switch (label) {
        'Background' => 92.0,
        'Spacing' => 76.0,
        'Shadow' => 70.0,
        'Stroke' => 66.0,
        'Align' => 62.0,
        _ => 58.0,
      },
      child: InkWell(
        onTap: () => setState(() => _textInspectorTab = index),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(
              color: _textInspectorTab == index ? accent : Colors.transparent,
              width: 2.5,
            )),
          ),
          child: Text(label, maxLines: 1,
            style: TextStyle(fontSize: 11, fontWeight: _textInspectorTab == index ? FontWeight.w800 : FontWeight.w600,
              color: _textInspectorTab == index ? accent : const Color(0xFFE7E3E5))),
        ),
      ),
    );

    Widget iconAction(IconData icon, String tooltip, bool active, VoidCallback action) =>
      Tooltip(message: tooltip, child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 36, height: 36, margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(
            color: active ? const Color(0x22E34B55) : const Color(0xFF202023),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: active ? accent.withValues(alpha: .65) : const Color(0xFF29272A)),
          ),
          child: Icon(icon, size: 18, color: active ? accent : const Color(0xFFE6E2E4)),
        ),
      ));

    Widget colorChip(Color color, VoidCallback action) => InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(7),
      child: Container(width: 34, height: 34, margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7),
          border: Border.all(color: Colors.white70, width: 1.2))),
    );

    Widget sliderControl(String label, double value, double min, double max, ValueChanged<double> onChanged) =>
      SizedBox(width: 150, height: 38, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(height: 11, child: Text('$label  ${value.toStringAsFixed(1)}',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted, fontSize: 8))),
          SizedBox(height: 22, child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
            ),
            child: Slider(
              value: value.clamp(min, max).toDouble(), min: min, max: max,
              activeColor: accent, inactiveColor: const Color(0xFF414045),
              onChanged: onChanged,
            ),
          )),
        ]),
      ));

    Widget controls;
    switch (_textInspectorTab) {
      case 1:
        controls = Column(children: [
          Row(children: [
            const SizedBox(width: 8, child: Text('Stroke', style: TextStyle(color: muted, fontSize: 10))),
            sliderControl('Thickness', layer.outlineWidth, 0, 24,
              (v) => setState(() => layer.outlineWidth = v)),
            colorChip(layer.outlineColor, () => setState(() => inlineEditor = 'colour')),
          ]),
          Row(children: [
            const SizedBox(width: 8),
            iconAction(Icons.remove_circle_outline, 'Remove stroke', layer.outlineWidth == 0,
              () => mutate(() => layer.outlineWidth = 0)),
            iconAction(Icons.add_circle_outline, 'Add stroke', layer.outlineWidth > 0,
              () => mutate(() => layer.outlineWidth = layer.outlineWidth > 0 ? layer.outlineWidth : 2)),
          ]),
        ]);
        break;
      case 2:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.blur_on, 'Toggle shadow', layer.shadowEnabled,
              () => mutate(() => layer.shadowEnabled = !layer.shadowEnabled)),
            sliderControl('Blur', layer.shadowBlur, 0, 40,
              (v) => setState(() => layer.shadowBlur = v)),
            sliderControl('Opacity', layer.shadowOpacity, 0, 1,
              (v) => setState(() => layer.shadowOpacity = v)),
          ]),
          Row(children: [
            colorChip(layer.shadowColor, () => setState(() => inlineEditor = 'colour')),
            const Text('Shadow colour', style: TextStyle(color: muted, fontSize: 10)),
          ]),
        ]);
        break;
      case 3:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.format_color_fill, 'Toggle text background', layer.backgroundEnabled,
              () => mutate(() => layer.backgroundEnabled = !layer.backgroundEnabled)),
            colorChip(layer.textBackgroundColor, () => setState(() => inlineEditor = 'colour')),
            sliderControl('Padding', layer.backgroundPadding, 0, 40,
              (v) => setState(() => layer.backgroundPadding = v)),
            sliderControl('Radius', layer.backgroundRadius, 0, 40,
              (v) => setState(() => layer.backgroundRadius = v)),
          ]),
        ]);
        break;
      case 4:
        controls = Column(children: [
          Row(children: [
            sliderControl('Letter spacing', layer.letterSpacing, -2, 20,
              (v) => setState(() => layer.letterSpacing = v)),
            iconAction(Icons.space_bar, 'Reset spacing', layer.letterSpacing == 0,
              () => mutate(() => layer.letterSpacing = 0)),
          ]),
        ]);
        break;
      case 5:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.format_align_left, 'Align left', layer.textAlign == TextAlign.left,
              () => mutate(() => layer.textAlign = TextAlign.left)),
            iconAction(Icons.format_align_center, 'Align center', layer.textAlign == TextAlign.center,
              () => mutate(() => layer.textAlign = TextAlign.center)),
            iconAction(Icons.format_align_right, 'Align right', layer.textAlign == TextAlign.right,
              () => mutate(() => layer.textAlign = TextAlign.right)),
            iconAction(Icons.format_align_justify, 'Justify', layer.textAlign == TextAlign.justify,
              () => mutate(() => layer.textAlign = TextAlign.justify)),
            const Spacer(),
            iconAction(Icons.align_horizontal_center, 'Center object on canvas', false,
              () => mutate(() { layer.x = .5; layer.y = .5; })),
          ]),
        ]);
        break;
      default:
        final fonts = availableFonts.toSet().toList()..sort();
        final fontValue = fonts.contains(layer.fontFamily) ? layer.fontFamily : (fonts.isEmpty ? null : fonts.first);
        const sizes = <double>[18, 24, 32, 40, 48, 56, 64, 72, 80, 96, 120, 144];
        final sizeValue = sizes.contains(layer.fontSize) ? layer.fontSize : 18.0;
        controls = Column(children: [
          SizedBox(height: 42, child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(children: [
              iconAction(Icons.format_align_left, 'Align left', layer.textAlign == TextAlign.left,
                () => mutate(() => layer.textAlign = TextAlign.left)),
              iconAction(Icons.format_align_center, 'Align center', layer.textAlign == TextAlign.center,
                () => mutate(() => layer.textAlign = TextAlign.center)),
              iconAction(Icons.format_align_right, 'Align right', layer.textAlign == TextAlign.right,
                () => mutate(() => layer.textAlign = TextAlign.right)),
              const SizedBox(width: 4),
              Container(width: 112, height: 34, padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: fontValue, isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: fonts.map((font) => DropdownMenuItem(value: font, child: Text(font, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (font) { if (font != null) mutate(() => layer.fontFamily = font); },
                )),
              ),
              const SizedBox(width: 6),
              Container(width: 82, height: 34, padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: layer.bold ? 'Bold' : 'Regular', isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: const ['Regular', 'Bold'].map((weight) => DropdownMenuItem(value: weight, child: Text(weight))).toList(),
                  onChanged: (weight) { if (weight != null) mutate(() => layer.bold = weight == 'Bold'); },
                )),
              ),
              const SizedBox(width: 6),
              Container(width: 62, height: 34, padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<double>(
                  value: sizeValue, isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: sizes.map((size) => DropdownMenuItem(value: size, child: Text(size.round().toString()))).toList(),
                  onChanged: (size) { if (size != null) mutate(() => layer.fontSize = size); },
                )),
              ),
            ]),
          )),
          SizedBox(height: 42, child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              colorChip(layer.color, () => setState(() => inlineEditor = 'colour')),
              iconAction(Icons.format_bold, 'Bold', layer.bold,
                () => mutate(() => layer.bold = !layer.bold)),
              iconAction(Icons.format_italic, 'Italic', layer.italic,
                () => mutate(() => layer.italic = !layer.italic)),
              iconAction(Icons.text_fields, 'Uppercase', layer.uppercase,
                () => mutate(() => layer.uppercase = !layer.uppercase)),
              sliderControl('Letter spacing', layer.letterSpacing, -2, 20,
                (v) => setState(() => layer.letterSpacing = v)),
            ]),
          )),
        ]);
    }

    return Container(
      height: 154,
      decoration: const BoxDecoration(
        color: Color(0xFF101012),
        border: Border(top: BorderSide(color: Color(0xFF292629)), bottom: BorderSide(color: Color(0xFF292629))),
      ),
      child: Column(children: [
        SizedBox(height: 17, child: Align(alignment: Alignment.centerLeft,
          child: Padding(padding: const EdgeInsets.only(left: 12),
            child: Text('TEXT TOOLS', style: const TextStyle(color: accent, fontSize: 9,
              fontWeight: FontWeight.w900, letterSpacing: 1.2))))),
        SizedBox(height: 37, child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++) tabButton(tabs[i], i),
            ]),
          )),
          SizedBox(width: 38, child: IconButton(
            tooltip: 'Close text tools',
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() {
              inlineEditor = null;
              quickTool = null;
              showContextToolbar = false;
            }),
            icon: const Icon(Icons.close, size: 19, color: muted),
          )),
        ])),
        const Divider(height: 1, thickness: 1, color: Color(0xFF292629)),
        Expanded(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_textInspectorTab == 0) SizedBox(height: 36,
              child: SingleChildScrollView(scrollDirection: Axis.horizontal,
                child: Row(children: [
                  TextButton(onPressed: editText, child: const Text('Edit text')),
                  TextButton(onPressed: showFontLibrary, child: const Text('Font')),
                  TextButton(onPressed: () => mutate(() => layer.textAlign = TextAlign.center), child: const Text('Center')),
                  TextButton(onPressed: () => mutate(() => layer.uppercase = !layer.uppercase), child: const Text('Uppercase')),
                  TextButton(onPressed: () => mutate(() => layer.backgroundEnabled = !layer.backgroundEnabled), child: const Text('Text BG')),
                  TextButton(onPressed: () => mutate(() => layer.bold = !layer.bold), child: Text(layer.bold ? 'Bold on' : 'Bold')),
                  TextButton(onPressed: () => setState(() => inlineEditor = 'colour'), child: const Text('Colour')),
                ]))),
            controls,
          ]))),
      ]),
    );
  }

  Widget _buildContextToolbar() {
    final layer = selected;
    if (inlineEditor == 'colorStudio') return _buildInlineColorStudio();
    if (quickTool == 'canvas') {
      const presets = <String, Size>{
        'Custom': Size(1080, 1080),
        'Square 1:1': Size(1080, 1080),
        'Instagram Post 1:1': Size(1080, 1080),
        'Portrait 4:5': Size(1080, 1350),
        'Instagram Portrait 4:5': Size(1080, 1350),
        'Instagram Story 9:16': Size(1080, 1920),
        'Facebook Post': Size(1200, 630),
        'Facebook Cover': Size(1640, 624),
        'YouTube Thumbnail 16:9': Size(1280, 720),
        'YouTube Channel Art': Size(2560, 1440),
        'A4 Portrait': Size(2480, 3508),
        'A4 Landscape': Size(3508, 2480),
        'HD 1280 × 720': Size(1280, 720),
        'Full HD 1920 × 1080': Size(1920, 1080),
        '2K': Size(2560, 1440),
        '4K': Size(3840, 2160),
      };
      void choosePreset(String? name) {
        if (name == null || !presets.containsKey(name)) return;
        final size = presets[name]!;
        setState(() {
          draftCanvasWidth = size.width.toInt();
          draftCanvasHeight = size.height.toInt();
          draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
          canvasWidthController.text = _formatWorkspaceDimension(draftCanvasWidth);
          canvasHeightController.text = _formatWorkspaceDimension(draftCanvasHeight);
        });
      }
      Widget dimensionField(String label, TextEditingController controller, bool isWidth) =>
        SizedBox(width: 76, child: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: InputDecoration(labelText: label, isDense: true,
            labelStyle: const TextStyle(color: Colors.white60, fontSize: 10),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white30)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: studioBlue))),
          onChanged: (raw) {
            final value = _workspaceDimensionToPixels(raw);
            if (value < 1) return;
            setState(() {
              if (isWidth) {
                draftCanvasWidth = value;
                if (lockCanvasRatio && draftCanvasRatio > 0) {
                  draftCanvasHeight = (value / draftCanvasRatio).round().clamp(1, 8192).toInt();
                  canvasHeightController.text = _formatWorkspaceDimension(draftCanvasHeight);
                }
              } else {
                draftCanvasHeight = value;
                if (lockCanvasRatio && draftCanvasRatio > 0) {
                  draftCanvasWidth = (value * draftCanvasRatio).round().clamp(1, 8192).toInt();
                  canvasWidthController.text = _formatWorkspaceDimension(draftCanvasWidth);
                }
              }
              if (!lockCanvasRatio && draftCanvasWidth > 0 && draftCanvasHeight > 0) {
                draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
              }
            });
          },
        ));
      return Container(
        height: 76,
        color: const Color(0xFF100B26),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              SizedBox(width: 152, child: DropdownButtonFormField<String>(
                value: presets.entries.firstWhere(
                  (entry) => entry.value.width.toInt() == draftCanvasWidth &&
                    entry.value.height.toInt() == draftCanvasHeight,
                  orElse: () => const MapEntry('Custom', Size(1080, 1080)),
                ).key,
                isExpanded: true,
                dropdownColor: const Color(0xFF100B26),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Image size preset',
                  labelStyle: TextStyle(color: Colors.white60, fontSize: 10),
                  isDense: true, border: UnderlineInputBorder()),
                items: presets.keys.map((name) => DropdownMenuItem(
                  value: name, child: Text(name, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: choosePreset,
              )),
              const SizedBox(width: 8),
              dimensionField('Width $_measurementUnit', canvasWidthController, true),
              const SizedBox(width: 6),
              dimensionField('Height $_measurementUnit', canvasHeightController, false),
              Text('${draftCanvasWidth}:${draftCanvasHeight}',
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
          )),
          SizedBox(width: 40, child: IconButton(
            tooltip: lockCanvasRatio ? 'Unlock aspect ratio' : 'Lock aspect ratio',
            padding: EdgeInsets.zero,
            onPressed: () => setState(() {
              lockCanvasRatio = !lockCanvasRatio;
              if (lockCanvasRatio && draftCanvasHeight > 0) {
                draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
              }
            }),
            icon: Icon(lockCanvasRatio ? Icons.link : Icons.link_off,
              color: lockCanvasRatio ? studioBlue : Colors.white70, size: 18),
          )),
          SizedBox(width: 52, child: TextButton(
            onPressed: () {
              if (draftCanvasWidth < 1 || draftCanvasHeight < 1 ||
                  draftCanvasWidth > 8192 || draftCanvasHeight > 8192) {
                toast('Canvas dimensions must be between 1 and 8192 pixels.');
                return;
              }
              _recordHistory();
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Image resized to $canvasWidth × $canvasHeight px.');
            },
            child: const Text('Apply', style: TextStyle(color: studioDark, fontWeight: FontWeight.w800, fontSize: 11)),
          )),
          SizedBox(width: 52, child: TextButton(
            onPressed: () => setState(() {
              draftCanvasWidth = canvasWidth;
              draftCanvasHeight = canvasHeight;
              canvasWidthController.text = '$canvasWidth';
              canvasHeightController.text = '$canvasHeight';
            }),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70, fontSize: 11)),
          )),
          IconButton(
            tooltip: 'Upload canvas background',
            onPressed: importCanvasBackground,
            icon: const Icon(Icons.wallpaper_outlined, color: Colors.white, size: 19),
          ),
          if (canvasBackgroundImageData != null)
            IconButton(
              tooltip: 'Remove canvas background',
              onPressed: removeCanvasBackground,
              icon: const Icon(Icons.layers_clear_outlined, color: Colors.white70, size: 18),
            ),
          IconButton(
            tooltip: 'Close tool options',
            onPressed: () => setState(() { inlineEditor = null; showContextToolbar = false; }),
            icon: const Icon(Icons.close, color: Colors.white70, size: 18),
          ),
        ]),
      );
    }
    Widget closeEditor() => IconButton(
      tooltip: 'Close tool options',
      onPressed: () => setState(() { inlineEditor = null; showContextToolbar = false; }),
      icon: const Icon(Icons.close, color: Colors.white70, size: 18),
    );

    if (activeTab == 6) {
      // The Effects destination reuses the complete universal-effects inspector.
      // Keep it scrollable and inline so it never covers the artboard.
      return Container(
        height: 190,
        color: studioPanel,
        child: SingleChildScrollView(
          child: _buildToolPanel(),
        ),
      );
    }

    if (inlineEditor == 'font' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final family in availableFonts)
                _contextTool(family, Icons.font_download_outlined, () {
                  _recordHistory(); _updateToolPanel(() => layer.fontFamily = family);
                }),
              _contextTool('Import font', Icons.upload_file, importFont),
              _contextTool('Get fonts', Icons.download, () => showFontLibrary()),
              _contextTool('My Fonts', Icons.folder_open, () => showFontLibrary(initialTab: 1)),
            ]),
          )),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'bezier') {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
            _contextTool('Add node', Icons.add, () {
              var path = selected;
              if (path == null || path.kind != LayerKind.bezier) {
                add(LayerKind.bezier);
                path = selected;
              }
              final currentPath = path;
              if (currentPath != null) {
                _recordHistory();
                _updateToolPanel(() {
                  if (currentPath.bezierNodes.isEmpty && currentPath.bezierPoints.isNotEmpty) {
                    currentPath.bezierNodes = BezierEngine.migrateAnchors(currentPath.bezierPoints);
                  }
                  final anchor = Offset(.15 + currentPath.bezierPoints.length * .14, .5);
                  currentPath.bezierPoints.add(anchor);
                  currentPath.bezierNodes.add(BezierNode(anchor: anchor));
                });
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() { path.bezierPoints.removeLast(); if (path.bezierNodes.isNotEmpty) path.bezierNodes.removeLast(); });
              }
            }),
            _contextTool('Close path', Icons.check, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.length > 2) {
                _recordHistory(); _updateToolPanel(() => path.bezierClosed = true);
              }
            }),
            _contextTool(
              selected != null && selected!.kind == LayerKind.bezier &&
                  selected!.bezierAutoRefine ? 'Auto refine: ON' : 'Auto refine: OFF',
              Icons.auto_fix_high_rounded, () {
                final path = selected;
                if (path == null || path.kind != LayerKind.bezier) {
                  toast('Create or select a Bezier path first.');
                  return;
                }
                _recordHistory();
                _updateToolPanel(() => path.bezierAutoRefine = !path.bezierAutoRefine);
              }),
            if (selected != null && selected!.kind == LayerKind.bezier)
              SizedBox(width: 190, child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('EDGE SMOOTH  ${selected!.bezierEdgeSmooth.round()}%',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: studioMuted)),
                  Expanded(child: Slider(
                    min: 0, max: 100, divisions: 20,
                    value: selected!.bezierEdgeSmooth.clamp(0, 100).toDouble(),
                    onChanged: (value) => _updateToolPanel(() => selected!.bezierEdgeSmooth = value),
                  )),
                ]),
              )),
            _contextTool('Optimize path', Icons.auto_awesome_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.optimize(path.bezierNodes);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Mirror H', Icons.flip_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.mirror(path.bezierNodes, horizontal: true);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Reverse', Icons.swap_horiz_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.reverse(path.bezierNodes);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Toggle corner', Icons.rounded_corner, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier || path.bezierPoints.isEmpty) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                final last = path.bezierNodes.last;
                final type = last.type == BezierNodeType.corner ? BezierNodeType.smooth : BezierNodeType.corner;
                path.bezierNodes[path.bezierNodes.length - 1] = last.copyWith(type: type,
                  inHandle: type == BezierNodeType.corner ? Offset.zero : last.inHandle,
                  outHandle: type == BezierNodeType.corner ? Offset.zero : last.outHandle);
              });
            }),
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval) ...[
              _contextTool('Compare', Icons.compare_rounded, showBezierComparison),
              _contextTool('Cancel trace', Icons.close_rounded, cancelBezierArtwork),
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
            ],
            _contextTool('Create logo', Icons.done_all, () {
              var path = selected;
              if (path == null || path.kind != LayerKind.bezier) add(LayerKind.bezier);
              path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isEmpty) {
                _updateToolPanel(() => path!.bezierPoints.addAll(const [Offset(.15,.5), Offset(.5,.15), Offset(.85,.5), Offset(.5,.85)]));
              }
            }),
            ]),
          )),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'shape' && layer != null && layer.kind == LayerKind.shape) {
      Widget shapeTypeButton(String type, IconData icon) {
        final isSelected = layer.shapeType == type;
        return SizedBox(
          width: 66,
          height: 34,
          child: OutlinedButton(
            onPressed: () {
              if (isSelected) return;
              _recordHistory();
              _updateToolPanel(() {
                layer.shapeType = type;
                layer.name = type;
              });
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              side: BorderSide(color: isSelected ? studioAccent : studioBorder),
              backgroundColor: isSelected
                  ? studioAccent.withValues(alpha: .14)
                  : studioSurface,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: isSelected ? studioAccent : studioMuted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    type,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.white : studioMuted,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      void applyShapeGradient(List<Color> colors) {
        if (colors.length < 2) return;
        _recordHistory();
        _updateToolPanel(() {
          layer.shapeGradientEnabled = true;
          layer.gradientConfig = null;
          layer.gradientStart = colors[0];
          layer.gradientEnd = colors[1];
          layer.gradientStartOpacity = colors[0].opacity;
          layer.gradientEndOpacity = colors[1].opacity;
          layer.color = colors[0];
        });
      }

      return Container(
        height: (MediaQuery.sizeOf(context).height * .30).clamp(174.0, 205.0),
        color: studioPanel,
        padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
        child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'SHAPE TOOLS',
                    style: TextStyle(
                      color: studioBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit shape details',
                  visualDensity: VisualDensity.compact,
                  onPressed: editShape,
                  icon: const Icon(Icons.tune, color: studioMuted, size: 18),
                ),
                IconButton(
                  tooltip: 'Duplicate shape',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => duplicateLayer(layer.id),
                  icon: const Icon(Icons.copy, color: studioMuted, size: 17),
                ),
                IconButton(
                  tooltip: 'Delete shape',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => deleteLayer(layer.id),
                  icon: const Icon(Icons.delete_outline, color: studioMuted, size: 18),
                ),
                IconButton(
                  tooltip: 'Close shape controls',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    inlineEditor = null;
                    showContextToolbar = false;
                  }),
                  icon: const Icon(Icons.close, color: studioMuted, size: 18),
                ),
              ],
            ),
            SizedBox(
              height: 38,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    shapeTypeButton('Rectangle', Icons.crop_square),
                    const SizedBox(width: 5),
                    shapeTypeButton('Circle', Icons.circle_outlined),
                    const SizedBox(width: 5),
                    shapeTypeButton('Triangle', Icons.change_history),
                    const SizedBox(width: 5),
                    shapeTypeButton('Star', Icons.star_outline),
                    const SizedBox(width: 5),
                    shapeTypeButton('Polygon', Icons.hexagon_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Tooltip(
                  message: 'Open Color Theory',
                  child: Material(
                    color: layer.color.withValues(alpha: .18),
                    shape: const CircleBorder(side: BorderSide(color: studioBorder)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _showWheelColorPicker(
                        initialColor: layer.color,
                        onColor: (color) {
                          _recordHistory();
                          _updateToolPanel(() {
                            layer.color = color;
                            layer.shapeGradientEnabled = false;
                            layer.gradientConfig = null;
                          });
                        },
                        onGradient: applyShapeGradient,
                      ),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: layer.color,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white70, width: 1.3),
                            ),
                            child: const Align(
                              alignment: Alignment.bottomRight,
                              child: Icon(Icons.colorize, size: 10, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showColorStudio(
                      initialColor: layer.gradientStart,
                      startWithGradient: true,
                      onColor: (color) {
                        _recordHistory();
                        _updateToolPanel(() {
                          layer.color = color;
                          layer.shapeGradientEnabled = false;
                          layer.gradientConfig = null;
                        });
                      },
                      onGradient: applyShapeGradient,
                    ),
                    icon: const Icon(Icons.gradient, size: 16),
                    label: const Text('Gradient', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openAdvancedGradientEditor(layer),
                    icon: const Icon(Icons.tune, size: 16),
                    label: const Text('Advanced', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(
                  width: 48,
                  child: Text('Radius', style: TextStyle(color: studioMuted, fontSize: 10)),
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 56,
                    divisions: 28,
                    value: layer.shapeRadius.clamp(0, 56).toDouble(),
                    onChangeStart: (_) => _recordHistory(),
                    onChanged: (value) => _updateToolPanel(() => layer.shapeRadius = value),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    '${layer.shapeRadius.round()} px',
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _recordHistory();
                    _updateToolPanel(() {
                      layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3;
                    });
                  },
                  icon: Icon(
                    layer.shapeStrokeWidth > 0 ? Icons.border_clear : Icons.border_outer,
                    size: 14,
                  ),
                  label: Text(
                    layer.shapeStrokeWidth > 0 ? 'Outline on' : 'Outline',
                    style: const TextStyle(fontSize: 9),
                  ),
                ),
                const SizedBox(width: 7),
                const Text('Opacity', style: TextStyle(color: studioMuted, fontSize: 9)),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 1,
                    divisions: 20,
                    value: layer.opacity.clamp(0, 1).toDouble(),
                    onChangeStart: (_) => _recordHistory(),
                    onChanged: (value) => _updateToolPanel(() => layer.opacity = value),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${(layer.opacity * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
          ],
        )),
      );
    }

    if (inlineEditor == 'blend' && layer != null) {
      const modes = <String>['Normal','Multiply','Screen','Overlay','Darken','Lighten','Color Dodge','Color Burn','Hard Light','Soft Light','Difference','Exclusion','Hue','Saturation','Color','Luminosity'];
      return Container(height: 78, color: const Color(0xFF100B26),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(children: [
          const Icon(Icons.layers_outlined, color: studioBlue, size: 20),
          const SizedBox(width: 7),
          const Text('Blend', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(width: 7),
          Expanded(child: DropdownButtonFormField<String>(
            value: modes.contains(layer.blendModeName) ? layer.blendModeName : 'Normal',
            isExpanded: true, dropdownColor: studioPanel,
            style: const TextStyle(color: Colors.white, fontSize: 11),
            decoration: const InputDecoration(labelText: 'Mode', isDense: true, labelStyle: TextStyle(color: Colors.white60, fontSize: 10)),
            items: modes.map((mode) => DropdownMenuItem(value: mode, child: Text(mode))).toList(),
            onChanged: (mode) { if (mode == null) return; _recordHistory(); _updateToolPanel(() => layer.blendModeName = mode); },
          )),
          const SizedBox(width: 6),
          OutlinedButton.icon(
            onPressed: () => _showColorStudio(initialColor: layer.blendColor, onColor: (color) {
              _recordHistory(); _updateToolPanel(() => layer.blendColor = color);
            }),
            icon: const Icon(Icons.palette_outlined, size: 14),
            label: const Text('Tint', style: TextStyle(fontSize: 10)),
          ),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'colour' && layer != null) {
      void applySolidColor(Color colour) {
        _recordHistory();
        _updateToolPanel(() {
          layer.color = colour;
          layer.gradientConfig = null;
          if (layer.kind == LayerKind.text || layer.kind == LayerKind.image || layer.kind == LayerKind.bezier) {
            layer.gradientEnabled = false;
          }
          // Images render solid transparency through the layer opacity
          // channel instead of tinting or destructively changing photo pixels.
          if (layer.kind == LayerKind.image) {
            layer.opacity = colour.opacity.clamp(0.0, 1.0).toDouble();
          }
          if (layer.kind == LayerKind.shape) layer.shapeGradientEnabled = false;
        });
      }

      void applyGradientColors(List<Color> colors) {
        if (colors.length < 2) return;
        _recordHistory();
        _updateToolPanel(() {
          layer.color = colors.first;
          layer.gradientConfig = null;
          layer.gradientStart = colors[0];
          layer.gradientEnd = colors[1];
          layer.gradientStartOpacity = colors[0].opacity;
          layer.gradientEndOpacity = colors[1].opacity;
          if (layer.kind == LayerKind.shape) {
            layer.shapeGradientEnabled = true;
          } else {
            layer.gradientEnabled = true;
          }
        });
      }

      return Container(
        height: 64,
        color: studioPanel,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            Tooltip(
              message: 'Open Color Theory',
              child: Material(
                color: layer.color.withValues(alpha: .18),
                shape: const CircleBorder(side: BorderSide(color: studioBorder)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _showWheelColorPicker(
                    initialColor: layer.color,
                    onColor: applySolidColor,
                    onGradient: applyGradientColors,
                  ),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: Container(
                        width: 23,
                        height: 23,
                        decoration: BoxDecoration(
                          color: layer.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70, width: 1.4),
                        ),
                        child: const Align(
                          alignment: Alignment.bottomRight,
                          child: Icon(Icons.colorize, size: 11, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showColorStudio(
                  initialColor: layer.gradientStart,
                  startWithGradient: true,
                  onColor: applySolidColor,
                  onGradient: applyGradientColors,
                ),
                icon: const Icon(Icons.gradient, size: 17),
                label: const Text('Gradient', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: const BorderSide(color: studioBorder),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openAdvancedGradientEditor(layer),
                icon: const Icon(Icons.tune, size: 17),
                label: const Text('Advanced', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: BorderSide(color: studioAccent.withValues(alpha: .65)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
            ),
            const SizedBox(width: 5),
            closeEditor(),
          ],
        ),
      );
    }

    if (activeTab == 1 && layer != null && layer.kind == LayerKind.text) {
      return _buildTextInspector(layer, closeEditor);
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, editText);
        } else {
          addTool('Edit text', Icons.edit, editText);
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          // Keep Font at the start of the horizontal toolbar so it is immediately
          // visible and reachable on narrow phone screens.
          addTool('Font', Icons.font_download_outlined, showFontLibrary);
          addTool(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () {
            _recordHistory(); _updateToolPanel(() => layer.bold = !layer.bold);
          });
          addTool(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () {
            _recordHistory(); _updateToolPanel(() => layer.italic = !layer.italic);
          });
          addTool('Size +', Icons.add, () {
            _recordHistory(); _updateToolPanel(() => layer.fontSize = (layer.fontSize + 2).clamp(12.0, 180.0).toDouble());
          });
          addTool('Size −', Icons.remove, () {
            _recordHistory(); _updateToolPanel(() => layer.fontSize = (layer.fontSize - 2).clamp(12.0, 180.0).toDouble());
          });
          addTool(layer.shadowEnabled ? 'Shadow on' : 'Shadow', Icons.blur_on, () {
            _recordHistory(); _updateToolPanel(() => layer.shadowEnabled = !layer.shadowEnabled);
          });
          addTool(layer.outlineWidth > 0 ? 'Stroke on' : 'Stroke', Icons.border_color, () {
            _recordHistory(); _updateToolPanel(() => layer.outlineWidth = layer.outlineWidth > 0 ? 0 : 2);
          });
          addTool(layer.gradientEnabled ? 'Gradient on' : 'Gradient', Icons.gradient, () {
            _recordHistory(); _updateToolPanel(() => layer.gradientEnabled = !layer.gradientEnabled);
          });
          addTool('Center', Icons.align_horizontal_center, () {
            _recordHistory(); _updateToolPanel(() { layer.x = .5; layer.y = .5; });
          });
          addTool('Uppercase', Icons.text_fields, () {
            _recordHistory(); _updateToolPanel(() => layer.uppercase = !layer.uppercase);
          });
          addTool(layer.backgroundEnabled ? 'Text BG on' : 'Text BG', Icons.format_color_fill, () {
            _recordHistory(); _updateToolPanel(() => layer.backgroundEnabled = !layer.backgroundEnabled);
          });
          addTool('Spacing +', Icons.space_bar, () {
            _recordHistory(); _updateToolPanel(() => layer.letterSpacing = (layer.letterSpacing + .5).clamp(-2.0, 20.0).toDouble());
          });
          addTool('Spacing −', Icons.compress, () {
            _recordHistory(); _updateToolPanel(() => layer.letterSpacing = (layer.letterSpacing - .5).clamp(-2.0, 20.0).toDouble());
          });
          addTool(layer.locked ? 'Unlock' : 'Lock', layer.locked ? Icons.lock_open : Icons.lock,
            () => toggleLayerLock(layer.id));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 2:
        for (final item in [
          ('Rectangle', Icons.crop_square), ('Circle', Icons.circle_outlined),
          ('Triangle', Icons.change_history), ('Star', Icons.star_outline), ('Polygon', Icons.hexagon_outlined),
        ]) {
          addTool(item.$1, item.$2, () => addShape(item.$1));
        }
        if (layer != null && layer.kind == LayerKind.shape) {
          addTool('Shape settings', Icons.tune, () => setState(() => inlineEditor = 'shape'));
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));

          addTool('Flip', Icons.flip, () => _updateToolPanel(() => layer.flipHorizontal = !layer.flipHorizontal));
          addTool('Brighten', Icons.brightness_high, () => _updateToolPanel(() => layer.brightness = (layer.brightness + .1).clamp(-1.0, 1.0).toDouble()));
          addTool('Dim', Icons.brightness_low, () => _updateToolPanel(() => layer.brightness = (layer.brightness - .1).clamp(-1.0, 1.0).toDouble()));
        }
        break;
      case 4:
        addTool('Select all', Icons.select_all, () {
          setState(() => selectedIds..clear()..addAll(layers.map((item) => item.id)));
        });
        if (layer != null) {
          addTool(layer.locked ? 'Unlock' : 'Lock', layer.locked ? Icons.lock_open : Icons.lock,
            () => toggleLayerLock(layer.id));
          addTool('Forward', Icons.flip_to_front, () => changeLayerOrder(layer.id, -1));
          addTool('Backward', Icons.flip_to_back, () => changeLayerOrder(layer.id, 1));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        // Keep Blend and Eraser easy to discover in the More tools panel,
        // regardless of whether the selected object is text, a shape, or an image.
        if (layer != null) {
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
        }
        // Put Canvas size first so it is reachable without horizontal scrolling.
        addTool('Account', Icons.account_circle_outlined, _openAccountSettings);
        addTool('Image size', Icons.aspect_ratio, _openCanvasSizeTool);
        addTool('VELTRIX LABS', Icons.science_outlined, _openVeltrixLabs);
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, openTextTool);
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import image', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
        addTool('Image filters', Icons.filter_vintage_rounded, () {
          final image = selected;
          if (image == null || image.kind != LayerKind.image) {
            toast('Select an image layer to use image filters.');
            return;
          }
          _updateToolPanel(() => image.imageFilter =
            image.imageFilter == 'Original' ? 'Mono' :
            image.imageFilter == 'Mono' ? 'Warm' :
            image.imageFilter == 'Warm' ? 'Cool' :
            image.imageFilter == 'Cool' ? 'Vintage' : 'Original');
        });
        addTool('Blur effect', Icons.blur_on_rounded, () {
          final image = selected;
          if (image == null || image.kind != LayerKind.image) {
            toast('Select an image layer to adjust blur.');
            return;
          }
          _updateToolPanel(() => image.blur = image.blur >= 12 ? 0 : image.blur + 2);
        });
        addTool('Opacity', Icons.opacity_rounded, () {
          final item = selected;
          if (item == null) { toast('Select an object first.'); return; }
          _updateToolPanel(() => item.opacity = item.opacity <= .2 ? 1 : item.opacity - .2);
        });
        addTool('Flip horizontal', Icons.flip_rounded, () {
          final item = selected;
          if (item == null) { toast('Select an object first.'); return; }
          _updateToolPanel(() => item.flipHorizontal = !item.flipHorizontal);
        });
        break;
      default:
        for (final name in ['Ivory', 'Midnight', 'Sunset', 'Ocean', 'Violet']) {
          addTool(name, Icons.palette_outlined, () => _updateToolPanel(() {
            canvasBackgroundColors = switch (name) {
              'Midnight' => [const Color(0xFF111827), const Color(0xFF273449)],
              'Sunset' => [const Color(0xFFFF8066), const Color(0xFFFFC857)],
              'Ocean' => [const Color(0xFF123C69), const Color(0xFF2A9D8F)],
              'Violet' => [const Color(0xFF42275A), const Color(0xFF734B6D)],
              _ => [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)],
            };
          }));
        }
        addTool('Square', Icons.crop_square, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1080; }));
        addTool('Portrait', Icons.crop_portrait, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1350; }));
        addTool('Story', Icons.phone_android, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1920; }));
        break;
    }
    // Universal selected-object action: keep Eraser visible in the contextual shelf
    // regardless of whether the active object is text, a shape, or an image.
    if (layer != null) {
      addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
    }
    if (layer != null && !layer.locked) {
      addTool('Rotate', Icons.rotate_right_rounded, () {
        _recordHistory();
        setState(() => layer.rotation += math.pi / 12);
      });
    }
    final toolTitle = switch (activeTab) {
      0 => 'CANVAS TOOLS', 1 => 'TEXT TOOLS', 2 => 'SHAPE TOOLS',
      3 => 'IMAGE TOOLS', 4 => 'LAYER TOOLS', 5 => 'ADVANCED TOOLS',
      _ => 'DESIGN TOOLS',
    };
    return Container(
      // Keep the text shelf's viewport reservation while its object is
      // deselected; otherwise the artboard jumps vertically by 35 px.
      height: activeTab == 1 ? 154 : 84,
      decoration: const BoxDecoration(
        color: Color(0xFF08051B),
        border: Border(top: BorderSide(color: Color(0xFF352126)), bottom: BorderSide(color: Color(0xFF352126))),
      ),
      child: Column(children: [
        SizedBox(height: 21, child: Padding(
          padding: const EdgeInsets.only(left: 13, right: 4),
          child: Row(children: [
            Expanded(child: Text(toolTitle, style: const TextStyle(
              color: Color(0xFFD84A55), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4))),
            closeEditor(),
          ]),
        )),
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(children: actions),
        )),
      ]),
    );
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, size) {
    if (_showWelcome) return _buildWelcomeScreen(context, size.maxWidth);
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Stack(children: [
      Column(children: [
      if (desktop)
        _TopToolbar(
          onAdd: showAddMenu,
          onSave: importImage,
          onSaveProject: showSaveMenu,
          onShare: showShareMenu,
          onText: openTextTool,
          onQuotes: addQuoteText,
          onFonts: showFontLibrary,
          onMore: showMoreTools,
          onUndo: undo,
          onRedo: redo,
          onDelete: selected == null ? null : () => deleteLayer(selectedId),
          zoom: zoom,
          zoomMode: zoomMode,
          onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
          onZoomIn: () => _updateCanvasZoom(zoom + .1),
          onZoomOut: () => _updateCanvasZoom(zoom - .1),
          onZoomReset: resetCanvasZoom,
          onGrid: () => setState(() => grid = !grid),
          onLayers: showLayers,
        )
      else
        AnimatedSize(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: ClipRect(child: Align(
            heightFactor: _focusMode ? 0 : 1,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeInOutCubic,
              offset: _focusMode ? const Offset(-1, 0) : Offset.zero,
              child: _TopToolbar(
                onAdd: showAddMenu,
                onSave: importImage,
                onSaveProject: showSaveMenu,
                onShare: showShareMenu,
                onText: openTextTool,
                onQuotes: addQuoteText,
                onFonts: showFontLibrary,
                onMore: showMoreTools,
                onUndo: undo,
                onRedo: redo,
                onDelete: selected == null ? null : () => deleteLayer(selectedId),
                zoom: zoom,
                zoomMode: zoomMode,
                onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
                onZoomIn: () => _updateCanvasZoom(zoom + .1),
                onZoomOut: () => _updateCanvasZoom(zoom - .1),
                onZoomReset: resetCanvasZoom,
                onGrid: () => setState(() => grid = !grid),
                onLayers: showLayers,
              ),
            ),
          )),
        ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onClearSelection: clearCanvasSelection, onDragSelect: selectLayer, onZoomStart: _beginCanvasZoom, onZoomScaleUpdate: _applyCanvasZoomScale, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onWidthResize: stretchLayerWidth, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 270, child: _DesktopLayers(
              layers: layers, selectedId: selectedId, onSelect: openSelectedTools,
              onReorder: _reorderLayers,
              onVisibility: (id) { final item = layers.firstWhere((layer) => layer.id == id); _recordHistory(); setState(() => item.visible = !item.visible); },
              onLock: toggleLayerLock, onDuplicate: duplicateLayer, onDelete: deleteLayer,
            )),
          ])
        : Stack(
            fit: StackFit.expand,
            children: [
              Row(children: [
                // Animate the rail's layout width to zero in focus mode so
                // the canvas receives the released space. Canvas coordinates
                // and layer data are untouched; only the viewport is resized.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeInOutCubic,
                  width: _mobileRailHidden ? 0 : 60,
                  child: _mobileRailHidden
                      ? const SizedBox.shrink()
                      : _MobileToolRail(
                          hidden: false,
                          onToggleVisibility: () => setState(() => _mobileRailHidden = true),
                          onText: openTextTool,
                          onShape: openShapeTool,
                          onImage: openImageTool,
                          onMore: showMoreTools,
                        ),
                ),
                Expanded(
                  child: _CanvasArea(
                    repaintKey: canvasKey,
                    layers: layers,
                    selectedId: exportingCanvas ? -1 : selectedId,
                    zoom: zoom,
                    zoomMode: zoomMode,
                    grid: grid && !exportingCanvas,
                    backgroundColors: canvasBackgroundColors,
                    backgroundImageData: canvasBackgroundImageData,
                    canvasWidth: canvasWidth,
                    canvasHeight: canvasHeight,
                    onSelect: openSelectedTools,
                    onClearSelection: clearCanvasSelection,
                    onDragSelect: selectLayer,
                    onZoomStart: _beginCanvasZoom,
                    onZoomScaleUpdate: _applyCanvasZoomScale,
                    onMove: moveLayer,
                    onMoveStart: _recordHistory,
                    onMoveEnd: endLayerMove,
                    onResize: resizeLayer,
                    onWidthResize: stretchLayerWidth,
                    onRotate: rotateLayer,
                    verticalGuideX: exportingCanvas ? null : verticalGuideX,
                    horizontalGuideY: exportingCanvas ? null : horizontalGuideY,
                  ),
                ),
              ]),
              // Keep the transparent toggle at the exact same screen
              // position while the rail is collapsed. It floats over the
              // expanded canvas without reserving any layout width.
              if (_mobileRailHidden)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 60,
                  child: _MobileToolRail(
                    hidden: true,
                    onToggleVisibility: () => setState(() => _mobileRailHidden = false),
                    onText: openTextTool,
                    onShape: openShapeTool,
                    onImage: openImageTool,
                    onMore: showMoreTools,
                  ),
                ),
            ],
          )),
      if (!desktop)
        AnimatedSize(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.bottomCenter,
          child: ClipRect(child: Align(
            heightFactor: _focusMode ? 0 : 1,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeInOutCubic,
              offset: _focusMode ? const Offset(-1, 0) : Offset.zero,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (showContextToolbar) _buildContextToolbar(),
                _BottomBar(
                  active: activeTab,
                  onTap: _openToolPanel,
                  onProjects: openProject,
                  onToggleFocus: _toggleFocusMode,
                ),
              ]),
            ),
          )),
        ),
        if (!desktop) const HarmonyAdsBanner(),
      ]),
      // The mobile top-right LAYERS action toggles this overlay. The state
      // previously changed, but the panel was never added to the active Stack.
      if (!desktop && layersPanelOpen) _buildFloatingLayersPanel(),
      if (_focusMode)
        Positioned(bottom: 18, left: 0, right: 0,
          child: Center(child: _FloatingFocusButton(onTap: _toggleFocusMode))),
    ])));
  });
  }
}

class _VeltrixWelcomeMarkPainter extends CustomPainter {
  const _VeltrixWelcomeMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = const LinearGradient(colors: [Color(0xFFE34B55), Color(0xFFA51C2B), Color(0xFF7A1420), Color(0xFFD13A49)]).createShader(rect);
    final v = Path()
      ..moveTo(size.width * .20, size.height * .12)
      ..lineTo(size.width * .38, size.height * .12)
      ..lineTo(size.width * .50, size.height * .88)
      ..lineTo(size.width * .62, size.height * .12)
      ..lineTo(size.width * .80, size.height * .12);
    canvas.drawPath(v, Paint()..shader = gradient..style = PaintingStyle.stroke..strokeWidth = size.width * .035..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round);
    final infinity = Path()
      ..moveTo(size.width * .50, size.height * .54)
      ..cubicTo(size.width * .31, size.height * .24, size.width * .09, size.height * .34, size.width * .09, size.height * .54)
      ..cubicTo(size.width * .09, size.height * .80, size.width * .32, size.height * .83, size.width * .50, size.height * .54)
      ..cubicTo(size.width * .68, size.height * .25, size.width * .91, size.height * .34, size.width * .91, size.height * .54)
      ..cubicTo(size.width * .91, size.height * .80, size.width * .68, size.height * .83, size.width * .50, size.height * .54);
    canvas.drawPath(infinity, Paint()..shader = gradient..style = PaintingStyle.stroke..strokeWidth = size.width * .045..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }
  @override
  bool shouldRepaint(covariant _VeltrixWelcomeMarkPainter oldDelegate) => false;
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onQuotes, required this.onFonts, required this.onMore,
    required this.onSaveProject, required this.onUndo, required this.onRedo, required this.onDelete, required this.zoom, required this.zoomMode,
    required this.onZoomModeToggle, required this.onZoomIn, required this.onZoomOut, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onSaveProject, onShare, onText, onQuotes, onFonts, onMore, onUndo, onRedo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle, onZoomIn, onZoomOut, onZoomReset;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth <= 430;
    final shortScreen = MediaQuery.sizeOf(context).height <= 620;
    // On phones, divide the available width evenly between all seven actions.
    // This keeps MORE flush with the right edge instead of leaving a dead gap.
    final headerActionWidth = compact ? null : 76.0;
    return Container(
      height: shortScreen ? 68 : MediaQuery.sizeOf(context).height <= 800 ? 126 : compact ? 132 : 136,
      decoration: const BoxDecoration(
        color: Color(0xFF08090B),
        border: Border(bottom: BorderSide(color: Color(0xFF292326), width: 1)),
      ),
      child: Column(children: [
        SizedBox(
          height: shortScreen ? 36 : MediaQuery.sizeOf(context).height <= 800 ? 62 : compact ? 66 : 68,
          child: LayoutBuilder(builder: (context, constraints) {
            final actionWidth = headerActionWidth ?? constraints.maxWidth / 7;
            return SizedBox(
              width: constraints.maxWidth,
              child: Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                  _headerAction('NEW', Icons.add_rounded, onAdd, tooltip: 'Add', width: actionWidth),
                  _headerAction('IMPORT', Icons.file_download_outlined, onSave, tooltip: 'Import image', width: actionWidth),
                  _headerAction('SHARE', Icons.share_outlined, onShare, tooltip: 'Share / export', width: actionWidth),
                  _headerAction('QUOTES', Icons.format_quote_rounded, onQuotes, tooltip: 'Add quote', width: actionWidth),
                  _headerAction('TEXT', Icons.text_fields_rounded, onText, active: true, tooltip: 'Text', width: actionWidth),
                  _headerAction('FONT', Icons.text_fields_outlined, onFonts, tooltip: 'Font Library', width: actionWidth),
                  _headerAction('MORE', Icons.more_horiz_rounded, onMore, tooltip: 'More tools', width: actionWidth),
                ]),
            );
          }),
        ),
        Container(height: 1, color: const Color(0xFF242124)),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          // Give the zoom controls a genuinely wider, dedicated area.
          // The previous equal sixth-width cell forced FittedBox to shrink
          // the whole group, making the controls look unchanged on phones.
          final zoomWidth = constraints.maxWidth * .34;
          final actionWidth = (constraints.maxWidth - zoomWidth) / 5;
          return SizedBox(
            width: constraints.maxWidth,
            child: Row(children: [
              _secondaryAction('SAVE', Icons.save_outlined, onSaveProject, width: actionWidth),
              _secondaryAction('UNDO', Icons.undo_rounded, onUndo, width: actionWidth),
              _secondaryAction('REDO', Icons.redo_rounded, onRedo, width: actionWidth),
              SizedBox(
                width: zoomWidth,
                height: double.infinity,
                child: Center(
                  // Keep the zoom controls visually prominent, but scale the
                  // group down only when a very narrow phone/test viewport
                  // cannot fit all three controls inside its equal-width cell.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: 'Zoom out',
                        onPressed: onZoomOut,
                        icon: const Icon(Icons.remove, color: Color(0xFFBFC0C5), size: 26),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 30, height: 48),
                      ),
                      Tooltip(
                        message: zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
                        child: InkWell(
                          onTap: onZoomModeToggle,
                          onLongPress: onZoomReset,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                            child: Text(
                              '${(zoom * 100).round()}%',
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Return canvas to 100%',
                        onPressed: onZoomReset,
                        icon: const Icon(Icons.zoom_out_map_rounded, color: Color(0xFFBFC0C5), size: 21),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 26, height: 48),
                      ),
                      IconButton(
                        tooltip: 'Zoom in',
                        onPressed: onZoomIn,
                        icon: const Icon(Icons.add, color: Color(0xFFE34B55), size: 26),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 30, height: 48),
                      ),
                    ]),
                  ),
                ),
              ),
              _secondaryAction('GRID', Icons.grid_on_rounded, onGrid, width: actionWidth),
              _secondaryAction('LAYERS', Icons.layers_outlined, onLayers, width: actionWidth),
            ]),
          );
        })),
      ]),
    );
  }

  Widget _headerAction(String label, IconData icon, VoidCallback action, {
    bool active = false, String? tooltip, required double width,
  }) => Tooltip(message: tooltip ?? label, child: InkWell(onTap: action, child: Container(
      width: width, height: double.infinity,
      decoration: BoxDecoration(
        color: active ? const Color(0x22D93448) : Colors.transparent,
        border: Border(left: BorderSide(color: const Color(0xFF29272A), width: .7),
          bottom: active ? const BorderSide(color: Color(0xFFE34B55), width: 2) : BorderSide.none),
      ),
      child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 23, color: active ? const Color(0xFFFF5968) : const Color(0xFFE6E2E4)),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(fontSize: 8, letterSpacing: .6,
          color: active ? const Color(0xFFFF5968) : const Color(0xFFE6E2E4))),
      ]))),
    )));

  Widget _secondaryAction(String label, IconData icon, VoidCallback action, {required double width}) {
    final tooltip = switch (label) {
      'SAVE' => 'Save project', 'UNDO' => 'Undo', 'REDO' => 'Redo',
      'GRID' => 'Grid', 'LAYERS' => 'Layers panel', _ => label,
    };
    return SizedBox(width: width, child: Tooltip(message: tooltip, child: InkWell(onTap: action, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 19, color: const Color(0xFFE34B55)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 7, color: Color(0xFFB9B3B7), letterSpacing: .4)),
    ]))))));
  }

}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  MemoryImage? _provider;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadImage(widget.imageData);
  }

  Future<void> _loadImage(String data) async {
    final generation = ++_loadGeneration;
    // Tiny thumbnails and test/sample images decode immediately; larger
    // imported assets are decoded away from the UI isolate.
    if (data.length <= 512 * 1024) {
      try {
        _provider = MemoryImage(base64Decode(data));
      } catch (_) {
        _provider = null;
      }
      return;
    }
    try {
      final bytes = await compute(_decodeBase64Image, data,
        debugLabel: 'Decode canvas background bytes');
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _provider = MemoryImage(bytes));
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _provider = null);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) _loadImage(widget.imageData);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) return const SizedBox.expand();
    return RepaintBoundary(
      child: Image(
        key: const ValueKey('veltrix-locked-canvas-background'),
        image: provider,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.onZoomStart, required this.onZoomScaleUpdate, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onClearSelection, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onWidthResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final ValueChanged<ScaleStartDetails> onZoomStart;
  final ValueChanged<ScaleUpdateDetails> onZoomScaleUpdate;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
  final int canvasWidth;
  final int canvasHeight;
  final ValueChanged<int> onSelect;
  final VoidCallback onClearSelection;
  final ValueChanged<int> onDragSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final double? verticalGuideX;
  final double? horizontalGuideY;
  final void Function(int, double, double, double) onResize;
  final void Function(int, double, double) onWidthResize;
  final void Function(int, double) onRotate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final aspect = canvasWidth / canvasHeight;
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasArtwork = RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 0)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen, canvasZoom: zoom,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 // The layer reports global pointer movement converted back
                 // into unscaled artboard pixels. Do not apply the canvas
                 // aspect ratio or object transform a second time here.
                 onMove: (delta) => onMove(layer.id, delta, side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta, side, canvasHeightOnScreen),
                 onWidthResize: (delta) => onWidthResize(layer.id, delta, side),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ));
    final scaledCanvasArtwork = Transform.scale(
      scale: zoom,
      alignment: Alignment.center,
      child: canvasArtwork,
    );
    return Container(
       color: studioDark,
      // The viewport stays fixed. Only the artboard scales around its centre;
      // no pan or translation can move the editor while zooming.
      child: zoomMode
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: onZoomStart,
            onScaleUpdate: onZoomScaleUpdate,
            child: ClipRect(child: Stack(
              alignment: Alignment.center,
              children: [scaledCanvasArtwork],
            )),
          )
        : GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onClearSelection,
            // Preserve the zoomed artboard when returning to object editing.
            child: ClipRect(child: Stack(
              alignment: Alignment.center,
              children: [scaledCanvasArtwork],
            )),
          ),
    );
  });
}

class _CapturedResizeHandle extends StatefulWidget {
  const _CapturedResizeHandle({
    super.key,
    required this.onStart,
    required this.onDelta,
    required this.onEnd,
    required this.child,
  });

  final VoidCallback onStart;
  final ValueChanged<Offset> onDelta;
  final VoidCallback onEnd;
  final Widget child;

  @override
  State<_CapturedResizeHandle> createState() => _CapturedResizeHandleState();
}

class _CapturedResizeHandleState extends State<_CapturedResizeHandle> {
  int? _activePointer;
  Offset? _lastGlobalPosition;

  // Keep routing the active pointer globally after the initial hit. The
  // handle can move as its layer is resized, and the finger can leave its
  // hit area; neither should interrupt the current drag.
  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _lastGlobalPosition = event.position;
    GestureBinding.instance.pointerRouter.addRoute(
      event.pointer, _handleRoutedPointerEvent,
    );
    widget.onStart();
  }

  void _handleRoutedPointerEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      final previous = _lastGlobalPosition;
      if (previous != null) widget.onDelta(event.position - previous);
      _lastGlobalPosition = event.position;
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _finishPointer(event.pointer);
    }
  }

  void _finishPointer(int pointer) {
    if (pointer != _activePointer) return;
    GestureBinding.instance.pointerRouter.removeRoute(
      pointer, _handleRoutedPointerEvent,
    );
    _activePointer = null;
    _lastGlobalPosition = null;
    widget.onEnd();
  }

  @override
  void dispose() {
    final pointer = _activePointer;
    if (pointer != null) {
      GestureBinding.instance.pointerRouter.removeRoute(
        pointer, _handleRoutedPointerEvent,
      );
      _activePointer = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handlePointerDown,
        // Keep a local release fallback as well as the global route. Some
        // platforms deliver the terminal event through the hit-test path
        // while the handle is rebuilding during a resize.
        onPointerUp: (event) => _finishPointer(event.pointer),
        onPointerCancel: (event) => _finishPointer(event.pointer),
        child: widget.child,
      ),
    );
  }
}

/// Retains the decoded frame across editor rebuilds (including every drag tick).
/// Image.memory creates a new MemoryImage provider on each build; without
/// gapless playback that can briefly clear the old frame while the new provider
/// resolves, making a dragged image appear to disappear and then return.
class _CanvasLayerImage extends StatefulWidget {
  const _CanvasLayerImage({super.key, required this.imageData});

  final String imageData;

  @override
  State<_CanvasLayerImage> createState() => _CanvasLayerImageState();
}

class _CanvasLayerImageState extends State<_CanvasLayerImage> {
  MemoryImage? _provider;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadImage(widget.imageData);
  }

  Future<void> _loadImage(String data) async {
    final generation = ++_loadGeneration;
    if (data.length <= 512 * 1024) {
      try {
        _provider = MemoryImage(base64Decode(data));
      } catch (_) {
        _provider = null;
      }
      return;
    }
    try {
      final bytes = await compute(_decodeBase64Image, data,
        debugLabel: 'Decode canvas image bytes');
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _provider = MemoryImage(bytes));
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _provider = null);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _CanvasLayerImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) _loadImage(widget.imageData);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return const SizedBox(width: 160, height: 160,
        child: ColoredBox(color: Color(0xFFE7E7E7)));
    }
    return Image(
      image: provider,
      width: 160,
      height: 160,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

class _CanvasLayerPanDetector extends StatefulWidget {
  const _CanvasLayerPanDetector({required this.child, required this.onTap, required this.onStart, required this.onUpdate, required this.onEnd});
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  State<_CanvasLayerPanDetector> createState() => _CanvasLayerPanDetectorState();
}

class _CanvasLayerPanDetectorState extends State<_CanvasLayerPanDetector> {
  Offset? _lastGlobalPosition;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onPanStart: (details) {
      _lastGlobalPosition = details.globalPosition;
      widget.onStart();
    },
    onPanUpdate: (details) {
      final current = details.globalPosition;
      final previous = _lastGlobalPosition;
      if (previous != null) widget.onUpdate(current - previous);
      _lastGlobalPosition = current;
    },
    onPanEnd: (_) {
      _lastGlobalPosition = null;
      widget.onEnd();
    },
    onPanCancel: () {
      _lastGlobalPosition = null;
      widget.onEnd();
    },
    child: widget.child,
  );
}

class DesignCanvasLayer extends StatelessWidget {
  const DesignCanvasLayer({super.key, required this.layer, required this.selected, required this.canvasSide, required this.canvasHeight, this.canvasZoom = 1, required this.onTap, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onWidthResize, required this.onRotate});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final double canvasHeight;
  final double canvasZoom;
  final VoidCallback onTap;
  final VoidCallback onDragSelect;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final ValueChanged<double> onResize;
  final ValueChanged<double> onWidthResize;
  final ValueChanged<double> onRotate;

  @override
  Widget build(BuildContext context) {
    Widget content;
    Size? textContentSize;
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, subpaths: layer.bezierSubpaths, nodes: layer.bezierNodes, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth, edgeSmooth: layer.bezierEdgeSmooth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, cornerRadius: layer.shapeRadius, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, gradientConfig: layer.gradientConfig, blendModeName: layer.shapeBlendMode)));
    } else if (layer.kind == LayerKind.image) {
      final imageArtwork = layer.imageData == null
        ? Container(width: 120, height: 90, color: const Color(0xFFE7E7E7),
            child: const Icon(Icons.add_photo_alternate_outlined, color: Colors.black45, size: 38))
        : ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0),
            child: ColorFiltered(colorFilter: _imageFilter(layer.imageFilter),
              child: ColorFiltered(colorFilter: _adjustmentFilter(layer.brightness, layer.contrast, layer.saturation),
                child: _CanvasLayerImage(key: ValueKey('canvas-image-${layer.id}'), imageData: layer.imageData!))));
      content = Container(
        padding: EdgeInsets.all(layer.backgroundStrokeWidth),
        decoration: BoxDecoration(
          color: layer.backgroundStrokeWidth > 0 && !layer.backgroundStrokeGradientEnabled
            ? layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0, 1)) : Colors.transparent,
          gradient: layer.backgroundStrokeWidth > 0 && layer.backgroundStrokeGradientEnabled
            ? LinearGradient(colors: [
                layer.backgroundStrokeGradientStart.withValues(alpha: layer.backgroundStrokeGradientStart.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                layer.backgroundStrokeGradientEnd.withValues(alpha: layer.backgroundStrokeGradientEnd.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
              ]) : null,
          boxShadow: layer.shadowEnabled ? [BoxShadow(
            color: (layer.shadowGradientEnabled ? layer.shadowGradientStart : layer.shadowColor).withValues(alpha: layer.shadowOpacity.clamp(0, 1)),
            blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null,
        ),
        child: layer.outlineWidth > 0 && layer.outlineGradientEnabled
          ? Container(
              padding: EdgeInsets.all(layer.outlineWidth),
              decoration: BoxDecoration(gradient: LinearGradient(colors: [
                layer.outlineGradientStart.withValues(alpha: layer.outlineGradientStart.opacity * layer.outlineOpacity.clamp(0, 1)),
                layer.outlineGradientEnd.withValues(alpha: layer.outlineGradientEnd.opacity * layer.outlineOpacity.clamp(0, 1)),
              ])),
              child: imageArtwork,
            )
          : Container(
              decoration: BoxDecoration(border: layer.outlineWidth > 0 ? Border.all(
                color: layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0, 1)),
                width: layer.outlineWidth) : null),
              child: imageArtwork,
            ),
      );
    } else {
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final textStyle = TextStyle(color: layer.color, fontSize: layer.fontSize,
        height: 1, fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
        fontStyle: layer.italic ? FontStyle.italic : FontStyle.normal,
        fontFamily: layer.fontFamily, letterSpacing: layer.letterSpacing,
        shadows: layer.shadowEnabled && !layer.shadowGradientEnabled ? [Shadow(color: layer.shadowColor.withValues(alpha: layer.shadowOpacity.clamp(0, 1)),
          blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null);
      final textPadding = 10.0 +
          (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0) +
          layer.backgroundStrokeWidth * 2;
      final textPainter = TextPainter(
        text: TextSpan(text: displayText, style: textStyle),
        textAlign: layer.textAlign,
        textDirection: Directionality.of(context),
      )..layout();
      // Match the resize handler's generous limit so text can be stretched
      // well beyond the artboard and then repositioned freely.
      final maxTextWidth = math.max(1.0, canvasSide * 4.0 - textPadding);
      final naturalTextWidth = textPainter.width;
      final textBoxWidth = (naturalTextWidth * layer.widthScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble();
      // PixelLab-style text-box resizing: line width changes with the right
      // handle, allowing words to wrap instead of horizontally compressing.
      textPainter.layout(maxWidth: textBoxWidth);
      textContentSize = Size(textBoxWidth + textPadding, textPainter.height + textPadding);
      content = Container(padding: const EdgeInsets.all(5),
        foregroundDecoration: selected ? BoxDecoration(
          border: Border.all(color: studioBlue, width: 2),
          borderRadius: BorderRadius.circular(2),
        ) : null,
        child: Container(
          padding: layer.backgroundEnabled ? EdgeInsets.all(layer.backgroundPadding) : EdgeInsets.zero,
          decoration: (layer.backgroundEnabled || layer.backgroundStrokeWidth > 0) ? BoxDecoration(
            color: layer.backgroundEnabled ? layer.textBackgroundColor : Colors.transparent,
            borderRadius: BorderRadius.circular(layer.backgroundRadius),
            border: layer.backgroundStrokeWidth > 0 && !layer.backgroundStrokeGradientEnabled ? Border.all(
              color: layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0, 1)),
              width: layer.backgroundStrokeWidth) : null,
            gradient: layer.backgroundStrokeWidth > 0 && layer.backgroundStrokeGradientEnabled
              ? LinearGradient(colors: [
                  layer.backgroundStrokeGradientStart.withValues(alpha: layer.backgroundStrokeGradientStart.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                  layer.backgroundStrokeGradientEnd.withValues(alpha: layer.backgroundStrokeGradientEnd.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                ]) : null,
            boxShadow: layer.shadowEnabled ? [BoxShadow(color: (layer.shadowGradientEnabled ? layer.shadowGradientStart : layer.shadowColor).withValues(alpha: layer.shadowOpacity.clamp(0, 1)), blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null,
          ) : null,
          child: SizedBox(width: textBoxWidth, height: textPainter.height,
            child: Stack(fit: StackFit.expand, children: [
            if (layer.shadowEnabled && layer.shadowGradientEnabled)
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(colors: [
                  layer.shadowGradientStart.withValues(alpha: layer.shadowGradientStart.opacity * layer.shadowOpacity.clamp(0, 1)),
                  layer.shadowGradientEnd.withValues(alpha: layer.shadowGradientEnd.opacity * layer.shadowOpacity.clamp(0, 1)),
                ]).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: layer.shadowBlur, sigmaY: layer.shadowBlur),
                  child: Transform.translate(
                    offset: const Offset(3, 3),
                    child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(color: Colors.white, shadows: null)),
                  ),
                ),
              ),
            if (layer.outlineWidth > 0 && layer.outlineGradientEnabled)
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(colors: [
                  layer.outlineGradientStart.withValues(alpha: layer.outlineGradientStart.opacity * layer.outlineOpacity.clamp(0, 1)),
                  layer.outlineGradientEnd.withValues(alpha: layer.outlineGradientEnd.opacity * layer.outlineOpacity.clamp(0, 1)),
                ]).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(
                  color: null, foreground: Paint()..style = PaintingStyle.stroke..color = Colors.white..strokeWidth = layer.outlineWidth)))
            else if (layer.outlineWidth > 0)
              Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(
                color: null, foreground: Paint()..style = PaintingStyle.stroke
                  ..strokeWidth = layer.outlineWidth..color = layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0, 1)))),
            if (layer.gradientEnabled)
              ShaderMask(shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0), StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1)])).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(color: Colors.white))),
            if (!layer.gradientEnabled) Text(displayText, textAlign: layer.textAlign, style: textStyle),
          ])),
        ));
    }

    // Image gradients tint the image without discarding its alpha silhouette;
    // Bezier gradients replace the path fill while preserving its geometry.
    if (layer.kind == LayerKind.image && layer.gradientEnabled) {
      content = ShaderMask(
        shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [
          StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
          StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
        ])).createShader(bounds),
        blendMode: BlendMode.modulate,
        child: content,
      );
    } else if (layer.kind == LayerKind.bezier && layer.gradientEnabled) {
      content = ShaderMask(
        shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [
          StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
          StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
        ])).createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: content,
      );
    }

    final Widget erasedContent = layer.eraseStrokes.isNotEmpty && layer.kind != LayerKind.image
        ? ClipPath(clipper: _LayerEraserClipper(layer.eraseStrokes), child: content)
        : content;
    final Widget layerContent = layer.blur > 0
        ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: layer.blur, sigmaY: layer.blur), child: erasedContent)
        : erasedContent;

    final isText = layer.kind == LayerKind.text;
    final textSize = textContentSize;
    // Keep the text layer's layout frame identical in selected and unselected
    // states. Selection controls are overlays inside this reserved frame, so
    // dismissing the nodes can never change the artwork's canvas coordinates.
    final layerLeft = isText && textSize != null
        ? layer.x * canvasSide - textSize.width / 2 - 27
        : layer.x * canvasSide;
    final layerTop = isText && textSize != null
        ? layer.y * canvasHeight - textSize.height / 2 - 32
        : layer.y * canvasHeight;

    final Widget selectionContent;
    if (isText && textSize != null) {
      selectionContent = Stack(
        key: layer.selectionBoundsKey,
        clipBehavior: Clip.none,
        children: [
          // This frame is always present, even when the selection nodes are
          // hidden. Its fixed padding prevents selected/unselected layout jumps.
          Padding(
            padding: const EdgeInsets.fromLTRB(27, 32, 27, 32),
            child: SizedBox(
              width: textSize.width,
              height: textSize.height,
              // Keep the body drag recognizer mounted before and after
              // selection. Selection is deferred until pan end so rebuilding
              // the selection handles cannot interrupt the active pointer.
              child: _CanvasLayerPanDetector(
                onTap: selected ? () {} : onTap,
                onStart: onMoveStart,
                onUpdate: (globalDelta) => onMove(
                  globalDragDeltaToCanvas(globalDelta, canvasZoom)),
                onEnd: () {
                  onMoveEnd();
                  if (!selected) onDragSelect();
                },
                child: layerContent,
              ),
            ),
          ),
          if (selected) ...[
            // Lower-left node scales the text uniformly from the corner.
            Positioned(left: 0, bottom: 18.5, width: 27, height: 27, child: GestureDetector(
              key: ValueKey('text-handle-resize-left-${layer.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              onPanStart: (_) => onMoveStart(),
              onPanUpdate: (details) => onResize((-details.delta.dx + details.delta.dy) * .7071),
              child: const _TextSelectionNode(),
            )),
            // The compact visible handle captures its pointer globally,
            // so the finger can leave the 27px node and still drag back cleanly.
            // Keep the resize grip comfortably inside the text frame so
            // it remains hit-testable on narrow phone canvases and can be
            // dragged in both directions without being clipped by the artboard.
            // Align the hit target with the text body's right edge, not
            // the outer selection frame, keeping it inside narrow phone canvases.
            Positioned(right: 27, top: 32, bottom: 32, width: 27,
              child: _CapturedResizeHandle(
                key: ValueKey('layer-handle-resize-right-${layer.id}'),
                onStart: onMoveStart,
                onDelta: (delta) => onWidthResize(globalDragDeltaToCanvas(delta, canvasZoom).dx),
                onEnd: onMoveEnd,
                child: Center(child: _TextSelectionNode(color: Color(0xFF36A9E8))),
              )),
            // Curved lower handle rotates around the text's actual centre.
            Positioned(left: 27, right: 27, bottom: 0, height: 32,
              child: _CanvasRotationHandle(
                key: ValueKey('text-handle-rotate-${layer.id}'),
                centerKey: layer.selectionBoundsKey,
                onPanStart: onMoveStart,
                onRotate: onRotate,
              )),
          ],
        ],
      );
    } else {
      selectionContent = Stack(
        key: layer.selectionBoundsKey,
        clipBehavior: Clip.none,
        children: [
          // The artwork body owns dragging; transform handles are
          // sibling hit targets and therefore keep their own gestures.
          _CanvasLayerPanDetector(
            onTap: selected ? () {} : onTap,
            onStart: onMoveStart,
            onUpdate: (globalDelta) => onMove(
              globalDragDeltaToCanvas(globalDelta, canvasZoom)),
            onEnd: () {
              onMoveEnd();
              if (!selected) onDragSelect();
            },
            child: content,
          ),
          if (selected) ...[
            // Same captured pointer tracking for images, shapes and Bezier.
            // Keep a generous touch target around each visible node. The
            // target is anchored to the transformed edge so it remains easy
            // to grab after repeated resize/reselect cycles on a phone.
            Positioned(
              // Compensate the handle's local offset as well as its size.
              // Counter-scaling alone kept the grip size fixed but caused its
              // centre to drift inward as widthScale increased, so the next
              // touch landed on the artwork instead of the visible edge.
              right: 22 / (layer.scale * layer.widthScale) - 22,
              top: 0, bottom: 0, width: 44,
              child: Transform.scale(
                // Keep the grab target a constant screen size while the
                // artwork stretches. The outer layer transforms still place
                // this grip exactly on the newly stretched right edge.
                // Transform.scale cannot combine scale with scaleX/scaleY.
                // Counter-scale each axis independently so the grip remains
                // a constant 44px touch target after repeated stretching.
                scaleX: 1 / (layer.scale * layer.widthScale),
                scaleY: 1 / layer.scale,
                child: _CapturedResizeHandle(
                  key: ValueKey('layer-handle-resize-right-${layer.id}'),
                  onStart: onMoveStart,
                  onDelta: (delta) => onWidthResize(
                    globalDragDeltaToCanvas(delta, canvasZoom).dx),
                  onEnd: onMoveEnd,
                  child: Center(child: _TransformHandle(icon: Icons.open_in_full_rounded)),
                ),
              )),
            Positioned(right: -16, bottom: -16,
              child: Transform.scale(
                // Transform.scale cannot combine scale with scaleX/scaleY.
                // Counter-scale each axis independently so the grip remains
                // a constant 44px touch target after repeated stretching.
                scaleX: 1 / (layer.scale * layer.widthScale),
                scaleY: 1 / layer.scale,
                child: SizedBox(width: 44, height: 44,
                  child: _CapturedResizeHandle(
                    key: ValueKey('layer-handle-resize-corner-${layer.id}'),
                    onStart: onMoveStart,
                    onDelta: (delta) => onResize(
                      globalDragDeltaToCanvas(delta, canvasZoom).dy),
                    onEnd: onMoveEnd,
                    child: Center(child: _TransformHandle(icon: Icons.open_in_full_rounded)),
                  )),
              )),
            Positioned(left: -7, top: -27, child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              onPanStart: (_) => onMoveStart(),
              onPanUpdate: (details) => onRotate(details.delta.dx * .012),
              child: _TransformHandle(icon: Icons.rotate_right_rounded))),
          ],
        ],
      );
    }

    // Give the transformed artwork a layout/hit-test box matching its
    // visible size. Flutter transforms paint outside the child's original
    // layout bounds, but ordinary proxy boxes can reject those outside taps.
    // Expanding this box keeps enlarged images, shapes, text and Bezier paths
    // draggable from anywhere on the visible artwork.
    final baseWidth = isText && textSize != null
        ? textSize.width + 54
        : layer.kind == LayerKind.image
            ? 160 + 2 * (layer.backgroundStrokeWidth + layer.outlineWidth)
            : layer.kind == LayerKind.shape ? 112.0 : 180.0;
    final baseHeight = isText && textSize != null
        ? textSize.height + 64
        : layer.kind == LayerKind.image
            ? 160 + 2 * (layer.backgroundStrokeWidth + layer.outlineWidth)
            : layer.kind == LayerKind.shape ? 112.0 : 180.0;
    final effectiveScaleX = layer.scale *
        (isText ? 1.0 : layer.widthScale).abs();
    final effectiveScaleY = layer.scale;
    final scaledWidth = baseWidth * effectiveScaleX;
    final scaledHeight = baseHeight * effectiveScaleY;
    final cosine = math.cos(layer.rotation).abs();
    final sine = math.sin(layer.rotation).abs();
    final hitWidth = cosine * scaledWidth + sine * scaledHeight;
    final hitHeight = sine * scaledWidth + cosine * scaledHeight;
    final centerX = layerLeft + baseWidth / 2;
    final centerY = layerTop + baseHeight / 2;

    return Positioned(
      key: ValueKey('canvas-layer-${layer.id}'),
      left: centerX - hitWidth / 2,
      top: centerY - hitHeight / 2,
      child: SizedBox(
        width: hitWidth,
        height: hitHeight,
        child: Opacity(
          opacity: layer.visible ? layer.opacity.clamp(0.0, 1.0) : 0,
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(
              layer.blendColor, _layerBlendMode(layer.blendModeName)),
            child: Center(
              child: Transform.rotate(
                angle: layer.rotation,
                child: Transform.scale(
                  scale: layer.scale,
                  child: Transform.scale(
                    scaleX: (isText ? 1.0 : layer.widthScale) *
                        (layer.flipHorizontal ? -1 : 1),
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: baseWidth,
                      height: baseHeight,
                      child: selectionContent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _SnapGuidePainter extends CustomPainter {
  const _SnapGuidePainter({this.vertical, this.horizontal});
  final double? vertical;
  final double? horizontal;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = studioAccent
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

class _TextSelectionNode extends StatelessWidget {
  const _TextSelectionNode({this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 27,
    height: 27,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFD7D7D7), width: 1),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
    ),
    child: null,
  );
}

class _CanvasRotationHandle extends StatefulWidget {
  const _CanvasRotationHandle({
    super.key,
    required this.centerKey,
    required this.onPanStart,
    required this.onRotate,
  });

  final GlobalKey centerKey;
  final VoidCallback onPanStart;
  final ValueChanged<double> onRotate;

  @override
  State<_CanvasRotationHandle> createState() => _CanvasRotationHandleState();
}

class _CanvasRotationHandleState extends State<_CanvasRotationHandle> {
  double? _lastAngle;

  double? _angleAt(Offset globalPosition) {
    final renderObject = widget.centerKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final center = renderObject.localToGlobal(
      renderObject.size.center(Offset.zero),
    );
    return math.atan2(
      globalPosition.dy - center.dy,
      globalPosition.dx - center.dx,
    );
  }

  void _handlePanStart(DragStartDetails details) {
    widget.onPanStart();
    _lastAngle = _angleAt(details.globalPosition);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    final nextAngle = _angleAt(details.globalPosition);
    final previousAngle = _lastAngle;
    if (nextAngle == null || previousAngle == null) return;

    var delta = nextAngle - previousAngle;
    if (delta > math.pi) delta -= math.pi * 2;
    if (delta < -math.pi) delta += math.pi * 2;
    if (delta.abs() > 0.0001) widget.onRotate(delta);
    _lastAngle = nextAngle;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: _handlePanStart,
    onPanUpdate: _handlePanUpdate,
    onPanEnd: (_) => _lastAngle = null,
    onPanCancel: () => _lastAngle = null,
    child: Center(
      child: SizedBox(
        width: 44,
        height: 22,
        child: CustomPaint(painter: _TextRotationGripPainter()),
      ),
    ),
  );
}

class _TextRotationGripPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(4, 3)
      ..quadraticBezierTo(size.width / 2, size.height + 2, size.width - 4, 3);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TextRotationGripPainter oldDelegate) => false;
}

class _TransformHandle extends StatelessWidget {
  const _TransformHandle({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 17, height: 17,
    decoration: BoxDecoration(
      color: const Color(0xFFF4F1F2),
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: studioAccent, width: 1.2),
    ),
    child: Icon(icon, size: 9, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF6520A8), Color(0xFFB313F3), Color(0xFFED21D3)];
  if (name.toLowerCase().contains('thin') || name == 'Minimal') return const [Color(0xFF59616F), Color(0xFF242A35)];
  if (name == 'Bold') return const [Color(0xFFB45C48), Color(0xFF542D3A)];
  if (name == 'Neon') return const [Color(0xFF3B356B), Color(0xFF1A2035)];
  return const [Color(0xFF344A5C), Color(0xFF121C2B)];
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.active, required this.onTap, required this.onProjects, required this.onToggleFocus});
  final int active;
  final ValueChanged<int> onTap;
  final VoidCallback onProjects, onToggleFocus;
  Widget _item(BuildContext context, String label, IconData icon, int tabIndex) {
    final selected = active == tabIndex;
    return Expanded(child: Material(color: selected ? const Color(0x12E83E50) : Colors.transparent,
      child: InkWell(key: ValueKey('bottom-nav-$label'), onTap: () => onTap(tabIndex),
        child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: MediaQuery.sizeOf(context).height <= 620 ? 23 : MediaQuery.sizeOf(context).height <= 800 ? 25 : 29, color: selected ? const Color(0xFFFF6875) : const Color(0xFFE8E5E7)),
          SizedBox(height: MediaQuery.sizeOf(context).height <= 800 ? 4 : 7),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, letterSpacing: .35, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? const Color(0xFFFF6875) : const Color(0xFFE8E5E7))),
        ]))))));
  }
  Widget _divider(BuildContext context) => const SizedBox(width: 3);
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    final shortScreen = MediaQuery.sizeOf(context).height <= 620;
    final coreSize = shortScreen ? 38.0 : compact ? 52.0 : 68.0;
    return Container(
      height: shortScreen ? 48 : MediaQuery.sizeOf(context).height <= 800 ? 78 : compact ? 74 : 88,
      margin: const EdgeInsets.fromLTRB(7, 4, 7, 6),
      decoration: const BoxDecoration(
        color: Color(0xFF101012),
        border: Border(top: BorderSide(color: Color(0xFF292629), width: 1)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Row(children: [
            Expanded(child: Padding(
              padding: EdgeInsets.symmetric(vertical: shortScreen ? 2 : 7, horizontal: 5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('bottom-nav-projects'),
                  onTap: onProjects,
                  child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_outlined, size: shortScreen ? 21 : compact ? 24 : 29, color: const Color(0xFFFF6472)),
                      SizedBox(height: shortScreen ? 3 : 6),
                      Text('Projects', style: TextStyle(fontSize: shortScreen ? 8 : 9, letterSpacing: .35, color: const Color(0xFFE8E5E7))),
                    ],
                  ))),
                ),
              ),
            )),
            _divider(context),
            _item(context, 'Color', Icons.circle_outlined, 0),
            _divider(context),
            _item(context, 'Style', Icons.tune_rounded, 1),
          ])),
          SizedBox(
            width: coreSize + 10,
            child: Center(
              child: GestureDetector(
                key: const ValueKey('bottom-nav-focus-toggle'),
                onTap: onToggleFocus,
                child: SizedBox(
                  width: coreSize,
                  height: coreSize,
                  child: Center(
                    child: Icon(
                      Icons.send_rounded,
                      size: compact ? 23 : 25,
                      color: const Color(0xFFFF596B),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Row(children: [
            _item(context, 'Shapes', Icons.hexagon_outlined, 2),
            _divider(context),
            _item(context, 'Layers', Icons.layers_outlined, 4),
            _divider(context),
            _item(context, 'Effects', Icons.auto_awesome_outlined, 6),
          ])),
        ],
      ),
    );
  }
}
// ignore: unused_element
class _FloatingFocusButton extends StatelessWidget {
  const _FloatingFocusButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xE8171719),
    shape: const CircleBorder(),
    elevation: 10,
    shadowColor: const Color(0x887D1421),
    child: InkWell(
      key: const ValueKey('veltrix-focus-restore'),
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: studioBlue.withValues(alpha: .9), width: 1.5),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF21191B), Color(0xFF0B0B0D)],
          ),
        ),
        child: const CustomPaint(painter: _VeltrixWelcomeMarkPainter()),
      ),
    ),
  );
}

// ignore: unused_element
class _OrbitNavigation extends StatelessWidget {
  const _OrbitNavigation({required this.onToggle, required this.onSelect, required this.onShape, required this.onPen,
    required this.onText, required this.onMedia, required this.onEffects});
  final VoidCallback onToggle, onSelect, onShape, onPen, onText, onMedia, onEffects;

  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    margin: const EdgeInsets.fromLTRB(2, 10, 0, 10),
    decoration: const BoxDecoration(boxShadow: [
      BoxShadow(color: Color(0x553D111A), blurRadius: 14, offset: Offset(2, 0)),
    ]),
    child: CustomPaint(
        painter: _OrbitRailPainter(),
        child: LayoutBuilder(builder: (context, constraints) {
          final available = (constraints.maxHeight - 24).clamp(120.0, 620.0);
          final toggleSize = available < 190 ? 36.0 : available < 260 ? 42.0 : available < 340 ? 48.0 : available < 430 ? 52.0 : 58.0;
          final itemHeight = ((available - toggleSize) / 6).clamp(18.0, 62.0);
          final iconSize = itemHeight < 30 ? 14.0 : itemHeight < 38 ? 17.0 : itemHeight < 48 ? 21.0 : 25.0;
          return Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _orbitItem('1', 'SELECT', Icons.near_me_outlined, onSelect, itemHeight, iconSize),
              _orbitItem('2', 'SHAPE', Icons.hexagon_outlined, onShape, itemHeight, iconSize),
              _orbitItem('3', 'PEN', Icons.edit_outlined, onPen, itemHeight, iconSize),
              Listener(
                key: const ValueKey('veltrix-orbit-toggle'),
                behavior: HitTestBehavior.opaque,
                onPointerUp: (_) => onToggle(),
                child: Container(width: toggleSize, height: toggleSize,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE34B55), width: 2),
                    boxShadow: const [BoxShadow(color: Color(0x99D62B42), blurRadius: 17, spreadRadius: 2)],
                    gradient: const LinearGradient(colors: [Color(0xFF31151D), Color(0xFF0C0C0F)])),
                  // Keep the Orbit control functional without repeating the
                  // studio logo inside the editor navigation.
                  child: Center(child: Icon(Icons.keyboard_double_arrow_left_rounded,
                    size: toggleSize * .48, color: const Color(0xFFE8E3E5))),
                ),
              ),
              _orbitItem('4', 'TEXT', Icons.title_rounded, onText, itemHeight, iconSize),
              _orbitItem('5', 'MEDIA', Icons.image_outlined, onMedia, itemHeight, iconSize),
              _orbitItem('6', 'FX', Icons.auto_awesome_outlined, onEffects, itemHeight, iconSize),
            ]),
          );
        }),
    ),
  );

  Widget _orbitItem(String number, String label, IconData icon, VoidCallback action, double height, double iconSize) =>
    InkWell(onTap: action, borderRadius: BorderRadius.circular(15),
      child: SizedBox(width: 70, height: height, child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Align(alignment: Alignment.centerLeft, child: Text(number, style: const TextStyle(color: Color(0xFFE34B55), fontSize: 9))),
          Icon(icon, size: iconSize, color: const Color(0xFFE8E3E5)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600)),
        ]),
      )));
}

class _OrbitRailClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * .08, 0)
    ..cubicTo(s.width * .72, 0, s.width, s.height * .12, s.width * .92, s.height * .28)
    ..cubicTo(s.width * .88, s.height * .39, s.width * .60, s.height * .43, s.width * .40, s.height * .50)
    ..cubicTo(s.width * .48, s.height * .57, s.width * .88, s.height * .61, s.width * .92, s.height * .72)
    ..cubicTo(s.width, s.height * .88, s.width * .72, s.height, s.width * .08, s.height)
    ..cubicTo(0, s.height, 0, s.height * .78, s.width * .06, s.height * .68)
    ..cubicTo(s.width * .40, s.height * .58, s.width * .40, s.height * .42, s.width * .06, s.height * .32)
    ..cubicTo(0, s.height * .22, 0, 0, s.width * .08, 0)
    ..close();

  @override
  bool shouldReclip(covariant _OrbitRailClipper oldClipper) => false;
}

class _OrbitRailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _OrbitRailClipper().getClip(size);
    canvas.drawPath(path, Paint()..color = const Color(0xF00B0C0F));
    canvas.drawPath(path, Paint()..color = const Color(0xFF503038)
      ..style = PaintingStyle.stroke..strokeWidth = 1.2);
    final divider = Paint()..color = const Color(0x665A343D)..strokeWidth = 1;
    canvas.drawLine(Offset(size.width * .12, size.height * .17),
      Offset(size.width * .83, size.height * .28), divider);
    canvas.drawLine(Offset(size.width * .12, size.height * .83),
      Offset(size.width * .83, size.height * .72), divider);
  }

  @override
  bool shouldRepaint(covariant _OrbitRailPainter oldDelegate) => false;
}

// Replaced in the editor by the PixelLab-style layers dock.
// ignore: unused_element
class _RightObjectRail extends StatelessWidget {
  const _RightObjectRail({required this.layer, required this.onVisibility, required this.onLock,
    required this.onDuplicate, required this.onDelete});
  final DesignLayer? layer;
  final VoidCallback onVisibility, onLock, onDuplicate, onDelete;

  @override
  Widget build(BuildContext context) => Container(
    width: 43, margin: const EdgeInsets.fromLTRB(2, 12, 5, 12),
    decoration: BoxDecoration(color: const Color(0xE90B0C0F), borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF493239))),
    child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      _railIcon(Icons.visibility_outlined, 'Visibility', onVisibility, enabled: layer != null),
      _railIcon(layer?.locked == true ? Icons.lock_outline : Icons.lock_open_outlined, 'Lock', onLock, enabled: layer != null),
      _railIcon(Icons.content_copy_rounded, 'Duplicate', onDuplicate, enabled: layer != null),
      _railIcon(Icons.delete_outline_rounded, 'Delete', onDelete, enabled: layer != null),
    ]),
  );

  Widget _railIcon(IconData icon, String label, VoidCallback action, {required bool enabled}) =>
    IconButton(tooltip: label, onPressed: enabled ? action : null, icon: Icon(icon, size: 20,
      color: enabled ? const Color(0xFFE8E3E5) : const Color(0xFF555156)), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 38, minHeight: 42));
}

class _MobileToolRail extends StatelessWidget {
  const _MobileToolRail({
    required this.hidden, required this.onToggleVisibility,
    required this.onText, required this.onShape, required this.onImage, required this.onMore,
  });
  final bool hidden;
  final VoidCallback onToggleVisibility;
  final VoidCallback onText, onShape, onImage, onMore;
  Widget _tool(IconData icon, String label, VoidCallback onTap) => Tooltip(
    message: label,
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(6),
      child: SizedBox(width: 58, height: 54, child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 21, color: const Color(0xFFE8E5E7)),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, style: const TextStyle(color: Color(0xFFBEB9BC),
            fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: .25)),
        ],
      )),
    ),
  );
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('mobile-tool-rail'), width: 60,
    margin: const EdgeInsets.fromLTRB(4, 8, 2, 8),
    decoration: BoxDecoration(
      color: hidden ? Colors.transparent : const Color(0xFF101012),
      border: hidden ? null : const Border(right: BorderSide(color: Color(0xFF292629))),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      if (!hidden) _tool(Icons.near_me_outlined, 'SELECT', () {}),
      if (!hidden) _tool(Icons.category_outlined, 'SHAPE', onShape),
      if (!hidden) _tool(Icons.edit_outlined, 'PEN', onMore),
      if (!hidden) _tool(Icons.title_rounded, 'TEXT', onText),
      if (!hidden) _tool(Icons.image_outlined, 'MEDIA', onImage),
      if (!hidden) _tool(Icons.auto_awesome_outlined, 'FX', onMore),
      Semantics(button: true, label: hidden ? 'Show tools' : 'Hide tools',
        child: IconButton(
          key: const ValueKey('mobile-tool-rail-toggle'),
          tooltip: hidden ? 'Show tools' : 'Hide tools', onPressed: onToggleVisibility,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: Icon(hidden ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
            size: 22, color: const Color(0xFFE34B55)),
        ),
      ),
    ]),
  );
}

class _DesktopTools extends StatelessWidget {
  const _DesktopTools({required this.onText, required this.onShape, required this.onImage});
  final VoidCallback onText, onShape, onImage;
  @override
  Widget build(BuildContext context) => Container(color: studioDark, child: Column(children: [
    IconButton(tooltip: 'Text tools', onPressed: onText, icon: const Icon(Icons.title)),
    IconButton(tooltip: 'Shape tools', onPressed: onShape, icon: const Icon(Icons.crop_square)),
    IconButton(tooltip: 'Image tools', onPressed: onImage, icon: const Icon(Icons.image_outlined)),
  ]));
}

class _DesktopLayers extends StatelessWidget {
  const _DesktopLayers({
    required this.layers, required this.selectedId, required this.onSelect,
    required this.onReorder, required this.onVisibility, required this.onLock,
    required this.onDuplicate, required this.onDelete,
  });
  final List<DesignLayer> layers;
  final int selectedId;
  final ValueChanged<int> onSelect;
  final void Function(int, int) onReorder;
  final ValueChanged<int> onVisibility, onLock, onDuplicate, onDelete;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF0B0C10),
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 10, 11),
        child: Row(children: [
          const Icon(Icons.layers_rounded, size: 18, color: studioAccent),
          const SizedBox(width: 8),
          Expanded(child: Text('LAYERS', style: const TextStyle(
            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900,
            letterSpacing: 1.2))),
          Text('${layers.length}', style: const TextStyle(color: studioMuted, fontSize: 11)),
        ]),
      ),
      const Divider(height: 1, color: Colors.white12),
      Expanded(child: layers.isEmpty
        ? const Center(child: Text('Your layers will appear here',
            style: TextStyle(color: studioMuted, fontSize: 11)))
        : ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 5),
            itemCount: layers.length,
            onReorder: onReorder,
            buildDefaultDragHandles: false,
            itemBuilder: (context, index) {
              final item = layers[index];
              final active = item.id == selectedId;
              final kindIcon = switch (item.kind) {
                LayerKind.text => Icons.title,
                LayerKind.shape => Icons.category_outlined,
                LayerKind.bezier => Icons.gesture_rounded,
                LayerKind.image => Icons.image_outlined,
              };
              return Container(
                key: ValueKey(item.id),
                margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: active ? studioAccent.withValues(alpha: .15) : const Color(0xFF15171C),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: active ? studioAccent.withValues(alpha: .65) : Colors.white10),
                ),
                child: Row(children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                      child: Icon(Icons.drag_indicator_rounded, size: 17, color: studioMuted)),
                  ),
                  Icon(kindIcon, size: 17, color: active ? studioAccent : studioMuted),
                  const SizedBox(width: 8),
                  Expanded(child: InkWell(
                    onTap: () => onSelect(item.id),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                            color: item.visible ? Colors.white : studioMuted)),
                        const SizedBox(height: 2),
                        Text(item.kind.name.toUpperCase(), style: const TextStyle(
                          fontSize: 8, letterSpacing: .8, color: studioMuted)),
                      ]),
                    ),
                  )),
                  IconButton(
                    tooltip: item.visible ? 'Hide layer' : 'Show layer',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onVisibility(item.id),
                    icon: Icon(item.visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 16, color: item.visible ? Colors.white70 : studioMuted),
                  ),
                  IconButton(
                    tooltip: item.locked ? 'Unlock layer' : 'Lock layer',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onLock(item.id),
                    icon: Icon(item.locked ? Icons.lock_outline : Icons.lock_open_outlined,
                      size: 15, color: item.locked ? studioAccent : Colors.white70),
                  ),
                ]),
              );
            },
          )),
      const Divider(height: 1, color: Colors.white12),
      Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: selectedId < 0 ? null : () => onDuplicate(selectedId),
          icon: const Icon(Icons.copy_rounded, size: 14),
          label: const Text('Duplicate', style: TextStyle(fontSize: 10)),
        )),
        const SizedBox(width: 7),
        Expanded(child: OutlinedButton.icon(
          onPressed: selectedId < 0 ? null : () => onDelete(selectedId),
          icon: const Icon(Icons.delete_outline_rounded, size: 14),
          label: const Text('Delete', style: TextStyle(fontSize: 10)),
        )),
      ])),
    ]),
  );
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

class _BezierPainter extends CustomPainter {
  const _BezierPainter({required this.points, this.nodes = const [], required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth, required this.edgeSmooth, this.subpaths = const []});
  final List<Offset> points;
  final List<List<Offset>> subpaths;
  final List<BezierNode> nodes;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
  final double strokeWidth;
  final double edgeSmooth;

  Path buildPath(Size size) {
    if (nodes.isNotEmpty) {
      final path = BezierEngine.buildPath(nodes, size, closed: closed);
      path.fillType = PathFillType.evenOdd;
      for (final subpath in subpaths) {
        if (subpath.length >= 3) path.addPolygon(subpath.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList(), true);
      }
      return path;
    }
    final path = Path()..fillType = PathFillType.evenOdd;
    if (points.isEmpty) return path;
    var curvePoints = List<Offset>.from(points);
    final passes = (edgeSmooth / 25).round().clamp(0, 4);
    for (var pass = 0; pass < passes && curvePoints.length >= 3; pass++) {
      final next = <Offset>[];
      final count = curvePoints.length;
      final segments = closed ? count : count - 1;
      if (!closed) next.add(curvePoints.first);
      for (var i = 0; i < segments; i++) {
        final a = curvePoints[i];
        final b = curvePoints[(i + 1) % count];
        next.add(Offset(a.dx * .75 + b.dx * .25, a.dy * .75 + b.dy * .25));
        next.add(Offset(a.dx * .25 + b.dx * .75, a.dy * .25 + b.dy * .75));
      }
      if (!closed) next.add(curvePoints.last);
      curvePoints = next;
    }
    Offset scaled(Offset point) => Offset(point.dx * size.width, point.dy * size.height);
    final first = scaled(curvePoints.first);
    path.moveTo(first.dx, first.dy);
    if (curvePoints.length == 1) {
      path.addOval(Rect.fromCircle(center: first, radius: 3));
      return path;
    }
    if (autoRefine && curvePoints.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = curvePoints.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(curvePoints[(i - 1 + count) % count]);
        final p1 = scaled(curvePoints[i % count]);
        final p2 = scaled(curvePoints[(i + 1) % count]);
        final p3 = scaled(curvePoints[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < curvePoints.length; i++) {
        final previous = scaled(curvePoints[i - 1]);
        final current = scaled(curvePoints[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == curvePoints.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && curvePoints.length > 2) path.close();
    for (final subpath in subpaths) {
      if (subpath.length >= 3) path.addPolygon(subpath.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList(), true);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildPath(size);
    if (closed && points.length > 2) {
      canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.fill);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    if (showNodes) {
      for (final point in points) {
        canvas.drawCircle(Offset(point.dx * size.width, point.dy * size.height), 3.5,
          Paint()..color = studioBlue);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BezierPainter oldDelegate) =>
    oldDelegate.points != points || oldDelegate.nodes != nodes || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth ||
    oldDelegate.edgeSmooth != edgeSmooth || oldDelegate.subpaths != subpaths;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.cornerRadius = 0,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.gradientConfig,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final double cornerRadius;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final StudioGradientConfig? gradientConfig;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
    if (type == 'Rectangle' && cornerRadius > 0) {
      return Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(2), Radius.circular(size.shortestSide * cornerRadius.clamp(0, 56) / 100)));
    }
    if (type == 'Circle') {
      return Path()..addOval(Rect.fromCircle(center: rect.center, radius: size.shortestSide * .46));
    }
    if (type == 'Triangle' || type == 'Star' || type == 'Polygon') {
      final path = Path();
      final count = type == 'Triangle' ? 3 : type == 'Star' ? 10 : 6;
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / count;
        final radius = type == 'Star' && i.isOdd ? size.shortestSide * .21 : size.shortestSide * .46;
        final point = Offset(size.width / 2 + radius * math.cos(angle), size.height / 2 + radius * math.sin(angle));
        if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
      }
      return path..close();
    }
    return Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4)));
  }

  BlendMode get _blendMode => switch (blendModeName) {
    'Multiply' => BlendMode.multiply,
    'Screen' => BlendMode.screen,
    'Overlay' => BlendMode.overlay,
    'Darken' => BlendMode.darken,
    'Lighten' => BlendMode.lighten,
    'Difference' => BlendMode.difference,
    'Add' => BlendMode.plus,
    _ => BlendMode.srcOver,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = _shapePath(size);
    // Isolate only the shape fill so blend modes combine with the fixed
    // background and lower artwork without changing the selection controls.
    canvas.saveLayer(rect, Paint()..blendMode = _blendMode);
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    if (gradientEnabled) {
      fill.shader = (gradientConfig ?? StudioGradientConfig(stops: [StudioGradientStop(id: 'legacy-start', color: gradientStart, position: 0), StudioGradientStop(id: 'legacy-end', color: gradientEnd, position: 1)])).createShader(rect);
    } else {
      fill.color = color;
    }
    canvas.drawPath(path, fill);
    canvas.restore();

    if (strokeWidth > 0) {
      canvas.drawPath(path, Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..isAntiAlias = true);
    }
    if (selected) {
      canvas.drawRect(rect.deflate(1), Paint()
        ..color = studioBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
    oldDelegate.type != type || oldDelegate.color != color ||
    oldDelegate.selected != selected || oldDelegate.strokeWidth != strokeWidth ||
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled || oldDelegate.cornerRadius != cornerRadius ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
    oldDelegate.gradientConfig != gradientConfig ||
    oldDelegate.blendModeName != blendModeName;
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

// Select only the logo before tracing so surrounding paper/book content is
// cropped out before the raster analysis ever sees it.
class _LogoTraceSelectionDialog extends StatefulWidget {
  const _LogoTraceSelectionDialog({
    required this.imageBytes,
    required this.imageWidth,
    required this.imageHeight,
  });
  final Uint8List imageBytes;
  final int imageWidth;
  final int imageHeight;

  @override
  State<_LogoTraceSelectionDialog> createState() => _LogoTraceSelectionDialogState();
}

class _LogoTraceSelectionDialogState extends State<_LogoTraceSelectionDialog> {
  Offset? _start;
  Offset? _current;
  Size _previewSize = Size.zero;
  Rect? get _selection {
    if (_start == null || _current == null) return null;
    return Rect.fromPoints(_start!, _current!);
  }

  Offset _clampPoint(Offset point, Size size) => Offset(
    point.dx.clamp(0.0, size.width),
    point.dy.clamp(0.0, size.height),
  );

  @override
  Widget build(BuildContext context) {
    final ratio = widget.imageWidth / widget.imageHeight;
    return AlertDialog(
      backgroundColor: studioPanel,
      title: const Text('SELECT THE LOGO ONLY'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Drag around the logo itself. Keep the book, paper edges and background outside the box.',
              style: TextStyle(color: studioMuted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360, maxWidth: 420),
              child: AspectRatio(
                aspectRatio: ratio,
                child: LayoutBuilder(builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  _previewSize = size;
                  final rect = _selection;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) {
                      final point = _clampPoint(details.localPosition, size);
                      setState(() { _start = point; _current = point; });
                    },
                    onPanUpdate: (details) {
                      setState(() { _current = _clampPoint(details.localPosition, size); });
                    },
                    onPanEnd: (_) {},
                    child: Stack(fit: StackFit.expand, children: [
                      Image.memory(widget.imageBytes, fit: BoxFit.fill),
                      if (rect != null && rect.width > 0 && rect.height > 0)
                        Positioned.fromRect(
                          rect: rect,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: studioBlue, width: 2.5),
                              color: studioBlue.withValues(alpha: .10),
                            ),
                          ),
                        ),
                    ]),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
        FilledButton(
          onPressed: _selection == null || _selection!.width < 12 || _selection!.height < 12
              ? null
              : () {
                  final rect = _selection!;
                  final normalized = Rect.fromLTRB(
                    rect.left / _previewSize.width, rect.top / _previewSize.height,
                    rect.right / _previewSize.width, rect.bottom / _previewSize.height,
                  );
                  // Use the actual rendered preview size, not the dialog's
                  // maximum bounds, when converting the selection to image space.
                  Navigator.pop(context, normalized);
                },
          child: const Text('USE SELECTION'),
        ),
      ],
    );
  }
}



class _LayerEraserClipper extends CustomClipper<Path> {
  _LayerEraserClipper(this.strokes);
  final List<Map<String,dynamic>> strokes;
  @override Path getClip(Size size) {
    final removed=Path();
    for(final stroke in strokes){
      final pts=(stroke['points'] as List? ?? []).map((v){final p=Map<String,dynamic>.from(v as Map);return Offset((p['x'] as num).toDouble()*size.width,(p['y'] as num).toDouble()*size.height);}).toList();
      if(pts.isEmpty)continue;
      final radius=((stroke['width'] as num?)?.toDouble() ?? .1)*size.shortestSide/2;
      if(pts.length==1)removed.addOval(Rect.fromCircle(center:pts.first,radius:radius));
      for(var i=1;i<pts.length;i++){final a=pts[i-1],b=pts[i],d=(b-a).distance;final steps=math.max(1,(d/math.max(1,radius)).ceil());for(var j=0;j<=steps;j++){removed.addOval(Rect.fromCircle(center:Offset.lerp(a,b,j/steps)!,radius:radius));}}
    }
    return Path.combine(PathOperation.difference,Path()..addRect(Offset.zero&size),removed);
  }
  @override bool shouldReclip(covariant _LayerEraserClipper old)=>!identical(strokes,old.strokes);
}
class _VectorEraserDialog extends StatefulWidget {
  const _VectorEraserDialog({required this.layer}); final DesignLayer layer;
  @override State<_VectorEraserDialog> createState()=>_VectorEraserDialogState();
}
class _VectorEraserDialogState extends State<_VectorEraserDialog> {
  final List<Map<String,dynamic>> strokes=[];List<Offset> active=[];double brush=.12;late double objectBlur;
  @override void initState(){super.initState();objectBlur=widget.layer.blur;}
  Offset norm(Offset p,Size s)=>Offset((p.dx/s.width).clamp(0.0,1.0),(p.dy/s.height).clamp(0.0,1.0));
  void start(Offset p,Size s)=>setState(()=>active=[norm(p,s)]);
  void move(Offset p,Size s)=>setState(()=>active.add(norm(p,s)));
  void finish(){if(active.isEmpty)return;setState((){strokes.add({'width':brush,'points':active.map((p)=>{'x':p.dx,'y':p.dy}).toList()});active=[];});}
  @override Widget build(BuildContext context)=>AlertDialog(backgroundColor:const Color(0xFF171719),title:const Text('Eraser',style:TextStyle(color:Colors.white)),
    content:SizedBox(width:330,child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Erase parts of this object while keeping its text or vector properties editable.',style:TextStyle(color:Colors.white70,fontSize:12)),
      const SizedBox(height:12),AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,c){final size=Size(c.maxWidth,c.maxHeight);return GestureDetector(
        onPanStart:(d)=>start(d.localPosition,size),onPanUpdate:(d)=>move(d.localPosition,size),onPanEnd:(_)=>finish(),
        child:CustomPaint(size:size,painter:_VectorEraserPreviewPainter(layer:widget.layer,strokes:[...widget.layer.eraseStrokes,...strokes],active:active,brush:brush)));})),
      Row(children:[const Icon(Icons.brush,color:Colors.white70,size:18),const SizedBox(width:7),const SizedBox(width:76,child:Text('ERASE SIZE',style:TextStyle(color:Colors.white70,fontSize:10))),Expanded(child:Slider(value:brush,min:.025,max:.32,onChanged:(v)=>setState(()=>brush=v))),Text((brush*100).round().toString()+'%',style:const TextStyle(color:Colors.white70,fontSize:10))]),
      Row(children:[const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),const SizedBox(width:7),const SizedBox(width:76,child:Text('OBJECT BLUR',style:TextStyle(color:Colors.white70,fontSize:10))),Expanded(child:Slider(value:objectBlur.clamp(0,12).toDouble(),min:0,max:12,onChanged:(v)=>setState(()=>objectBlur=v))),Text(objectBlur.toStringAsFixed(1),style:const TextStyle(color:Colors.white70,fontSize:10))]),
      Row(children:[TextButton(onPressed:strokes.isEmpty?null:()=>setState(()=>strokes.removeLast()),child:const Text('UNDO')),
        TextButton(onPressed:strokes.isEmpty?null:()=>setState(()=>strokes.clear()),child:const Text('RESET')),const Spacer(),
        TextButton(onPressed:()=>Navigator.of(context,rootNavigator:true).pop(),child:const Text('CANCEL'))]),
      const SizedBox(height:10),
      SizedBox(width:double.infinity,height:52,child:FilledButton.icon(
        onPressed:()=>Navigator.of(context,rootNavigator:true).pop<Map<String,dynamic>>({'strokes':List<Map<String,dynamic>>.from(strokes),'blur':objectBlur}),
        icon:const Icon(Icons.check_circle_outline),label:const Text('APPLY CHANGES'),
        style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(52),tapTargetSize:MaterialTapTargetSize.padded))),
    ])));
}
class _VectorEraserPreviewPainter extends CustomPainter {
  _VectorEraserPreviewPainter({required this.layer,required this.strokes,required this.active,required this.brush});
  final DesignLayer layer;final List<Map<String,dynamic>> strokes;final List<Offset> active;final double brush;
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xFF29292D));canvas.save();canvas.scale(size.width/180,size.height/180);
    if(layer.kind==LayerKind.shape){_ShapePainter(type:layer.shapeType,color:layer.color,selected:false,strokeWidth:layer.shapeStrokeWidth,strokeColor:layer.shapeStrokeColor,
      gradientEnabled:layer.shapeGradientEnabled,cornerRadius:layer.shapeRadius,gradientStart:layer.gradientStart,gradientEnd:layer.gradientEnd,
      gradientStartOpacity:layer.gradientStartOpacity,gradientEndOpacity:layer.gradientEndOpacity,blendModeName:layer.shapeBlendMode).paint(canvas,const Size(180,180));}
    else if(layer.kind==LayerKind.bezier){_BezierPainter(points:layer.bezierPoints,subpaths:layer.bezierSubpaths,nodes:const [],color:layer.color,closed:layer.bezierClosed,
      autoRefine:layer.bezierAutoRefine,showNodes:false,strokeWidth:layer.bezierStrokeWidth,edgeSmooth:layer.bezierEdgeSmooth).paint(canvas,const Size(180,180));}
    else{final p=TextPainter(text:TextSpan(text:layer.uppercase?layer.text.toUpperCase():layer.text,style:TextStyle(color:layer.color,fontSize:layer.fontSize.clamp(8,48).toDouble(),
      fontWeight:layer.bold?FontWeight.w800:FontWeight.w400,fontStyle:layer.italic?FontStyle.italic:FontStyle.normal,fontFamily:layer.fontFamily)),
      textDirection:TextDirection.ltr,textAlign:layer.textAlign)..layout(maxWidth:170);p.paint(canvas,Offset(5,(180-p.height)/2));}
    canvas.restore();
    for(final stroke in strokes){final pts=(stroke['points'] as List).map((v){final p=Map<String,dynamic>.from(v as Map);return Offset((p['x'] as num).toDouble()*size.width,(p['y'] as num).toDouble()*size.height);}).toList();
      final w=(stroke['width'] as num).toDouble()*size.shortestSide;final p=Paint()..color=const Color(0xFFEF5350).withValues(alpha:.7)..strokeWidth=w..strokeCap=StrokeCap.round;
      if(pts.length==1)canvas.drawCircle(pts.first,w/2,p);else canvas.drawPoints(ui.PointMode.polygon,pts,p);}
    if(active.isNotEmpty){final pts=active.map((p)=>Offset(p.dx*size.width,p.dy*size.height)).toList();final w=brush*size.shortestSide;final p=Paint()..color=const Color(0xFFEF5350).withValues(alpha:.8)..strokeWidth=w..strokeCap=StrokeCap.round;
      if(pts.length==1)canvas.drawCircle(pts.first,w/2,p);else canvas.drawPoints(ui.PointMode.polygon,pts,p);}
  }
  @override bool shouldRepaint(covariant _VectorEraserPreviewPainter old)=>true;
}


class _ImageEraserDialog extends StatefulWidget {
  const _ImageEraserDialog({required this.imageBytes, required this.initialBlur, required this.imageAspectRatio});
  final Uint8List imageBytes;
  final double initialBlur;
  final double imageAspectRatio;
  @override
  State<_ImageEraserDialog> createState() => _ImageEraserDialogState();
}

class _ImageEraserDialogState extends State<_ImageEraserDialog> {
  late Uint8List _workingBytes;
  final List<Uint8List> _undo = [];
  final List<Offset> _strokePoints = [];
  double _brushSize = 34;
  double _hardness = .85;
  late double _objectBlur;
  Size _canvasSize = Size.zero;
  bool _processingStroke = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _workingBytes = widget.imageBytes;
    _objectBlur = widget.initialBlur;
  }

  Offset _normalizedPoint(Offset p) => Offset(
    (p.dx/_canvasSize.width).clamp(0.0,1.0),
    (p.dy/_canvasSize.height).clamp(0.0,1.0));

  void _beginStroke(Offset p, Size size) {
    if (_processingStroke || size.width<=0 || size.height<=0) return;
    _canvasSize=size;
    _strokePoints..clear()..add(_normalizedPoint(p));
    setState(() {});
  }

  void _continueStroke(Offset p) {
    if (_processingStroke || _strokePoints.isEmpty) return;
    final next=_normalizedPoint(p);
    if ((next-_strokePoints.last).distanceSquared<.00000004) return;
    _strokePoints.add(next);
    setState(() {});
  }

  Future<void> _finishStroke() async {
    if (_strokePoints.isEmpty || _processingStroke) return;
    final points=_strokePoints.map((p)=><double>[p.dx,p.dy]).toList(growable:false);
    final previous=_workingBytes;
    setState(()=>_processingStroke=true);
    try {
      final updated=await compute(_eraseImageStrokeInWorker,<String,Object?>{
        'bytes':previous,'points':points,'canvasWidth':_canvasSize.width,
        'brushSize':_brushSize,'hardness':_hardness,
      },debugLabel:'Apply image eraser stroke');
      if(!mounted)return;
      setState((){
        _undo.add(previous);_workingBytes=updated;_changed=true;
        _strokePoints.clear();_processingStroke=false;
      });
    } catch (_) {
      if(!mounted)return;
      setState((){_processingStroke=false;_strokePoints.clear();});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('Could not apply that erase stroke. Please try again.')));
    }
  }

  void _undoStroke() {
    if(_undo.isEmpty||_processingStroke)return;
    setState(()=>_workingBytes=_undo.removeLast());
    _changed=_undo.isNotEmpty;
  }

  void _resetEraser() {
    if(_processingStroke)return;
    setState((){
      _workingBytes=widget.imageBytes;_undo.clear();_strokePoints.clear();_changed=false;
    });
  }

  void _applyChanges() {
    if(!mounted||_processingStroke||_strokePoints.isNotEmpty)return;
    Navigator.of(context,rootNavigator:true).pop<Map<String,dynamic>>({
      'image':_changed?_workingBytes:null,'blur':_objectBlur,
    });
  }

  @override
  Widget build(BuildContext context) {
    // Dimensions are read from the original bytes once by the caller; use the
    // cached aspect ratio rather than decoding the raster again on every build.
    final ratio=widget.imageAspectRatio;
    return Dialog.fullscreen(
      backgroundColor:const Color(0xFF202020),
      child:SafeArea(child:Column(children:[
        Container(height:64,color:const Color(0xFF3479DF),child:Row(
          mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
            const Icon(Icons.auto_fix_high_rounded,color:Colors.white,size:30),
            IconButton(onPressed:_undoStroke,tooltip:'Undo stroke',icon:const Icon(Icons.undo_rounded,color:Colors.white,size:28)),
            IconButton(onPressed:_resetEraser,tooltip:'Reset eraser',icon:const Icon(Icons.refresh_rounded,color:Colors.white,size:27)),
            IconButton(onPressed:_applyChanges,tooltip:'Apply erasing and blur',icon:const Icon(Icons.check_rounded,color:Colors.white,size:31)),
          ])),
        Container(color:const Color(0xFF29343A),padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),
          child:Row(children:[
            const Icon(Icons.circle,size:11,color:Colors.white),
            Expanded(child:Slider(value:_hardness,min:.05,max:1,onChanged:(v)=>setState(()=>_hardness=v))),
            const SizedBox(width:10),const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),
            Expanded(child:Slider(value:_brushSize,min:4,max:140,onChanged:(v)=>setState(()=>_brushSize=v))),
          ])),
        Expanded(child:Container(color:const Color(0xFF202020),alignment:Alignment.center,padding:const EdgeInsets.all(18),
          child:LayoutBuilder(builder:(context,constraints){
            var width=constraints.maxWidth;var height=width/ratio;
            if(height>constraints.maxHeight){height=constraints.maxHeight;width=height*ratio;}
            final size=Size(width,height);
            return Center(child:SizedBox(width:width,height:height,child:GestureDetector(
              behavior:HitTestBehavior.opaque,
              onPanStart:(d)=>_beginStroke(d.localPosition,size),
              onPanUpdate:(d)=>_continueStroke(d.localPosition),
              onPanEnd:(_)=>_finishStroke(),
              child:Stack(fit:StackFit.expand,children:[
                Image.memory(_workingBytes,fit:BoxFit.fill,gaplessPlayback:true),
                if(_strokePoints.isNotEmpty)IgnorePointer(child:CustomPaint(
                  painter:_EraserStrokePreviewPainter(points:_strokePoints,brushSize:_brushSize))),
                if(_processingStroke)const Positioned(right:10,top:10,child:CircularProgressIndicator(strokeWidth:2)),
              ]),
            )));
          }))),
        Container(color:const Color(0xFF29343A),padding:const EdgeInsets.fromLTRB(12,7,12,10),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            Row(children:[const Icon(Icons.brush,color:Colors.white,size:18),const SizedBox(width:8),
              const SizedBox(width:76,child:Text('ERASE SIZE',style:TextStyle(color:Colors.white70,fontSize:10))),
              Expanded(child:Slider(value:_brushSize,min:4,max:140,onChanged:(v)=>setState(()=>_brushSize=v))),
              SizedBox(width:32,child:Text(_brushSize.round().toString(),style:const TextStyle(color:Colors.white,fontSize:10)))]),
            Row(children:[const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),const SizedBox(width:8),
              const SizedBox(width:76,child:Text('OBJECT BLUR',style:TextStyle(color:Colors.white70,fontSize:10))),
              Expanded(child:Slider(value:_objectBlur.clamp(0,12).toDouble(),min:0,max:12,onChanged:(v)=>setState(()=>_objectBlur=v))),
              SizedBox(width:32,child:Text(_objectBlur.toStringAsFixed(1),style:const TextStyle(color:Colors.white,fontSize:10)))]),
            SizedBox(width:double.infinity,child:FilledButton.icon(
              onPressed:_processingStroke||_strokePoints.isNotEmpty?null:_applyChanges,
              style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(56),tapTargetSize:MaterialTapTargetSize.padded),
              icon:const Icon(Icons.check_circle_outline),
              label:Text(_processingStroke?'APPLYING…':'APPLY CHANGES'))),
          ])),
      ])),
    );
  }

}

class _EraserStrokePreviewPainter extends CustomPainter {
  const _EraserStrokePreviewPainter({required this.points,required this.brushSize});
  final List<Offset> points;
  final double brushSize;
  @override
  void paint(Canvas canvas,Size size) {
    if(points.isEmpty)return;
    final path=Path()..moveTo(points.first.dx*size.width,points.first.dy*size.height);
    for(final point in points.skip(1)){path.lineTo(point.dx*size.width,point.dy*size.height);}
    canvas.drawPath(path,Paint()..color=Colors.redAccent.withValues(alpha:.65)
      ..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round
      ..strokeWidth=brushSize);
    if(points.length==1)canvas.drawCircle(
      Offset(points.first.dx*size.width,points.first.dy*size.height),brushSize/2,
      Paint()..color=Colors.redAccent.withValues(alpha:.65));
  }
  @override
  bool shouldRepaint(covariant _EraserStrokePreviewPainter old) => true;
}


class _ColorWheelPainter extends CustomPainter {
  const _ColorWheelPainter({required this.hue, required this.saturation});
  final double hue;
  final double saturation;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width/2, size.height/2);
    final radius = size.width/2 - 2;
    final rect = Rect.fromCircle(center:center, radius:radius);
    canvas.drawCircle(center, radius, Paint()..shader=const SweepGradient(colors:[
      Color(0xFFFF0000),Color(0xFFFFFF00),Color(0xFF00FF00),Color(0xFF00FFFF),
      Color(0xFF0000FF),Color(0xFFFF00FF),Color(0xFFFF0000),
    ]).createShader(rect));
    canvas.drawCircle(center, radius, Paint()..shader=RadialGradient(
      colors:[Colors.white,Colors.white.withValues(alpha:0)], stops:const [0,1]).createShader(rect));
    canvas.drawCircle(center,radius,Paint()..style=PaintingStyle.stroke..strokeWidth=1.5..color=Colors.black54);
    final marker=Offset(center.dx+math.cos(hue*math.pi/180)*radius*saturation,
      center.dy+math.sin(hue*math.pi/180)*radius*saturation);
    canvas.drawCircle(marker,7,Paint()..color=Colors.white);
    canvas.drawCircle(marker,5.5,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=Colors.black54);
  }
  @override
  bool shouldRepaint(covariant _ColorWheelPainter old) => old.hue!=hue || old.saturation!=saturation;
}

class _TransparencyCheckerboardPainter extends CustomPainter {
  const _TransparencyCheckerboardPainter({
    required this.color,
    this.showRamp = true,
  });

  final Color color;
  final bool showRamp;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 8.0;
    final light = Paint()..color = const Color(0xFFFFFFFF);
    final dark = Paint()..color = const Color(0xFFD0D0D0);
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        final isDark = ((x ~/ cell) + (y ~/ cell)).isOdd;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell, cell),
          isDark ? dark : light,
        );
      }
    }
    if (showRamp) {
      // Composite the selected colour over the checkerboard from fully
      // transparent on the left to fully opaque on the right.
      final solidColor = color.withValues(alpha: 1);
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            colors: [solidColor.withValues(alpha: 0), solidColor],
          ).createShader(Offset.zero & size),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TransparencyCheckerboardPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.showRamp != showRamp;
}
), '');
  }

  int _workspaceDimensionToPixels(String raw) {
    final value = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite || value <= 0) return 0;
    return (value * _pixelsPerWorkspaceUnit()).round().clamp(1, 12000).toInt();
  }

  Future<void> _toggleFocusMode() async {
    final next = !_focusMode;
    setState(() => _focusMode = next);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('veltrix_focus_mode', next);
    } catch (_) {
      // A storage failure must never interrupt the editor interaction.
    }
  }

  void _startNewProject() {
    // Enter a clean editor workspace. Adding an object is an explicit action
    // from the NEW toolbar control, not an automatic modal on project launch.
    setState(() => _showWelcome = false);
  }

  void _openWelcomeProjects() {
    setState(() => _showWelcome = false);
    openProject();
  }

  Widget _buildWelcomeScreen(BuildContext context, double availableWidth) {
    final wide = availableWidth >= 700;
    return Scaffold(
      backgroundColor: const Color(0xFF101012),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 520 : 620),
        child: LayoutBuilder(builder: (context, bounds) {
          final compact = bounds.maxHeight < 680;
          final markHeight = (bounds.maxHeight * (compact ? .27 : .34)).clamp(180.0, 310.0);
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 22, vertical: compact ? 8 : 18),
            child: Column(children: [
              const Spacer(flex: 2),
              FittedBox(fit: BoxFit.scaleDown, child: RichText(text: const TextSpan(children: [
                TextSpan(text: 'VELTRIX STUDIO', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 4)),
              ]))),
              const SizedBox(height: 18),
              const Text('C R E A T E   W I T H O U T   L I M I T S', textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFD8DDF0), fontSize: 12, letterSpacing: 2.4, fontWeight: FontWeight.w500)),
              Container(width: 212, height: 3, margin: const EdgeInsets.only(top: 14),
                decoration: BoxDecoration(gradient: studioGradient, borderRadius: BorderRadius.circular(8))),
              const Spacer(flex: 2),
              SizedBox(height: markHeight, width: double.infinity,
                child: const CustomPaint(painter: _VeltrixWelcomeMarkPainter())),
              const Spacer(flex: 2),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _welcomeAction(Icons.add_rounded, 'NEW PROJECT', const Color(0xFFE34B55), _startNewProject, 'welcome-new-project'),
                _welcomeAction(Icons.folder_outlined, 'MY PROJECTS', const Color(0xFF8B4DFF), _openWelcomeProjects, 'welcome-my-projects'),
                _welcomeAction(Icons.access_time_rounded, 'RECENT', const Color(0xFFD13A49), _openWelcomeProjects, 'welcome-recent'),
              ]),
              const Spacer(flex: 1),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 34, height: 5, decoration: BoxDecoration(color: studioBlue, borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Container(width: 34, height: 5, decoration: BoxDecoration(color: const Color(0xFF38272A), borderRadius: BorderRadius.circular(8))),
                const SizedBox(width: 12),
                Container(width: 34, height: 5, decoration: BoxDecoration(color: const Color(0xFF38272A), borderRadius: BorderRadius.circular(8))),
              ]),
              const Spacer(flex: 2),
            ]),
          );
        }),
      ))),
    );
  }

  Widget _welcomeAction(IconData icon, String label, Color color, VoidCallback onTap, String keyName) =>
    Semantics(button: true, label: label, child: InkWell(
      key: ValueKey(keyName), onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: SizedBox(width: MediaQuery.sizeOf(context).width < 390 ? 98 : 112, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: MediaQuery.sizeOf(context).width < 390 ? 68 : 76, height: MediaQuery.sizeOf(context).width < 390 ? 68 : 76, decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF30364D), width: 1.5)),
          child: Icon(icon, size: 38, color: color)),
        const SizedBox(height: 12),
        FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: const TextStyle(
          color: Color(0xFFE5E8F4), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1.2))),
      ])),
    ));
  bool showContextToolbar = false;
  String? inlineEditor;
  String? quickTool;
  int _colorStudioTab = 0;
  int _colorStudioActiveStop = 0;
  Color _colorStudioColor = Colors.white;
  Color _colorStudioStart = Colors.white;
  Color _colorStudioEnd = Colors.black;
  double _colorStudioHue = 0;
  double _colorStudioSaturation = 1;
  double _colorStudioBrightness = 1;
  double _colorStudioOpacity = 1;
  bool _colorTheoryOpen = false;
  bool _colorStudioForBackground = false;
  String? _activeUniversalEffect;
  String? _colorStudioReturnEditor;
  ValueChanged<Color>? _inlineColorChanged;
  ValueChanged<List<Color>>? _inlineGradientChanged;
  int canvasWidth = 1080;
  int canvasHeight = 1440;
  int draftCanvasWidth = 1080;
  int draftCanvasHeight = 1440;
  bool lockCanvasRatio = true;
  double draftCanvasRatio = .75;
  final TextEditingController canvasWidthController = TextEditingController(text: '1080');
  final TextEditingController canvasHeightController = TextEditingController(text: '1440');
  StateSetter? _toolPanelSetState;
  bool exportingCanvas = false;
  final Map<String, String> installedFonts = {};
  final Set<String> userImportedFonts = {};
  final Map<String, String> appFontCatalog = {};
  final Set<String> _loadedBundledFonts = {};
  final List<Color> studioSwatches = const [Color(0xFF111113), Color(0xFFB313F3), Color(0xFFED21D3), Color(0xFFF4F1EA), Color(0xFF100B26), Color(0xFF8F829F), Color(0xFFB8B99C), Color(0xFFFFFFFF)];
  bool grid = false;
  bool layersPanelOpen = false;
  double? verticalGuideX;
  double? horizontalGuideY;
  double zoom = 1.0;
  double _zoomGestureStart = 1.0;
  bool _zoomGestureUsesPinch = false;
  bool zoomMode = false;
  String preset = 'Default';
  String? canvasBackgroundImageData;
  List<Color> canvasBackgroundColors = [Colors.white, Colors.white];

  void resetCanvasZoom() {
    if (mounted) setState(() {
      zoom = 1.0;
      zoomMode = false;
    });
  }

  void _beginCanvasZoom(ScaleStartDetails details) {
    _zoomGestureStart = zoom;
    _zoomGestureUsesPinch = details.pointerCount > 1;
  }

  void _applyCanvasZoomScale(ScaleUpdateDetails details) {
    if (details.pointerCount > 1) _zoomGestureUsesPinch = true;
    if (_zoomGestureUsesPinch) {
      _updateCanvasZoom(_zoomGestureStart * details.scale);
      return;
    }
    // One-finger vertical movement zooms without moving the editor viewport.
    // Upward increases magnification; downward moves toward the 100% floor.
    final verticalDrag = details.focalPointDelta.dy;
    if (verticalDrag != 0) {
      _updateCanvasZoom(zoom * math.exp(-verticalDrag / 240));
    }
  }

  void _updateCanvasZoom(double value) {
    if (!mounted) return;
    // 100% is the fixed canvas baseline; zooming can enlarge it up to 400%.
    setState(() => zoom = value.clamp(1.0, 4.0).toDouble());
  }

  void _initializeFonts() {
    _loadFontCatalog();
    _restoreInstalledFonts();
  }

  List<String> get availableFonts => {
    'Roboto', 'Serif', 'Monospace', 'Cursive',
    ...layers.where((layer) => layer.kind == LayerKind.text).map((layer) => layer.fontFamily),
  }.toList();

  Future<void> _loadFontCatalog() async {
    // Bundled families are declared in pubspec.yaml. Flutter registers them
    // from the app asset bundle before the first frame, so do not run a
    // second FontLoader here: that emits asynchronous system-font change
    // notifications while widget tests may already be disposing the tree.
    const bundledFonts = <String, String>{
      'Roboto': 'assets/fonts/Roboto.ttf',
      'Open Sans': 'assets/fonts/OpenSans.ttf',
      'Montserrat': 'assets/fonts/Montserrat.ttf',
      'Playfair Display': 'assets/fonts/PlayfairDisplay.ttf',
      'Oswald': 'assets/fonts/Oswald.ttf',
    };
    appFontCatalog
      ..clear()
      ..addAll(bundledFonts);
    installedFonts
      ..removeWhere((family, _) => appFontCatalog.containsKey(family))
      ..addAll({for (final family in bundledFonts.keys) family: 'bundled'});
    _loadedBundledFonts.addAll(bundledFonts.keys);

    // Release builds add a generated manifest and 1,000+ licensed TTF assets.
    // Local development and tests retain the five source-controlled fallbacks.
    try {
      final manifest = jsonDecode(
        await rootBundle.loadString('assets/fonts/offline_font_catalog.json'),
      ) as List<dynamic>;
      for (final rawEntry in manifest) {
        final entry = Map<String, dynamic>.from(rawEntry as Map);
        final family = entry['family'] as String?;
        final asset = entry['asset'] as String?;
        if (family == null || asset == null || family.isEmpty || asset.isEmpty) continue;
        appFontCatalog.putIfAbsent(family, () => asset);
        installedFonts.putIfAbsent(family, () => 'bundled');
      }
      if (mounted) _updateToolPanel(() {});
    } catch (_) {
      // The five permanently bundled fallback families remain available.
    }
  }

  Future<bool> _ensureBundledFontLoaded(String family) async {
    if (_loadedBundledFonts.contains(family)) return true;
    // Personal fonts are already registered by the import/restore pipeline.
    if (installedFonts.containsKey(family) && !appFontCatalog.containsKey(family)) return true;
    final asset = appFontCatalog[family];
    if (asset == null) return false;
    try {
      final data = await rootBundle.load(asset);
      final loader = FontLoader(family)..addFont(Future.value(data));
      await loader.load();
      _loadedBundledFonts.add(family);
      return true;
    } catch (_) {
      toast('Could not load $family. Choose another font.');
      return false;
    }
  }

  @override
  void dispose() {
    _welcomeTimer?.cancel();
    canvasWidthController.dispose();
    canvasHeightController.dispose();
    super.dispose();
  }

  Future<void> _restoreInstalledFonts() async {
    try {
      final box = await _openFontAssetsBox();
      final prefs = await SharedPreferences.getInstance();
      final saved = <String, String>{};

      // Migrate legacy SharedPreferences font data into the larger local
      // database. New imports are written directly to this database.
      final legacy = prefs.getString('studio_custom_fonts_v1');
      if (legacy != null) {
        final old = Map<String, dynamic>.from(jsonDecode(legacy) as Map);
        for (final entry in old.entries) {
          if (entry.value is String) {
            final key = 'font:${Uri.encodeComponent(entry.key)}';
            await box.put(key, entry.value as String);
            await box.put('user:${Uri.encodeComponent(entry.key)}', '1');
          }
        }
      }

      const prefix = 'studio_custom_font_v2_';
      for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
        final family = Uri.decodeComponent(key.substring(prefix.length));
        final value = prefs.getString(key);
        if (value != null) {
          await box.put('font:${Uri.encodeComponent(family)}', value);
        }
        if (prefs.getBool('studio_user_font_${Uri.encodeComponent(family)}') ?? false) {
          await box.put('user:${Uri.encodeComponent(family)}', '1');
        }
      }

      for (final key in box.keys.whereType<String>().where((key) => key.startsWith('font:'))) {
        final family = Uri.decodeComponent(key.substring('font:'.length));
        final value = box.get(key);
        if (value != null) saved[family] = value;
        if (box.get('user:${Uri.encodeComponent(family)}') == '1') {
          userImportedFonts.add(family);
        }
      }

      // Remove the old copies only after the migration has been committed.
      if (legacy != null) await prefs.remove('studio_custom_fonts_v1');
      for (final key in prefs.getKeys().where((key) =>
          key.startsWith(prefix) || key.startsWith('studio_user_font_')).toList()) {
        await prefs.remove(key);
      }

      for (final entry in saved.entries) {
        try {
          final bytes = base64Decode(entry.value);
          final loader = FontLoader(entry.key)
            ..addFont(Future.value(ByteData.sublistView(bytes)));
          await loader.load();
          installedFonts[entry.key] = entry.value;
          if (!userImportedFonts.contains(entry.key) &&
              !appFontCatalog.containsKey(entry.key)) {
            userImportedFonts.add(entry.key);
          }
        } catch (_) {
          // Skip invalid font files without blocking editor startup.
        }
      }
      if (mounted) _updateToolPanel(() {});
    } catch (_) {
      // Built-in fonts remain available if local font data cannot be restored.
    }
  }

  Future<bool> _installFont(String family, Uint8List bytes,
      {bool userImported = false, bool showFeedback = true}) async {
    if (bytes.isEmpty) { if (showFeedback) toast('The selected font file is empty.'); return false; }
    if (installedFonts.containsKey(family) || availableFonts.contains(family) &&
        !appFontCatalog.containsKey(family)) {
      if (showFeedback) toast('$family is already available in VELTRIX Font Studio.');
      return false;
    }
    try {
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      final encoded = base64Encode(bytes);
      final box = await _openFontAssetsBox();
      await box.put('font:${Uri.encodeComponent(family)}', encoded);
      if (userImported) {
        await box.put('user:${Uri.encodeComponent(family)}', '1');
        userImportedFonts.add(family);
      }
      installedFonts[family] = encoded;
      if (showFeedback && mounted) { _updateToolPanel(() {}); toast('$family installed for offline use.'); }
      return true;
    } catch (error) {
      if (showFeedback) toast('Could not install $family: $error');
      return false;
    }
  }

  Future<void> _importFontBatch(
    Future<void> Function(Future<void> Function(String, Uint8List) importOne) loadItems,
  ) async {
    var imported = 0, skipped = 0, failed = 0;
    Future<void> importOne(String filename, Uint8List bytes) async {
      if (bytes.isEmpty) { failed++; return; }
      final leafName = filename.split(RegExp(r'[/\\]')).last;
      final family = leafName.replaceFirst(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
      if (family.isEmpty || installedFonts.containsKey(family)) { skipped++; return; }
      if (await _installFont(family, bytes, userImported: true, showFeedback: false)) { imported++; } else { failed++; }
    }
    try {
      await loadItems(importOne);
      if (mounted) { _updateToolPanel(() {}); toast('Font import complete: $imported added, $skipped skipped, $failed failed.'); }
    } catch (error) { if (mounted) toast('Font import failed: $error'); }
  }

  Future<Uint8List?> _readPickedFontBytes(PlatformFile file) async {
    final stream = file.readStream;
    if (stream != null) {
      final builder = BytesBuilder(copy: false);
      await for (final chunk in stream) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      return bytes.isEmpty ? null : bytes;
    }
    if (file.path != null && file.path!.isNotEmpty) {
      try {
        return await font_directory.readFontFile(file.path!);
      } on UnsupportedError {
        // Browser platforms fall back to picker-provided bytes.
      }
    }
    final bytes = file.bytes;
    return bytes == null || bytes.isEmpty ? null : bytes;
  }

  Future<void> importFont() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf', 'zip'],
        allowMultiple: true,
        // Browsers have no filesystem path or reliable read stream for
        // selected files, so request their bytes from the picker. Native
        // platforms stream one file at a time to avoid loading the whole batch.
        withData: kIsWeb,
        withReadStream: !kIsWeb,
      );
      if (picked == null || picked.files.isEmpty) return;
      await _importFontBatch((importOne) async {
        for (final file in picked.files) {
          final bytes = await _readPickedFontBytes(file);
          if (bytes == null || bytes.isEmpty) {
            // Count unreadable selections as failures instead of silently
            // reporting a successful import with missing fonts.
            await importOne(file.name, Uint8List(0));
            continue;
          }
          if (file.name.toLowerCase().endsWith('.zip')) {
            final archive = ZipDecoder().decodeBytes(bytes);
            for (final entry in archive.files) {
              if (!entry.isFile || !RegExp(r'\.(ttf|otf)$', caseSensitive: false).hasMatch(entry.name)) continue;
              final data = entry.readBytes();
              if (data != null && data.isNotEmpty) {
                await importOne(entry.name, Uint8List.fromList(data));
              }
            }
          } else {
            await importOne(file.name, bytes);
          }
        }
      });
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> importFontFolder() async {
    try {
      if (kIsWeb) {
        // The web picker uses the browser's directory-upload control
        // (webkitdirectory) and reads each selected font individually.
        await _importFontBatch(
          (importOne) => font_directory.importFontDirectory('', importOne),
        );
      } else {
        final folder = await FilePicker.platform.getDirectoryPath(
          dialogTitle: 'Select your fonts folder',
        );
        if (folder == null || folder.isEmpty) return;
        await _importFontBatch(
          (importOne) => font_directory.importFontDirectory(folder, importOne),
        );
      }
    } catch (error) {
      toast('Folder import failed: $error');
    }
  }

  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String appFontSearch = '';
    String? selectedUserFont;

    Future<void> applySelectedFont(String family, BuildContext sheetContext) async {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
      if (!await _ensureBundledFontLoaded(family)) return;
      _recordHistory();
      _updateToolPanel(() => layer.fontFamily = family);
      Navigator.pop(sheetContext);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => DefaultTabController(
          length: 2,
          initialIndex: initialTab,
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .82,
            child: Column(children: [
              const SizedBox(height: 12),
              Container(width: 42, height: 4, decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(8))),
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Row(children: [
                  Icon(Icons.folder_open_rounded, color: studioAccent),
                  SizedBox(width: 10),
                  Text('VELTRIX FONT LIBRARY', style: TextStyle(
                    color: Color(0xFFF4F1EA), fontSize: 13,
                    fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                ]),
              ),
              const TabBar(
                tabs: [Tab(text: 'App Fonts'), Tab(text: 'My Fonts')],
                labelColor: studioAccent,
                unselectedLabelColor: studioMuted,
                indicatorColor: studioAccent,
              ),
              Expanded(child: TabBarView(children: [
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('${appFontCatalog.length} typefaces are included in VELTRIX STUDIO and ready to use offline.',
                        style: const TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: TextField(
                      onChanged: (value) => setSheetState(() => appFontSearch = value.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search ${appFontCatalog.length} font families',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true, fillColor: studioDark,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(child: Builder(builder: (context) {
                    final families = appFontCatalog.keys.where((family) =>
                      family.toLowerCase().contains(appFontSearch)).toList()..sort();
                    return ListView.builder(
                      itemCount: families.length,
                      itemBuilder: (context, index) {
                        final family = families[index];
                        final installed = installedFonts.containsKey(family);
                        final isSelected = selectedAppFont == family;
                        return ListTile(
                          selected: isSelected,
                          leading: Icon(Icons.text_fields,
                            color: isSelected ? studioAccent : studioMuted),
                          title: Text(family, style: TextStyle(
                            color: Colors.white, fontFamily: installed ? family : null)),
                          subtitle: const Text('Bundled family · available offline'),
                          trailing: Icon(isSelected
                            ? Icons.radio_button_checked
                            : installed ? Icons.check_circle_outline : Icons.circle_outlined,
                            color: isSelected ? studioAccent : installed ? studioBlue : studioMuted),
                          onTap: () async {
                            if (await _ensureBundledFontLoaded(family)) {
                              setSheetState(() => selectedAppFont = family);
                            }
                          },
                        );
                      },
                    );
                  })),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                      child: Text('The quick brown fox jumps over the lazy dog',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: selectedAppFont, fontSize: 17, color: Colors.white)),
                    ),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          await applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SizedBox(width: double.infinity, child: FilledButton.icon(
                      onPressed: importFontFolder,
                      icon: const Icon(Icons.drive_folder_upload_outlined),
                      label: const Text('Import entire fonts folder'),
                    )),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Select multiple fonts or ZIP files'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Import a whole fonts folder, select multiple files, or choose a ZIP archive.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: studioMuted)))
                    : ListView.builder(
                        itemCount: userImportedFonts.length,
                        itemBuilder: (context, index) {
                          final family = userImportedFonts.elementAt(index);
                          final isSelected = selectedUserFont == family;
                          return ListTile(
                            selected: isSelected,
                            leading: Icon(Icons.font_download_outlined,
                              color: isSelected ? studioAccent : studioMuted),
                            title: Text(family, style: TextStyle(
                              color: Colors.white, fontFamily: family)),
                            subtitle: const Text('Your font · Stored on this device'),
                            trailing: Icon(isSelected
                              ? Icons.radio_button_checked : Icons.circle_outlined,
                              color: isSelected ? studioAccent : studioMuted),
                            onTap: () => setSheetState(() => selectedUserFont = family),
                          );
                        },
                      )),
                  if (selectedUserFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async => applySelectedFont(selectedUserFont!, sheetContext),
                      )),
                    ),
                ]),
              ])),
            ]),
          ),
        ),
      ),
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

  _EditorHistorySnapshot _captureEditorState() => _EditorHistorySnapshot(
    layers: _copyLayers(),
    groupedIds: Set<int>.from(groupedIds),
    canvasWidth: canvasWidth,
    canvasHeight: canvasHeight,
    backgroundColors: List<Color>.from(canvasBackgroundColors),
    backgroundImageData: canvasBackgroundImageData,
    preset: preset,
  );

  void _applyEditorState(_EditorHistorySnapshot snapshot) {
    layers..clear()..addAll(snapshot.layers);
    groupedIds..clear()..addAll(snapshot.groupedIds);
    groupedIds.removeWhere((id) => !layers.any((layer) => layer.id == id));
    canvasWidth = snapshot.canvasWidth;
    canvasHeight = snapshot.canvasHeight;
    canvasBackgroundColors = List<Color>.from(snapshot.backgroundColors);
    canvasBackgroundImageData = snapshot.backgroundImageData;
    preset = snapshot.preset;
    selectedId = layers.isEmpty ? -1 : layers.first.id;
    selectedIds..clear();
    if (selectedId >= 0) selectedIds.add(selectedId);
    nextId = layers.fold<int>(0, (value, item) => item.id > value ? item.id : value) + 1;
  }

  void _recordHistory() {
    undoStack.add(_captureEditorState());
    if (undoStack.length > 60) undoStack.removeAt(0);
    redoStack.clear();
  }

  void undo() {
    if (undoStack.isEmpty) { toast('Nothing to undo yet.'); return; }
    setState(() {
      redoStack.add(_captureEditorState());
      _applyEditorState(undoStack.removeLast());
    });
  }

  void redo() {
    if (redoStack.isEmpty) { toast('Nothing to redo yet.'); return; }
    setState(() {
      undoStack.add(_captureEditorState());
      _applyEditorState(redoStack.removeLast());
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

  // Tapping empty canvas space hides selection nodes without changing the
  // editor viewport. Keep the active tool shelf mounted: removing its height
  // would enlarge the Expanded canvas and make every object jump on screen.
  void clearCanvasSelection() {
    if (selectedId < 0 && selectedIds.isEmpty) return;
    setState(() {
      selectedId = -1;
      selectedIds.clear();
    });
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
    _recordHistory();
    setState(() { groupedIds..clear()..addAll(selectedIds); });
    toast('Objects grouped. Drag any selected object to move them together.');
  }

  void ungroupSelected() {
    if (groupedIds.isEmpty) return;
    _recordHistory();
    setState(() { groupedIds.clear(); });
    toast('Group separated.');
  }

  void add(LayerKind kind) {
    _recordHistory();
    setState(() {
      final label = kind == LayerKind.text ? 'New text' :
          kind == LayerKind.shape ? 'New shape' : 'Image placeholder';
      // New text is anchored at the exact centre of the artboard. The canvas
      // renderer positions text layers by their centre, so this keeps the
      // first typed line visible in the middle rather than near an edge.
      final isText = kind == LayerKind.text;
      final item = DesignLayer(nextId++, label, kind,
        x: isText ? .5 : .06,
        y: isText ? .5 : .58,
        text: isText ? 'DOUBLE TAP TO EDIT' : '');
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
      activeTab = 2;
      inlineEditor = 'shape';
      showContextToolbar = true;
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
  }

  Future<void> _openEraser(int id) async {
    final index = layers.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final layer = layers[index];
    if (layer.locked) { toast('Unlock this layer before erasing.'); return; }
    if (layer.kind == LayerKind.image) {
      if (layer.imageData == null || layer.imageData!.isEmpty) return;
      final imageBytes = await compute(_decodeBase64Image, layer.imageData!,
        debugLabel: 'Prepare image for eraser');
      final dimensions = await compute(_readImageDimensions, imageBytes,
        debugLabel: 'Read eraser image dimensions');
      if (!mounted) return;
      final result = await showDialog<Map<String, dynamic>>(context: context, barrierDismissible: false,
        builder: (_) => _ImageEraserDialog(imageBytes: imageBytes, initialBlur: layer.blur,
          imageAspectRatio: dimensions['width']! / dimensions['height']!));
      if (!mounted || result == null) return;
      final edited = result['image'] as Uint8List?;
      final encodedEdited = edited != null && edited.isNotEmpty
          ? await compute(_encodeBase64Image, edited, debugLabel: 'Save erased image')
          : null;
      if (!mounted) return;
      _recordHistory();
      setState(() {
        if (encodedEdited != null) layer.imageData = encodedEdited;
        layer.blur = (result['blur'] as num?)?.toDouble() ?? layer.blur;
      });
    } else {
      final result = await showDialog<Map<String, dynamic>>(context: context, barrierDismissible: false,
        builder: (_) => _VectorEraserDialog(layer: layer));
      if (!mounted || result == null) return;
      final strokes = (result['strokes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      _recordHistory();
      setState(() {
        layer.eraseStrokes = [...layer.eraseStrokes, ...strokes];
        layer.blur = (result['blur'] as num?)?.toDouble() ?? layer.blur;
      });
    }
    _toolPanelSetState?.call(() {});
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

    // Keep each object's anchor inside the artboard. This prevents imported
    // images and other layers from being dragged completely off-canvas, where
    // they become difficult to recover on touch devices. A small 2% inset
    // preserves edge access while still allowing near-full-bleed placement.
    // Apply the same constraint to grouped selections so their relative
    // spacing is preserved and the group remains recoverable.
    final movingIds = groupedIds.contains(id)
        ? groupedIds.toSet()
        : (selectedIds.contains(id) && selectedIds.length > 1
            ? selectedIds.toSet()
            : <int>{id});
    final movingLayers = layers
        .where((layer) => movingIds.contains(layer.id) && !layer.locked)
        .toList();
    if (movingLayers.isEmpty) return;

    final canvasHeightOnScreen =
        side * canvasHeight.toDouble() / canvasWidth.toDouble();
    final normalizedDelta = canvasDragDeltaToNormalized(
      delta, side, canvasHeightOnScreen);

    setState(() {
      for (final item in movingLayers) {
        item.x = (item.x + normalizedDelta.dx).clamp(0.02, 0.98).toDouble();
        item.y = (item.y + normalizedDelta.dy).clamp(0.02, 0.98).toDouble();
      }
      verticalGuideX = null;
      horizontalGuideY = null;
    });
  }

  void endLayerMove() {
    if (verticalGuideX == null && horizontalGuideY == null) return;
    setState(() {
      verticalGuideX = null;
      horizontalGuideY = null;
    });
  }

  void resizeLayer(int id, double delta, double canvasSide,
      double canvasHeightOnScreen) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked ||
        canvasSide <= 0 || canvasHeightOnScreen <= 0) return;
    final layer = matches.first;
    final maxScale = layer.kind == LayerKind.image ? 12.0 : 8.0;
    final previousScale = layer.scale;
    final nextScale = (previousScale + delta * .008)
        .clamp(.05, maxScale).toDouble();
    setState(() {
      // The image transform already scales around its frame centre.
      // Keep the Positioned origin stable; shifting x/y here double-counts
      // that centre offset and pins full-bleed images against the top-left.
      layer.scale = nextScale;
    });
  }

  void stretchLayerWidth(int id, double delta, double canvasSide) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked || canvasSide <= 0) return;
    final layer = matches.first;
    final maxWidthScale = layer.kind == LayerKind.image ? 12.0 : 8.0;
    final nextScale = (layer.widthScale + delta * .005)
        .clamp(.05, maxWidthScale).toDouble();

    // Text layers are positioned by their centre, while the right-side
    // handle is expected to resize from a fixed left edge. Compensate the
    // centre anchor by half the rendered width change so the left edge stays
    // stationary as the text box grows or shrinks.
    var anchorCorrection = 0.0;
    if (layer.kind == LayerKind.text && nextScale != layer.widthScale) {
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final style = TextStyle(
        fontSize: layer.fontSize,
        height: 1,
        fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
        fontStyle: layer.italic ? FontStyle.italic : FontStyle.normal,
        fontFamily: layer.fontFamily,
        letterSpacing: layer.letterSpacing,
      );
      final painter = TextPainter(
        text: TextSpan(text: displayText, style: style),
        textAlign: layer.textAlign,
        textDirection: Directionality.of(context),
      )..layout();
      final textPadding = 10.0 +
          (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0) +
          layer.backgroundStrokeWidth * 2;
      // Text boxes must remain stretchable beyond the artboard edge, just
      // like image and shape layers. Do not clamp at 90% of the canvas: that
      // makes the right handle appear dead once the initial text reaches it.
      final maxTextWidth = math.max(1.0, canvasSide * 4.0 - textPadding);
      final oldWidth = (painter.width * layer.widthScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble() + textPadding;
      final newWidth = (painter.width * nextScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble() + textPadding;
      anchorCorrection = (newWidth - oldWidth) / (2 * canvasSide);
    }

    setState(() {
      layer.widthScale = nextScale;
      if (anchorCorrection != 0) {
        layer.x = (layer.x + anchorCorrection).clamp(0.0, 1.0).toDouble();
      }
    });
  }

  void rotateLayer(int id, double angleDeltaRadians) {
    final matches = layers.where((layer) => layer.id == id);
    if (matches.isEmpty || matches.first.locked) return;
    setState(() => matches.first.rotation += angleDeltaRadians);
  }

  void alignSelected(String alignment) {
    if (selected == null || selected!.locked) return;
    _recordHistory();
    setState(() {
      switch (alignment) {
        case 'Left': selected!.x = .04; break;
        case 'Center': selected!.x = .50; break;
        case 'Right': selected!.x = .96; break;
        case 'Top': selected!.y = .04; break;
        case 'Middle': selected!.y = .50; break;
        case 'Bottom': selected!.y = .96; break;
      }
    });
    _toolPanelSetState?.call(() {});
  }

  void bringSelectedToFront() => _moveLayerToEdge(selectedId, 0);
  void sendSelectedToBack() => _moveLayerToEdge(selectedId, layers.length - 1);

  void _reorderLayers(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= layers.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= layers.length || newIndex == oldIndex) return;
    _recordHistory();
    setState(() {
      final moved = layers.removeAt(oldIndex);
      layers.insert(newIndex, moved);
    });
    _toolPanelSetState?.call(() {});
  }

  void _moveLayerToEdge(int id, int destination) {
    if (selected == null || selected!.locked) return;
    final index = layers.indexWhere((item) => item.id == id);
    if (index < 0 || index == destination) return;
    _recordHistory();
    setState(() {
      final item = layers.removeAt(index);
      final target = destination.clamp(0, layers.length);
      layers.insert(target, item);
    });
    _toolPanelSetState?.call(() {});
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
    'preset': preset,
    'groupedIds': groupedIds.toList(),
    'layers': layers.map((item) => item.toJson()).toList(),
  };

  void showSaveMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: studioPanel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 38, height: 4,
            decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(8)))),
          const SizedBox(height: 16),
          const Text('SAVE YOUR DESIGN', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 5),
          const Text('Keep an editable project or export a finished design.',
            style: TextStyle(color: studioMuted, fontSize: 12)),
          const SizedBox(height: 14),
          _saveMenuTile(sheetContext, Icons.save_outlined, 'Save',
            'Save this editable project on this device', () => saveProject()),
          _saveMenuTile(sheetContext, Icons.drive_file_rename_outline, 'Save As Project',
            'Name and export an editable VELTRIX project file', () => saveAsProject()),
          const Divider(color: studioBorder, height: 18),
          const Text('EXPORT DESIGN', style: TextStyle(
            color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 8),
          Wrap(spacing: 9, runSpacing: 9, children: [
            _formatTile('PNG', Icons.image_outlined, () => exportPng()),
            _formatTile('JPG', Icons.photo_outlined, () => exportJpg()),
            _formatTile('SVG', Icons.code_rounded, () => exportSvg()),
          ]),
          const SizedBox(height: 8),
        ]),
      )),
    );
  }

  Widget _saveMenuTile(BuildContext sheetContext, IconData icon, String title,
      String subtitle, VoidCallback action) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(width: 42, height: 42,
      decoration: BoxDecoration(color: studioBlue.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: studioBlue)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle, style: const TextStyle(color: studioMuted, fontSize: 11)),
    trailing: const Icon(Icons.chevron_right_rounded, color: studioMuted),
    onTap: () { Navigator.pop(sheetContext); action(); },
  );

  Widget _formatTile(String label, IconData icon, VoidCallback action) => InkWell(
    onTap: () { Navigator.pop(context); action(); },
    borderRadius: BorderRadius.circular(12),
    child: Container(width: 92, padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(color: studioSurface,
        border: Border.all(color: studioBorder),
        borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Icon(icon, color: studioBlue, size: 22),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
      ]),
    ),
  );

  Future<void> saveAsProject() async {
    final controller = TextEditingController(text: projectTitle);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: studioPanel,
        title: const Text('Save As Project'),
        content: TextField(controller: controller, autofocus: true,
          decoration: const InputDecoration(labelText: 'Project name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL')),
          FilledButton(onPressed: () {
            final value = controller.text.trim();
            if (value.isNotEmpty) Navigator.pop(dialogContext, value);
          }, child: const Text('CONTINUE')),
        ],
      ),
    );
    final safeName = name?.trim();
    if (safeName == null || safeName.isEmpty || !mounted) {
      controller.dispose();
      return;
    }
    setState(() => projectTitle = safeName);
    await saveProject();
    await exportProjectFile();
    controller.dispose();
  }

  Future<Uint8List> _captureCanvasBytes() async {
    if (mounted) setState(() => exportingCanvas = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = canvasKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw Exception('Canvas is not ready to export yet.');
      }
      final logicalSide = renderObject.size.width;
      if (logicalSide <= 0) throw Exception('Canvas has no exportable size.');
      final image = await renderObject.toImage(pixelRatio: canvasWidth / logicalSide);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw Exception('Image encoding failed.');
      return byteData.buffer.asUint8List();
    } finally {
      if (mounted) setState(() => exportingCanvas = false);
    }
  }

  void showShareMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: studioPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SHARE YOUR DESIGN', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 5),
          const Text('Choose a platform. Your device will show apps that can receive the design.',
            style: TextStyle(color: studioMuted, fontSize: 12)),
          const SizedBox(height: 18),
          Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 18, spacing: 8, children: [
            _socialShareTile('WhatsApp', FaIcon(FontAwesomeIcons.whatsapp, color: const Color(0xFF25D366), size: 23), sheetContext),
            _socialShareTile('Facebook', FaIcon(FontAwesomeIcons.facebookF, color: const Color(0xFF1877F2), size: 23), sheetContext),
            _socialShareTile('Instagram', FaIcon(FontAwesomeIcons.instagram, color: const Color(0xFFE4405F), size: 23), sheetContext),
            _socialShareTile('Messenger', FaIcon(FontAwesomeIcons.facebookMessenger, color: const Color(0xFF168AFF), size: 23), sheetContext),
            _socialShareTile('Telegram', FaIcon(FontAwesomeIcons.telegram, color: const Color(0xFF2AABEE), size: 23), sheetContext),
            _socialShareTile('TikTok', const FaIcon(FontAwesomeIcons.tiktok, color: Colors.white, size: 23), sheetContext),
            _socialShareTile('Pinterest', FaIcon(FontAwesomeIcons.pinterestP, color: const Color(0xFFE60023), size: 23), sheetContext),
            _socialShareTile('More apps', const Icon(Icons.more_horiz_rounded, color: studioBlue, size: 23), sheetContext),
          ]),
        ]),
      )),
    );
  }

  Widget _socialShareTile(String label, Widget icon, BuildContext sheetContext) =>
    SizedBox(width: 76, child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.pop(sheetContext);
        shareDesign(preferredPlatform: label == 'More apps' ? null : label);
      },
      child: Column(children: [
        Container(width: 48, height: 48,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07),
            border: Border.all(color: studioBorder),
            borderRadius: BorderRadius.circular(15)),
          child: Center(child: icon)),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
      ]),
    ));

  Future<void> shareDesign({String? preferredPlatform}) async {
    try {
      final bytes = await _captureCanvasBytes();
      final safeTitle = projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png',
          name: '${safeTitle.isEmpty ? 'veltrix_design' : safeTitle}.png')],
        subject: projectTitle,
        text: preferredPlatform == null
          ? 'Created with VELTRIX STUDIO — Create Without Limits.'
          : 'Share to $preferredPlatform — Created with VELTRIX STUDIO.',
      );
    } catch (error) {
      if (mounted) toast('Could not share design: $error');
    }
  }

  Future<void> saveProject() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('studio_projects_v1') ?? <String>[];
      final document = _projectDocument();
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      final serializedEntry = jsonEncode({
        'id': id, 'title': projectTitle,
        'savedAt': DateTime.now().toIso8601String(), 'document': document,
      });
      saved.removeWhere((entry) {
        try { return (jsonDecode(entry) as Map<String, dynamic>)['id'] == id; }
        catch (_) { return false; }
      });
      saved.insert(0, serializedEntry);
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
      canvasBackgroundImageData = canvas['backgroundImageData'] as String?;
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
        backgroundColor: const Color(0xFF100B26),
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
      final imageBytes = file.bytes!;
      if (imageBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Images must be 20 MB or smaller to keep editing responsive.');
        return;
      }
      final encodedImage = await compute(_encodeBase64Image, imageBytes,
        debugLabel: 'Prepare imported image');
      if (!mounted) return;
      _recordHistory();
      setState(() {
        final item = DesignLayer(nextId++, file.name, LayerKind.image, x: .12, y: .18);
        item.imageData = encodedImage;
        layers.insert(0, item);
        selectedId = item.id;
        selectedIds..clear()..add(item.id);
      });
      _toolPanelSetState?.call(() {});
    } catch (error) { toast('Could not import image: $error'); }
  }

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;

      // Require a deliberate logo-only selection before analysis. This keeps
      // book, paper, desk and other surrounding objects outside the trace.
      final sourceBytes = file.bytes!;
      if (sourceBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Trace images must be 20 MB or smaller to keep the editor responsive.');
        return;
      }
      final dimensions = await compute(_readImageDimensions, sourceBytes,
        debugLabel: 'Inspect logo image dimensions');
      if (!mounted) return;
      final imageWidth = dimensions['width']!;
      final imageHeight = dimensions['height']!;
      final selection = await showDialog<Rect>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _LogoTraceSelectionDialog(
          imageBytes: sourceBytes,
          imageWidth: imageWidth,
          imageHeight: imageHeight,
        ),
      );
      if (selection == null || !mounted) return;
      final left = (selection.left * imageWidth).floor().clamp(0, imageWidth - 1).toInt();
      final top = (selection.top * imageHeight).floor().clamp(0, imageHeight - 1).toInt();
      final right = (selection.right * imageWidth).ceil().clamp(left + 1, imageWidth).toInt();
      final bottom = (selection.bottom * imageHeight).ceil().clamp(top + 1, imageHeight).toInt();
      final traceBytes = await compute(_cropImageToPng, <String, Object?>{
        'bytes': sourceBytes, 'left': left, 'top': top,
        'right': right, 'bottom': bottom,
      }, debugLabel: 'Crop logo image for tracing');
      if (!mounted) return;

      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TRACE SELECTED LOGO', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Only the area you selected will be traced. Everything outside it is excluded.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'INTELLIGENT TRACE', 'Reconstruct the selected logo as one editable vector design.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep the selected logo crop as a reference and draw the path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = await compute(_encodeBase64Image, traceBytes, debugLabel: 'Prepare traced logo reference');
      if (mode == 'auto') {
        final cleanup = await showDialog<TraceCleanup>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: studioPanel,
            title: const Text('INTELLIGENT TRACE QUALITY'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                leading: const Icon(Icons.tune_rounded, color: studioBlue),
                title: const Text('Light Cleanup'),
                subtitle: const Text('Keeps more of the original sketch detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.light),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: studioBlue),
                title: const Text('Balanced Cleanup'),
                subtitle: const Text('Balances smoothness and detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.balanced),
              ),
              ListTile(
                leading: const Icon(Icons.center_focus_strong_rounded, color: studioBlue),
                title: const Text('Precision Cleanup'),
                subtitle: const Text('Preserves fine contour detail.'),
                onTap: () => Navigator.pop(dialogContext, TraceCleanup.precision),
              ),
            ]),
          ),
        );
        if (cleanup == null || !mounted) return;
        toast('Tracing the selected logo…');
        final analysis = await _traceSketch(traceBytes, cleanup: cleanup);
        if (!mounted) return;
        if (analysis.elements.isEmpty) {
          toast('No clear logo outline was found inside that selection. Select the logo more closely and try again.');
          return;
        }

        // One logo = one vector layer. The largest contour is the main path;
        // every other detected contour and enclosed counter is attached to
        // that same compound path, never emitted as a duplicate layer.
        toast('Building one editable logo…');
        final mainElement = analysis.elements.first;
        final allSubpaths = <List<Offset>>[
          ...mainElement.subpaths,
          for (final element in analysis.elements.skip(1)) element.points,
          for (final element in analysis.elements.skip(1))
            ...element.subpaths,
        ];
        final reference = DesignLayer(nextId++, '${file.name} — selected sketch reference', LayerKind.image, x: .12, y: .18);
        reference.imageData = encoded;
        reference.opacity = .32;
        final vector = DesignLayer(
          nextId++,
          '${file.name} — Logo',
          LayerKind.bezier,
          x: .12,
          y: .18,
          color: mainElement.color,
        );
        vector.bezierReferenceLayerId = reference.id;
        vector.bezierNeedsApproval = true;
        vector.bezierShowNodes = false;
        vector.bezierPoints = mainElement.points;
        vector.bezierSubpaths = allSubpaths;
        vector.bezierNodes = mainElement.nodes;
        vector.bezierClosed = mainElement.closed;
        vector.bezierAutoRefine = true;
        vector.bezierStrokeWidth = mainElement.isLine ? 1.8 : 2.4;
        if (!mounted) return;
        _recordHistory();
        setState(() {
          layers.insert(0, reference);
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('One logo vector created from the selected area. No surrounding page or book area was traced.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — selected tracing reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, 'Manual logo trace', LayerKind.bezier, x: .12, y: .18);
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierAutoRefine = true;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Manual trace ready. Only the selected logo crop is retained as the reference.');
      }
    } catch (error) {
      if (mounted) toast('Could not process logo: $error');
    }
  }

  void cancelBezierArtwork() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) return;
    final referenceId = path.bezierReferenceLayerId;
    _recordHistory();
    setState(() {
      if (referenceId != null) {
        layers.removeWhere((item) =>
          item.kind == LayerKind.bezier && item.bezierReferenceLayerId == referenceId);
        final references = layers.where((item) => item.id == referenceId);
        final reference = references.isEmpty ? null : references.first;
        if (reference != null) {
          reference.visible = true;
          reference.locked = false;
          reference.opacity = 1;
          selectedId = reference.id;
          selectedIds..clear()..add(reference.id);
        }
      } else {
        layers.removeWhere((item) => item.id == path.id);
        selectedId = layers.isEmpty ? -1 : layers.first.id;
        selectedIds..clear();
        if (layers.isNotEmpty) selectedIds.add(selectedId);
      }
      inlineEditor = null;
    });
    _toolPanelSetState?.call(() {});
    toast('Trace cancelled. Your original sketch is preserved.');
  }

  void showBezierComparison() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) return;
    final referenceId = path.bezierReferenceLayerId;
    final references = referenceId == null
        ? <DesignLayer>[]
        : layers.where((item) => item.id == referenceId).toList();
    if (references.isEmpty || references.first.imageData == null) {
      toast('The original sketch reference is unavailable.');
      return;
    }
    final reference = references.first;
    final vectors = layers.where((item) =>
      item.kind == LayerKind.bezier &&
      item.bezierReferenceLayerId == referenceId).toList().reversed.toList();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: studioPanel,
        title: const Text('BEFORE / AFTER COMPARISON'),
        content: SizedBox(
          width: math.min(620.0, MediaQuery.of(dialogContext).size.width * .88),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('ORIGINAL SKETCH', style: TextStyle(
                  color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: Colors.white,
                    alignment: Alignment.center,
                    child: Image.memory(
                      base64Decode(reference.imageData!),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('RECONSTRUCTED VECTOR', style: TextStyle(
                  color: studioMuted, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    color: Colors.white,
                    alignment: Alignment.center,
                    child: Stack(
                      fit: StackFit.expand,
                      children: vectors.map((vector) => CustomPaint(
                        painter: _BezierPainter(
                          points: vector.bezierPoints,
                          subpaths: vector.bezierSubpaths,
                          nodes: vector.bezierNodes,
                          color: vector.color,
                          closed: vector.bezierClosed,
                          autoRefine: vector.bezierAutoRefine,
                          showNodes: false,
                          strokeWidth: vector.bezierStrokeWidth,
                          edgeSmooth: vector.bezierEdgeSmooth,
                        ),
                      )).toList(),
                    ),
                  ),
                ),
              ])),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CLOSE'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              finalizeBezierArtwork();
            },
            child: const Text('APPLY VECTOR'),
          ),
        ],
      ),
    );
  }

  void finalizeBezierArtwork() {
    final path = selected;
    if (path == null || path.kind != LayerKind.bezier) {
      toast('Select the traced logo first.');
      return;
    }
    if (path.bezierPoints.length < 3) {
      toast('Add at least three points before finishing the logo.');
      return;
    }
    _recordHistory();
    setState(() {
      final referenceId = path.bezierReferenceLayerId;
      if (referenceId != null) {
        final references = layers.where((item) => item.id == referenceId);
        final reference = references.isEmpty ? null : references.first;
        if (reference != null) {
          reference.name = 'Original sketch — reference';
          reference.visible = false;
          reference.locked = true;
          reference.opacity = 1;
        }
      }
      final approvedPaths = referenceId == null
          ? <DesignLayer>[path]
          : layers.where((item) =>
              item.kind == LayerKind.bezier &&
              item.bezierReferenceLayerId == referenceId).toList();
      for (final vector in approvedPaths) {
        vector.bezierReferenceLayerId = null;
        vector.bezierNeedsApproval = false;
        vector.bezierShowNodes = false;
        vector.name = vector.name
            .replaceAll(' — vector trace', '')
            .replaceAll('Manual logo trace', 'Logo');
      }
      selectedId = path.id;
      selectedIds..clear()..add(path.id);
      inlineEditor = null;
    });
    _toolPanelSetState?.call(() {});
    toast('Logo finished. Anchor nodes and the sketch reference are hidden; the vector remains editable and recolourable.');
  }

  Widget _sketchModeTile(BuildContext sheetContext, String title, String description,
      IconData icon, String value) => Material(
    color: studioSurface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pop(sheetContext, value),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(
            gradient: studioGradient, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .6)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(color: studioMuted, fontSize: 12, height: 1.35)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: studioMuted),
        ]),
      ),
    ),
  );

  Future<TraceAnalysis> _traceSketch(Uint8List bytes, {TraceCleanup cleanup = TraceCleanup.balanced}) async {
    // Deterministic on-device analysis; each detected connected region becomes
    // its own Bezier layer and remains editable in the existing layer stack.
    return IntelligentTraceEngine.analyze(
      bytes,
      settings: TraceSettings(cleanup: cleanup),
      // Preserve the full-detail tracing resolution used by the original
      // Bezier workflow. CPU-heavy analysis runs through compute() so native
      // editor interactions remain responsive while every detected region,
      // contour and negative-space detail is retained.
      maximumDimension: 1600,
    );
  }

  Future<void> importCanvasBackground() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final bytes = picked.files.single.bytes!;
      if (bytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Background images must be 20 MB or smaller.');
        return;
      }
      final encoded = await compute(_encodeBase64Image, bytes,
        debugLabel: 'Prepare canvas background');
      if (!mounted) return;
      _recordHistory();
      setState(() => canvasBackgroundImageData = encoded);
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    _recordHistory();
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
  }

  Future<void> replaceSelectedImage() async {
    if (selected == null || selected!.kind != LayerKind.image) return;
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      final imageBytes = file.bytes!;
      if (imageBytes.lengthInBytes > 20 * 1024 * 1024) {
        toast('Replacement images must be 20 MB or smaller to keep editing responsive.');
        return;
      }
      final encoded = await compute(_encodeBase64Image, imageBytes,
        debugLabel: 'Prepare replacement image');
      if (!mounted || selected == null || selected!.kind != LayerKind.image) return;
      _recordHistory();
      setState(() {
        selected!.imageData = encoded;
        selected!.name = file.name;
      });
      _toolPanelSetState?.call(() {});
      toast('Image replaced.');
    } catch (error) { toast('Could not replace image: $error'); }
  }

  Future<void> exportPng() async {
    try {
      final bytes = await _captureCanvasBytes();
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as PNG',
        fileName: '${projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.png',
        type: FileType.custom,
        allowedExtensions: ['png'],
        bytes: bytes,
      );
      if (savedPath != null) toast('PNG exported successfully.');
    } catch (error) {
      toast('PNG export failed: $error');
    }
  }

  Future<void> exportJpg() async {
    try {
      final pngBytes = await _captureCanvasBytes();
      final bytes = await compute(_encodeJpegInWorker, pngBytes,
        debugLabel: 'Encode exported JPG');
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export design as JPG',
        fileName: '${projectTitle.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.jpg',
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg'],
        bytes: bytes,
      );
      if (savedPath != null) toast('JPG exported successfully.');
    } catch (error) {
      toast('JPG export failed: $error');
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

  String _svgGradientDefinition(String id, StudioGradientConfig? config, Color start, Color end) {
    final spec = config ?? StudioGradientConfig(stops: [
      StudioGradientStop(id: 'legacy-start', color: start, position: 0),
      StudioGradientStop(id: 'legacy-end', color: end, position: 1),
    ]);
    final ordered = [...spec.stops]..sort((a, b) => a.position.compareTo(b.position));
    final stopMarkup = <String>[];
    for (var i = 0; i < ordered.length; i++) {
      final stop = ordered[i];
      stopMarkup.add('<stop offset="${(stop.position * 100).toStringAsFixed(3)}%" stop-color="#${svgColorHex(stop.color)}" stop-opacity="${stop.color.opacity.toStringAsFixed(4)}"/>');
      if (i < ordered.length - 1) {
        final next = ordered[i + 1];
        final midpoint = stop.position + (next.position - stop.position) * stop.midpoint.clamp(.05, .95);
        if (midpoint > stop.position && midpoint < next.position) {
          final blend = Color.lerp(stop.color, next.color, .5)!;
          stopMarkup.add('<stop offset="${(midpoint * 100).toStringAsFixed(3)}%" stop-color="#${svgColorHex(blend)}" stop-opacity="${blend.opacity.toStringAsFixed(4)}"/>');
        }
      }
    }
    final stops = stopMarkup.join();
    if (spec.type == StudioGradientType.radial) {
      return '<radialGradient id="$id" cx="${spec.center.dx * 100}%" cy="${spec.center.dy * 100}%" r="${spec.radius * 100}%" gradientUnits="objectBoundingBox">$stops</radialGradient>';
    }
    if (spec.type == StudioGradientType.conic) {
      // SVG 1.1 has no native conic-gradient primitive. Preserve the stop
      // colours in a standards-compliant linear fallback rather than emitting
      // invalid SVG markup; PNG/JPG retain the true conic rendering.
      return '<linearGradient id="$id" x1="0%" y1="0%" x2="100%" y2="0%">$stops</linearGradient>';
    }
    return '<linearGradient id="$id" x1="${spec.start.dx * 100}%" y1="${spec.start.dy * 100}%" x2="${spec.end.dx * 100}%" y2="${spec.end.dy * 100}%" gradientUnits="objectBoundingBox">$stops</linearGradient>';
  }

  Future<void> exportSvg() async {
    try {
      final elements = <String>[];
      final definitions = <String>[];
      for (final layer in layers.where((item) => item.visible)) {
        final x = (layer.x * canvasWidth).round();
        final y = (layer.y * canvasHeight).round();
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
          final framePadding = (layer.backgroundEnabled ? layer.backgroundPadding : 0.0) +
              layer.backgroundStrokeWidth;
          final backgroundX = anchor == 'start' ? -framePadding :
              anchor == 'middle' ? -estimatedWidth / 2 - framePadding :
              -estimatedWidth - framePadding;
          final backgroundFill = layer.backgroundEnabled
              ? '#${svgColorHex(layer.textBackgroundColor)}' : 'none';
          final backgroundStroke = layer.backgroundStrokeWidth > 0
              ? '#${svgColorHex(layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0.0, 1.0)))}'
              : 'none';
          final textBackground = (layer.backgroundEnabled || layer.backgroundStrokeWidth > 0)
              ? '<rect x="$backgroundX" y="${-layer.fontSize * .88 - framePadding}" width="${estimatedWidth + framePadding * 2}" height="${lines.length * layer.fontSize * 1.2 + framePadding * 2}" rx="${layer.backgroundRadius}" fill="$backgroundFill" stroke="$backgroundStroke" stroke-width="${layer.backgroundStrokeWidth}"/>'
              : '';
          String fill = '#${svgColorHex(layer.color)}';
          if (layer.gradientEnabled) {
            final gradientId = 'text-gradient-${layer.id}';
            definitions.add(_svgGradientDefinition(gradientId, layer.gradientConfig, layer.gradientStart, layer.gradientEnd));
            fill = 'url(#$gradientId)';
          }
          final stroke = layer.outlineWidth > 0
              ? '#${svgColorHex(layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0.0, 1.0)))}'
              : 'none';
          final shadowId = 'text-shadow-${layer.id}';
          final filter = layer.shadowEnabled
              ? ' filter="url(#$shadowId)"' : '';
          if (layer.shadowEnabled) {
            definitions.add('<filter id="$shadowId" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="3" dy="3" stdDeviation="${layer.shadowBlur / 2}" flood-color="#${svgColorHex(layer.shadowColor)}" flood-opacity="${layer.shadowOpacity.clamp(0.0, 1.0)}"/></filter>');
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
          final imageShadowId = 'image-shadow-${layer.id}';
          final imageFilter = layer.shadowEnabled ? ' filter="url(#$imageShadowId)"' : '';
          if (layer.shadowEnabled) {
            definitions.add('<filter id="$imageShadowId" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="3" dy="3" stdDeviation="${layer.shadowBlur / 2}" flood-color="#${svgColorHex(layer.shadowColor)}" flood-opacity="${layer.shadowOpacity.clamp(0.0, 1.0)}"/></filter>');
          }
          final imageFrame = layer.backgroundStrokeWidth > 0
              ? '<rect x="-${layer.backgroundStrokeWidth}" y="-${layer.backgroundStrokeWidth}" width="${160 + layer.backgroundStrokeWidth * 2}" height="${160 + layer.backgroundStrokeWidth * 2}" fill="#${svgColorHex(layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0.0, 1.0)))}"/>'
              : '';
          final imageOutline = layer.outlineWidth > 0
              ? '<rect x="0" y="0" width="160" height="160" fill="none" stroke="#${svgColorHex(layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0.0, 1.0)))}" stroke-width="${layer.outlineWidth}"/>'
              : '';
          elements.add('<g transform="$transform" opacity="$opacity"$imageFilter>$imageFrame<image x="0" y="0" width="160" height="160" preserveAspectRatio="xMidYMid meet" href="data:$mime;base64,${layer.imageData}"/>$imageOutline</g>');
        } else if (layer.kind == LayerKind.bezier) {
          if (layer.bezierNodes.isNotEmpty || layer.bezierPoints.isNotEmpty) {
            final commands = <String>[];
            if (layer.bezierNodes.isNotEmpty) {
              final nodes = layer.bezierNodes;
              final first = nodes.first.anchor * 180;
              commands.add('M ${first.dx.toStringAsFixed(2)} ${first.dy.toStringAsFixed(2)}');
              final segments = layer.bezierClosed ? nodes.length : nodes.length - 1;
              for (var index = 0; index < segments; index++) {
                final a = nodes[index], b = nodes[(index + 1) % nodes.length];
                final c1 = (a.anchor + a.outHandle) * 180;
                final c2 = (b.anchor + b.inHandle) * 180;
                final end = b.anchor * 180;
                commands.add('C ${c1.dx.toStringAsFixed(2)} ${c1.dy.toStringAsFixed(2)} ${c2.dx.toStringAsFixed(2)} ${c2.dy.toStringAsFixed(2)} ${end.dx.toStringAsFixed(2)} ${end.dy.toStringAsFixed(2)}');
              }
            } else {
              final points = layer.bezierPoints.map((point) => Offset(point.dx * 180, point.dy * 180)).toList();
              final first = points.first;
              commands.add('M ${first.dx.toStringAsFixed(2)} ${first.dy.toStringAsFixed(2)}');
              for (var index = 1; index < points.length; index++) {
                final previous = points[index - 1], current = points[index];
                final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
                commands.add('Q ${previous.dx.toStringAsFixed(2)} ${previous.dy.toStringAsFixed(2)} ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)}');
                if (index == points.length - 1) commands.add('Q ${midpoint.dx.toStringAsFixed(2)} ${midpoint.dy.toStringAsFixed(2)} ${current.dx.toStringAsFixed(2)} ${current.dy.toStringAsFixed(2)}');
              }
            }
            if (layer.bezierClosed && commands.isNotEmpty) commands.add('Z');
            for (final subpath in layer.bezierSubpaths) {
              if (subpath.length < 3) continue;
              final firstHole = subpath.first * 180;
              commands.add('M ${firstHole.dx.toStringAsFixed(2)} ${firstHole.dy.toStringAsFixed(2)}');
              for (final point in subpath.skip(1)) {
                final scaled = point * 180;
                commands.add('L ${scaled.dx.toStringAsFixed(2)} ${scaled.dy.toStringAsFixed(2)}');
              }
              commands.add('Z');
            }
            final fill = layer.bezierClosed ? '#${svgColorHex(layer.color)}' : 'none';
            final pathData = commands.join(' ');
            elements.add('<g transform="$transform" opacity="$opacity"><path d="$pathData" fill="$fill" fill-opacity="1" fill-rule="evenodd" stroke="#${svgColorHex(layer.color)}" stroke-width="${layer.bezierStrokeWidth}" stroke-linecap="round" stroke-linejoin="round"/></g>');
          }
        } else if (layer.kind == LayerKind.shape) {
          String fill = '#${svgColorHex(layer.color)}';
          if (layer.shapeGradientEnabled) {
            final gradientId = 'shape-gradient-${layer.id}';
            definitions.add(_svgGradientDefinition(gradientId, layer.gradientConfig, layer.gradientStart, layer.gradientEnd));
            fill = 'url(#$gradientId)';
          }
          final stroke = layer.shapeStrokeWidth > 0
              ? '#${svgColorHex(layer.shapeStrokeColor)}' : 'none';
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
      final background = '<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#${svgColorHex(canvasBackgroundColors.first)}" stop-opacity="${canvasBackgroundColors.first.opacity}"/><stop offset="1" stop-color="#${svgColorHex(canvasBackgroundColors.last)}" stop-opacity="${canvasBackgroundColors.last.opacity}"/></linearGradient>';
      final defs = '<defs>$background${definitions.join()}</defs>';
      String backgroundImage = '';
      if (canvasBackgroundImageData != null) {
        final bytes = base64Decode(canvasBackgroundImageData!);
        final isJpeg = bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
        final isWebp = bytes.length >= 12 && String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
        final mime = isJpeg ? 'image/jpeg' : isWebp ? 'image/webp' : 'image/png';
        backgroundImage = '<image x="0" y="0" width="$canvasWidth" height="$canvasHeight" preserveAspectRatio="xMidYMid slice" href="data:$mime;base64,$canvasBackgroundImageData"/>';
      }
      final svg = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="$canvasWidth" height="$canvasHeight" viewBox="0 0 $canvasWidth $canvasHeight">$defs<rect width="$canvasWidth" height="$canvasHeight" fill="url(#bg)"/>$backgroundImage ${elements.join()}</svg>';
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
    final controller = TextEditingController(text: existing?.text ?? 'New text');
    final focusNode = FocusNode();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final availableHeight = (media.size.height - media.viewInsets.bottom - 28)
            .clamp(260.0, media.size.height * .90).toDouble();

        Widget actionButton({
          required Widget child,
          required VoidCallback onPressed,
          Color color = studioBlue,
          double? width,
        }) => SizedBox(
          width: width,
          height: 52,
          child: FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            ),
            child: child,
          ),
        );

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
          child: SizedBox(
            width: double.infinity,
            height: availableHeight,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                  child: Row(
                    children: [
                      actionButton(
                        width: 50,
                        child: const Text('Tt', style: TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white)),
                        onPressed: () => focusNode.requestFocus(),
                      ),
                      const SizedBox(width: 8),
                      actionButton(
                        width: 50,
                        color: studioAccent,
                        child: const Icon(Icons.delete_outline_rounded, size: 25),
                        onPressed: () {
                          if (existing != null) {
                            deleteLayer(existing.id);
                            Navigator.pop(dialogContext);
                          } else {
                            controller.clear();
                            focusNode.requestFocus();
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            style: FilledButton.styleFrom(
                              backgroundColor: studioBlue,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
                            ),
                            child: const Text('CANCEL', style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      actionButton(
                        width: 54,
                        color: studioAccent,
                        child: const Text('OK', style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                        onPressed: () {
                          final value = controller.text;
                          if (existing != null) {
                            if (existing.text != value) {
                              _recordHistory();
                              setState(() => existing.text = value);
                            }
                          } else if (value.trim().isNotEmpty) {
                            add(LayerKind.text);
                            final created = selected;
                            if (created != null) {
                              setState(() {
                                created.text = value;
                                created.name = 'Text';
                              });
                            }
                          }
                          _toolPanelSetState?.call(() {});
                          Navigator.pop(dialogContext);
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    expands: true,
                    minLines: null,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(
                      color: Color(0xFF111111),
                      fontSize: 25,
                      height: 1.25,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Type your text here',
                      hintStyle: TextStyle(color: Color(0xFF777777)),
                      filled: true,
                      fillColor: Colors.white,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.fromLTRB(12, 10, 12, 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() {
      // Wait for the dialog's reverse transition to detach the editor before
      // disposing the objects still referenced by TextField and EditableText.
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        controller.dispose();
        focusNode.dispose();
      });
    });
  }

  void editShape() {
    final layer = selected;
    if (layer == null || layer.kind != LayerKind.shape) {
      toast('Select a shape to edit.');
      return;
    }
    setState(() {
      activeTab = 2;
      quickTool = null;
      inlineEditor = 'shape';
      showContextToolbar = true;
    });
  }


  Future<Color?> _pickGradientStopColor(Color initial) async {
    var hsv = HSVColor.fromColor(initial);
    var alpha = initial.opacity;
    final hexController = TextEditingController(
      text: '#${initial.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
    );
    try {
      return await showDialog<Color>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) {
          final current = hsv.withAlpha(alpha).toColor();
          final size = MediaQuery.sizeOf(context);
          final wheelSize = math.min(size.width - 92, 270.0).clamp(170.0, 270.0).toDouble();
          return Dialog(
            backgroundColor: Colors.white,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('COLOR THEORY', style: TextStyle(color: Color(0xFF292929), fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                  Container(width: 48, height: 48, decoration: BoxDecoration(color: current, shape: BoxShape.circle, border: Border.all(color: Colors.black26))),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: wheelSize,
                    height: wheelSize,
                    child: GestureDetector(
                      onPanDown: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize), (h, s) {
                        refresh(() { hsv = hsv.withHue(h).withSaturation(s); hexController.text = '#${hsv.withAlpha(alpha).toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'; });
                      }),
                      onPanUpdate: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize), (h, s) {
                        refresh(() { hsv = hsv.withHue(h).withSaturation(s); hexController.text = '#${hsv.withAlpha(alpha).toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'; });
                      }),
                      child: CustomPaint(painter: _ColorWheelPainter(hue: hsv.hue, saturation: hsv.saturation)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      key: const ValueKey('gradient-stop-pure-black'),
                      avatar: const CircleAvatar(
                        radius: 9,
                        backgroundColor: Color(0xFF000000),
                        foregroundColor: Colors.white,
                        child: Icon(Icons.check, size: 11),
                      ),
                      label: const Text('BLACK  #000000'),
                      onPressed: () {
                        const black = Color(0xFF000000);
                        refresh(() {
                          hsv = HSVColor.fromColor(black);
                          alpha = 1;
                          hexController.text = '#000000';
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: hexController,
                    style: const TextStyle(color: Color(0xFF333333)),
                    decoration: const InputDecoration(labelText: 'HEX colour', labelStyle: TextStyle(color: Color(0xFF666666))),
                    onSubmitted: (value) {
                      final raw = value.trim().replaceAll('#', '');
                      final parsed = int.tryParse(raw, radix: 16);
                      if (parsed != null && (raw.length == 6 || raw.length == 8)) {
                        final color = raw.length == 6 ? Color(0xFF000000 | parsed) : Color(parsed);
                        refresh(() { hsv = HSVColor.fromColor(color); alpha = color.opacity; });
                      }
                    },
                  ),
                  Row(children: [
                    const SizedBox(width: 55, child: Text('Opacity', style: TextStyle(color: Color(0xFF444444), fontSize: 11))),
                    Expanded(child: Slider(value: alpha.clamp(0.0, 1.0).toDouble(), onChanged: (v) => refresh(() => alpha = v))),
                    Text('${(alpha * 100).round()}%', style: const TextStyle(color: Color(0xFF444444), fontSize: 11)),
                  ]),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL')),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: () => Navigator.pop(dialogContext, hsv.withAlpha(alpha).toColor()), child: const Text('APPLY')),
                  ]),
                ]),
              ),
            ),
          );
        }),
      );
    } finally {
      hexController.dispose();
    }
  }

  Future<void> _openAdvancedGradientEditor(DesignLayer layer) async {
    _recordHistory();
    final previousConfig = layer.gradientConfig?.copy();
    final previousStart = layer.gradientStart;
    final previousEnd = layer.gradientEnd;
    final previousStartOpacity = layer.gradientStartOpacity;
    final previousEndOpacity = layer.gradientEndOpacity;
    final previousTextEnabled = layer.gradientEnabled;
    final previousShapeEnabled = layer.shapeGradientEnabled;
    final initial = previousConfig ?? StudioGradientConfig(stops: [
      StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
      StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
    ]);
    void applyPreview(StudioGradientConfig config) {
      if (!mounted) return;
      _updateToolPanel(() {
        layer.gradientConfig = config;
        if (layer.kind == LayerKind.text || layer.kind == LayerKind.image || layer.kind == LayerKind.bezier) {
          layer.gradientEnabled = true;
        }
        if (layer.kind == LayerKind.shape) layer.shapeGradientEnabled = true;
        layer.gradientStart = config.stops.first.color;
        layer.gradientEnd = config.stops.last.color;
        layer.gradientStartOpacity = config.stops.first.color.opacity;
        layer.gradientEndOpacity = config.stops.last.color.opacity;
      });
    }
    final result = await showStudioGradientEditor(
      context: context,
      initial: initial,
      pickColor: _pickGradientStopColor,
      onPreview: applyPreview,
    );
    if (!mounted) return;
    if (result == null) {
      _updateToolPanel(() {
        layer.gradientConfig = previousConfig;
        layer.gradientStart = previousStart;
        layer.gradientEnd = previousEnd;
        layer.gradientStartOpacity = previousStartOpacity;
        layer.gradientEndOpacity = previousEndOpacity;
        layer.gradientEnabled = previousTextEnabled;
        layer.shapeGradientEnabled = previousShapeEnabled;
      });
      return;
    }
    applyPreview(result);
  }

  void _showColorStudio({
    required Color initialColor,
    required ValueChanged<Color> onColor,
    ValueChanged<List<Color>>? onGradient,
    bool forBackground = false,
    bool startWithGradient = false,
  }) {
    final hsv = HSVColor.fromColor(initialColor);
    setState(() {
      _colorStudioColor = initialColor;
      _colorStudioStart = initialColor;
      _colorStudioEnd = hsv.withHue((hsv.hue + 115) % 360).toColor();
      _colorStudioHue = hsv.hue;
      _colorStudioSaturation = hsv.saturation;
      _colorStudioBrightness = hsv.value;
      _colorStudioOpacity = initialColor.opacity;
      _colorStudioActiveStop = 0;
      _colorStudioTab = startWithGradient ? 1 : 0;
      _colorTheoryOpen = false;
      _colorStudioForBackground = forBackground;
      _colorStudioReturnEditor = inlineEditor;
      if (forBackground) activeTab = 0;
      _inlineColorChanged = onColor;
      _inlineGradientChanged = onGradient;
      quickTool = null;
      inlineEditor = 'colorStudio';
      showContextToolbar = true;
    });
  }

  void _showWheelColorPicker({
    required Color initialColor,
    required ValueChanged<Color> onColor,
    ValueChanged<List<Color>>? onGradient,
    bool startWithGradient = false,
  }) {
    showDialog<Color>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final startHsv = HSVColor.fromColor(initialColor);
        double hue = startHsv.hue, saturation = startHsv.saturation;
        double brightness = startHsv.value, opacity = initialColor.opacity;
        bool editingHex = false;
        final hexController = TextEditingController(
          text: '#${initialColor.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
        );
        Color draft() => HSVColor.fromAHSV(opacity, hue, saturation, brightness).toColor();
        void syncHex(Color c) {
          hexController.text = '#${c.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
        }
        return StatefulBuilder(builder: (context, refresh) {
          final current = draft();
          final size = MediaQuery.of(context).size;
          final wheelSize = math.min(size.width - 86, size.height * .39).clamp(190.0, 330.0).toDouble();
          Widget gradientSlider(double value, double min, double max, List<Color> colors,
              ValueChanged<double> changed, {bool checkerboard = false}) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: SizedBox(height: 42, child: Stack(alignment: Alignment.center, children: [
              Positioned(left: 12, right: 12, child: Container(
                height: 22,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFF999999), width: 1.2),
                ),
                child: Stack(fit: StackFit.expand, children: [
                  if (checkerboard)
                    CustomPaint(painter: _TransparencyCheckerboardPainter(color: colors.last)),
                  if (!checkerboard)
                    DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: colors))),
                ]),
              )),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 22, activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent, thumbColor: Colors.white,
                  overlayColor: Colors.transparent,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
                ),
                child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max,
                  onChanged: changed),
              ),
            ])));
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 620, maxHeight: size.height * .9),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 68,
                    height: 68,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black38, width: 1.5),
                    ),
                    child: Stack(fit: StackFit.expand, children: [
                      CustomPaint(
                        painter: _TransparencyCheckerboardPainter(
                          color: current,
                          showRamp: false,
                        ),
                      ),
                      ColoredBox(color: current),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Container(height: 52, padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: const Color(0xFFF5F5F5),
                      border: Border.all(color: const Color(0xFFD7D7D7))),
                    child: Row(children: [
                      Expanded(child: editingHex
                        ? TextField(controller: hexController, autofocus: true,
                            style: const TextStyle(color: Color(0xFF555555), fontSize: 14),
                            decoration: const InputDecoration(border: InputBorder.none, isDense: true, hintText: '#RRGGBB'),
                            onSubmitted: (value) {
                              final raw = value.trim().replaceAll('#', '');
                              if (raw.length == 6 || raw.length == 8) {
                                final parsed = int.tryParse(raw, radix: 16);
                                if (parsed != null) {
                                  final c = raw.length == 6 ? Color(0xFF000000 | parsed) : Color(parsed);
                                  final hsv = HSVColor.fromColor(c);
                                  refresh(() { hue=hsv.hue; saturation=hsv.saturation; brightness=hsv.value; opacity=c.opacity; editingHex=false; });
                                }
                              }
                            })
                        : Text(
                          '#${current.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}  -  (${current.alpha},${current.red},${current.green},${current.blue})',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF666666), fontSize: 13))),
                      IconButton(tooltip: 'Sample selected layer colour',
                        onPressed: () {
                          final c = selected?.color ?? initialColor;
                          final hsv = HSVColor.fromColor(c);
                          refresh(() { hue=hsv.hue; saturation=hsv.saturation; brightness=hsv.value; opacity=c.opacity; syncHex(c); });
                        },
                        icon: const Icon(Icons.colorize, color: Colors.white),
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF707070))),
                      IconButton(tooltip: 'Edit hexadecimal colour',
                        onPressed: () => refresh(() => editingHex = !editingHex),
                        icon: const Icon(Icons.edit, color: Colors.white),
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF707070))),
                    ])),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('color-theory-transparent'),
                    onPressed: () => refresh(() {
                      // PixelLab-style transparent choice: preserve a true zero
                      // alpha value and let the normal OK/apply callback commit it.
                      opacity = 0;
                      syncHex(draft());
                    }),
                    icon: const Icon(Icons.grid_on, size: 17),
                    label: const Text('TRANSPARENT'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF333333),
                      side: BorderSide(
                        color: opacity == 0 ? const Color(0xFF008577) : const Color(0xFFB8B8B8),
                        width: opacity == 0 ? 2 : 1,
                      ),
                      backgroundColor: opacity == 0 ? const Color(0xFFE4F4F1) : Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  if (opacity == 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text('TRANSPARENT SELECTED',
                        key: ValueKey('color-theory-transparent-selected'),
                        style: TextStyle(color: Color(0xFF008577), fontSize: 10,
                          fontWeight: FontWeight.w800, letterSpacing: .5)),
                    ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      ActionChip(
                        key: const ValueKey('color-picker-pure-black'),
                        avatar: const CircleAvatar(
                          backgroundColor: Color(0xFF000000),
                          child: Icon(Icons.check, color: Colors.white, size: 13),
                        ),
                        label: const Text('BLACK  #000000'),
                        onPressed: () => refresh(() {
                          hue = 0;
                          saturation = 0;
                          brightness = 0;
                          opacity = 1;
                          syncHex(const Color(0xFF000000));
                        }),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onPanDown: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize),
                      (h,s) => refresh(() { hue=h; saturation=s; syncHex(draft()); })),
                    onPanUpdate: (d) => _updateColorWheel(d.localPosition, Size(wheelSize, wheelSize),
                      (h,s) => refresh(() { hue=h; saturation=s; syncHex(draft()); })),
                    child: SizedBox(width: wheelSize, height: wheelSize,
                      child: CustomPaint(painter: _ColorWheelPainter(hue: hue, saturation: saturation))),
                  ),
                  const SizedBox(height: 12),
                  gradientSlider(hue, 0, 360, const [
                    Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
                    Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF),
                    Color(0xFFFF0000),
                  ], (v) => refresh(() { hue=v; syncHex(draft()); })),
                  gradientSlider(brightness, 0, 1,
                    [Colors.black, HSVColor.fromAHSV(1, hue, saturation, 1).toColor()],
                    (v) => refresh(() { brightness=v; syncHex(draft()); })),
                  gradientSlider(opacity, 0, 1,
                    [current.withValues(alpha: 0), current.withValues(alpha: 1)],
                    (v) => refresh(() { opacity=v; syncHex(draft()); }),
                    checkerboard: true),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('CANCEL', style: TextStyle(color: Color(0xFF008577)))),
                    const SizedBox(width: 18),
                    TextButton(onPressed: () => Navigator.of(dialogContext).pop(draft()),
                      child: const Text('OK', style: TextStyle(color: Color(0xFF008577), fontWeight: FontWeight.w700))),
                  ]),
                ]),
              ),
            ),
          );
        });
      },
    ).then((picked) {
      if (picked == null) return;
      if (startWithGradient && onGradient != null) {
        onGradient([picked, _colorStudioEnd]);
      } else {
        onColor(picked);
      }
    });
  }

  void _updateColorWheel(Offset point, Size size, void Function(double, double) update) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = point - center;
    final radius = size.width / 2;
    final angle = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
    update(angle, (delta.distance / radius).clamp(0.0, 1.0).toDouble());
  }

  Widget _buildInlineColorStudio() {
    final palette = <Color>[
      ...List<Color>.generate(48, (i) {
        final row = i ~/ 8;
        final col = i % 8;
        return HSVColor.fromAHSV(
          1,
          (col * 43.0 + row * 17.0) % 360,
          (.48 + row * .075).clamp(.0, 1.0),
          (.48 + col * .065).clamp(.0, 1.0),
        ).toColor();
      }),
      const Color(0xFF000000),
    ];
    const gradientPresets = <List<Color>>[
      [Color(0xFF00E5FF), Color(0xFFB000FF)],
      [Color(0xFFFF4D9D), Color(0xFFFFD166)],
      [Color(0xFF00F5A0), Color(0xFFE34B55)],
      [Color(0xFF7B2FF7), Color(0xFFF107A3)],
      [Color(0xFFFC466B), Color(0xFF3F5EFB)],
      [Color(0xFFB8F2E6), Color(0xFFFFC6FF)],
      [Color(0xFFFF6B35), Color(0xFF2EC4B6)],
      [Color(0xFF3A0CA3), Color(0xFF4CC9F0)],
      [Color(0xFF000000), Color(0xFFFFFFFF)],
      [Color(0xFF000000), Color(0xFFB313F3)],
      [Color(0x00000000), Color(0xFF000000)],
    ];

    Color getActiveStop() => _colorStudioActiveStop == 0
        ? _colorStudioStart : _colorStudioEnd;

    void applyColor(Color color) {
      final hsv = HSVColor.fromColor(color);
      setState(() {
        _colorStudioColor = color;
        _colorStudioHue = hsv.hue;
        _colorStudioSaturation = hsv.saturation;
        _colorStudioBrightness = hsv.value;
        _colorStudioOpacity = color.opacity;
      });
      _inlineColorChanged?.call(color);
    }

    void applyGradient(List<Color> colors) {
      if (_inlineGradientChanged == null || colors.length < 2) return;
      setState(() {
        _colorStudioStart = colors[0];
        _colorStudioEnd = colors[1];
        _colorStudioActiveStop = 0;
        _colorStudioOpacity = colors[0].opacity;
      });
      _inlineGradientChanged?.call(List<Color>.from(colors));
    }

    void applyStopColor(Color color) {
      // The wheel picker already returns the chosen colour with its selected
      // alpha. Do not replace that alpha with the previous slider value here:
      // doing so made transparent gradient stops look correct in the picker
      // but remain opaque on the canvas after pressing OK.
      final adjusted = color;
      final start = _colorStudioActiveStop == 0 ? adjusted : _colorStudioStart;
      final end = _colorStudioActiveStop == 1 ? adjusted : _colorStudioEnd;
      setState(() {
        if (_colorStudioActiveStop == 0) {
          _colorStudioStart = adjusted;
        } else {
          _colorStudioEnd = adjusted;
        }
        final hsv = HSVColor.fromColor(adjusted);
        _colorStudioHue = hsv.hue;
        _colorStudioSaturation = hsv.saturation;
        _colorStudioBrightness = hsv.value;
        _colorStudioOpacity = adjusted.opacity;
      });
      _inlineGradientChanged?.call([start, end]);
    }

    void updateOpacity(double value) {
      final opacity = value.clamp(0.0, 1.0).toDouble();
      setState(() {
        _colorStudioOpacity = opacity;
        if (_colorStudioTab == 0) {
          _colorStudioColor = _colorStudioColor.withValues(alpha: opacity);
        } else {
          // Gradient opacity is a shared control: moving it to either end
          // updates BOTH stops so the gradient can become fully solid again.
          _colorStudioStart = _colorStudioStart.withValues(alpha: opacity);
          _colorStudioEnd = _colorStudioEnd.withValues(alpha: opacity);
        }
      });
      if (_colorStudioTab == 0) {
        _inlineColorChanged?.call(_colorStudioColor);
      } else {
        _inlineGradientChanged?.call([
          _colorStudioStart,
          _colorStudioEnd,
        ]);
      }
    }

    void updateTheory({double? hue, double? saturation, double? brightness}) {
      setState(() {
        if (hue != null) _colorStudioHue = hue;
        if (saturation != null) _colorStudioSaturation = saturation;
        if (brightness != null) _colorStudioBrightness = brightness;
        final adjusted = HSVColor.fromAHSV(
          _colorStudioOpacity,
          _colorStudioHue,
          _colorStudioSaturation,
          _colorStudioBrightness,
        ).toColor();
        if (_colorStudioTab == 0) {
          _colorStudioColor = adjusted;
        } else if (_colorStudioActiveStop == 0) {
          _colorStudioStart = adjusted;
        } else {
          _colorStudioEnd = adjusted;
        }
      });
      if (_colorStudioTab == 0) {
        _inlineColorChanged?.call(_colorStudioColor);
      } else {
        _inlineGradientChanged?.call([_colorStudioStart, _colorStudioEnd]);
      }
    }

    Widget swatch(Color color, VoidCallback onTap, {bool selected = false}) =>
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 25,
            height: 25,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? studioAccent : Colors.white38,
                width: selected ? 2.5 : 1,
              ),
            ),
          ),
        );

    Widget theorySlider(
      String label,
      double value,
      double min,
      double max,
      ValueChanged<double> onChanged,
    ) => SizedBox(
      height: 25,
      child: Row(
        children: [
          SizedBox(
            width: 43,
            child: Text(label, style: const TextStyle(color: studioMuted, fontSize: 9)),
          ),
          Expanded(
            child: Slider(
              min: min,
              max: max,
              value: value.clamp(min, max).toDouble(),
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              value.round().toString(),
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white, fontSize: 9),
            ),
          ),
        ],
      ),
    );

    final title = _colorStudioForBackground ? 'BACKGROUND COLOR' : 'OBJECT COLOR';
    return Container(
      height: _colorTheoryOpen ? 232 : 158,
      color: studioPanel,
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 6),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 22,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: studioBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 28, height: 24),
                  tooltip: 'Close color studio',
                  onPressed: () => setState(() {
                    inlineEditor = _colorStudioReturnEditor;
                    _colorStudioReturnEditor = null;
                    _inlineColorChanged = null;
                    _inlineGradientChanged = null;
                    _colorTheoryOpen = false;
                  }),
                  icon: const Icon(Icons.close, size: 17, color: studioMuted),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 31,
            child: Row(
              children: [
                Expanded(
                  child: _colorModeButton(
                    'COLOR',
                    _colorStudioTab == 0,
                    () => setState(() => _colorStudioTab = 0),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _colorModeButton(
                    'GRADIENT',
                    _colorStudioTab == 1,
                    _inlineGradientChanged == null
                        ? () => toast('Gradient is not available for this object.')
                        : () => setState(() => _colorStudioTab = 1),
                  ),
                ),
                const SizedBox(width: 5),
                SizedBox(
                  width: 31,
                  height: 31,
                  child: IconButton(
                    tooltip: 'Open Color Theory',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    onPressed: () => _showWheelColorPicker(
                      initialColor: _colorStudioTab == 0 ? _colorStudioColor : getActiveStop(),
                      onColor: _colorStudioTab == 0 ? applyColor : applyStopColor,
                      onGradient: applyGradient,
                    ),
                    icon: const Icon(Icons.add_circle_outline, color: studioAccent, size: 23),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 34,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _colorStudioTab == 0
                    ? [
                        for (final color in palette)
                          swatch(
                            color,
                            () => applyColor(color),
                            selected: color.value == _colorStudioColor.value,
                          ),
                      ]
                    : [
                        for (final colors in gradientPresets)
                          GestureDetector(
                            onTap: () => applyGradient(colors),
                            child: Container(
                              width: 62,
                              height: 27,
                              margin: const EdgeInsets.only(right: 7),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: colors),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: studioBorder),
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        for (final color in palette)
                          swatch(
                            color,
                            () => applyStopColor(color),
                            selected: color.value == getActiveStop().value,
                          ),
                      ],
              ),
            ),
          ),
          if (_colorStudioTab == 1 && _inlineGradientChanged != null)
            SizedBox(
              height: 25,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _colorStudioActiveStop = 0;
                        final hsv = HSVColor.fromColor(_colorStudioStart);
                        _colorStudioHue = hsv.hue;
                        _colorStudioSaturation = hsv.saturation;
                        _colorStudioBrightness = hsv.value;
                        _colorStudioOpacity = _colorStudioStart.opacity;
                      }),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: _colorStudioActiveStop == 0 ? studioAccent : studioBorder),
                      ),
                      child: const Text('START STOP', style: TextStyle(fontSize: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _colorStudioActiveStop = 1;
                        final hsv = HSVColor.fromColor(_colorStudioEnd);
                        _colorStudioHue = hsv.hue;
                        _colorStudioSaturation = hsv.saturation;
                        _colorStudioBrightness = hsv.value;
                        _colorStudioOpacity = _colorStudioEnd.opacity;
                      }),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: _colorStudioActiveStop == 1 ? studioAccent : studioBorder),
                      ),
                      child: const Text('END STOP', style: TextStyle(fontSize: 8)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 26,
                    height: 20,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [_colorStudioStart, _colorStudioEnd]),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: 25,
            child: Row(
              children: [
                const SizedBox(
                  width: 61,
                  child: Text('OPACITY', style: TextStyle(color: studioMuted, fontSize: 9, letterSpacing: .5)),
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 1,
                    value: _colorStudioOpacity.clamp(0.0, 1.0).toDouble(),
                    onChanged: updateOpacity,
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text(
                    (_colorStudioOpacity * 100).round().toString() + '%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
          if (_colorTheoryOpen) ...[
            theorySlider('HUE', _colorStudioHue, 0, 360, (value) => updateTheory(hue: value)),
            theorySlider('SAT', _colorStudioSaturation * 100, 0, 100,
                (value) => updateTheory(saturation: value / 100)),
            theorySlider('LIGHT', _colorStudioBrightness * 100, 0, 100,
                (value) => updateTheory(brightness: value / 100)),
          ],
        ],
      ),
    );
  }


  Widget _colorModeButton(String label, bool selected, VoidCallback tap) => InkWell(
    onTap: tap, borderRadius: BorderRadius.circular(10),
    child: Container(height: 38, alignment: Alignment.center,
      decoration: BoxDecoration(color: selected ? studioBlue.withValues(alpha: .2) : studioSurface,
        borderRadius: BorderRadius.circular(10), border: Border.all(color: selected ? studioBlue : studioBorder)),
      child: Text(label, style: TextStyle(color: selected ? Colors.white : studioMuted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .8))),
  );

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
      Color(0xFF111113), Color(0xFFB313F3), Color(0xFFED21D3),
      Color(0xFFF4F1EA), Color(0xFF100B26), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF302044), Color(0xFFC8BDD8), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF100B26),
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
      backgroundColor: const Color(0xFF100B26),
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
      backgroundColor: const Color(0xFF100B26),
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

  // Kept as a reusable legacy layer presentation; editor now uses the dock.
  // ignore: unused_element
  Widget _buildFloatingLayersPanel() => Positioned(
    top: 10, right: 10,
    child: Material(
      color: const Color(0xF21B1E25), elevation: 14,
      borderRadius: BorderRadius.circular(14), clipBehavior: Clip.antiAlias,
      child: SizedBox(width: 224, child: Column(mainAxisSize: MainAxisSize.min, children: [
        fw.Padding(padding: const EdgeInsets.fromLTRB(12, 7, 6, 7), child: Row(children: [
          const Icon(Icons.layers_rounded, color: studioAccent, size: 17),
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
    setState(() {
      layers.clear();
      selectedId = -1;
      selectedIds.clear();
      groupedIds.clear();
      nextId = 1;
      projectTitle = 'Untitled design';
      showContextToolbar = false;
      inlineEditor = null;
    });
  }

  void _openDesignDna() {
    final snapshots = _creativeSnapshots();
    final report = const DesignDnaAnalyzer().analyze(
      objects: snapshots,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      backgroundArgb: canvasBackgroundColors.isEmpty
          ? 0xFFFFFFFF
          : canvasBackgroundColors.first.value,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191719),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .82,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.auto_awesome, color: studioBlue),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('DESIGN DNA',
                    style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1))),
                  IconButton(onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close)),
                ]),
                Text('Composition analysis • ${report.visibleObjectCount} visible objects',
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 14),
                Row(children: [
                  Container(width: 72, height: 72,
                    decoration: BoxDecoration(
                      border: Border.all(color: studioBlue, width: 2),
                      shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('${report.overallScore}',
                      style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 14),
                  const Expanded(child: Text(
                    'Design quality indicators are based on measurable layout checks. This score is not a measure of creativity or artistic talent.',
                    style: TextStyle(color: Colors.white70, fontSize: 12))),
                ]),
                const SizedBox(height: 16),
                const Text('CATEGORY SCORES',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                ...report.categoryScores.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(children: [
                    SizedBox(width: 104, child: Text(entry.key.name.toUpperCase(),
                      style: const TextStyle(fontSize: 10, color: Colors.white70))),
                    Expanded(child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: entry.value / 100,
                        minHeight: 6, backgroundColor: Colors.white12,
                        color: entry.value >= 80 ? studioBlue : const Color(0xFFD58B45)))),
                    SizedBox(width: 34, child: Text('${entry.value}',
                      textAlign: TextAlign.end, style: const TextStyle(fontSize: 11))),
                  ]),
                )),
                const SizedBox(height: 8),
                Text('FINDINGS (${report.issues.length})',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 8),
                Expanded(child: report.issues.isEmpty
                  ? const Center(child: Text('No measurable issues found in the current checks.',
                      style: TextStyle(color: Colors.white60)))
                  : ListView.separated(
                      itemCount: report.issues.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                      itemBuilder: (context, index) {
                        final issue = report.issues[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.insights, color: studioBlue),
                          title: Text(issue.title, style: const TextStyle(fontSize: 13)),
                          subtitle: Text('${issue.explanation}\\nSuggested: ${issue.recommendation}',
                            style: const TextStyle(fontSize: 11, color: Colors.white60)),
                        );
                      },
                    )),
                const Text('Local deterministic analysis • no external AI service used',
                  style: TextStyle(fontSize: 10, color: Colors.white38)),
              ],
            ),
          ),
        ),
      ),
    );
  }


  List<CreativeObjectSnapshot> _creativeSnapshots() {
    return layers.map((layer) {
      final isText = layer.kind == LayerKind.text;
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final painter = TextPainter(
        text: TextSpan(text: displayText, style: TextStyle(
          fontSize: layer.fontSize, fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
          fontFamily: layer.fontFamily, letterSpacing: layer.letterSpacing)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: canvasWidth.toDouble());
      final width = isText
          ? ((painter.width + 10 + (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0)) * layer.scale * layer.widthScale / canvasWidth).clamp(.015, 1.0).toDouble()
          : ((layer.kind == LayerKind.shape ? 112.0 : layer.kind == LayerKind.image ? 160.0 : 180.0) * layer.scale * layer.widthScale / canvasWidth).clamp(.015, 1.0).toDouble();
      final height = isText
          ? ((painter.height + 10 + (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0)) * layer.scale / canvasHeight).clamp(.015, 1.0).toDouble()
          : ((layer.kind == LayerKind.shape ? 112.0 : layer.kind == LayerKind.image ? 160.0 : 180.0) * layer.scale / canvasHeight).clamp(.015, 1.0).toDouble();
      return CreativeObjectSnapshot(
        id: layer.id, name: layer.name, kind: layer.kind.name,
        left: isText ? layer.x - width / 2 : layer.x,
        top: isText ? layer.y - height / 2 : layer.y,
        width: width, height: height, colorArgb: layer.color.value,
        text: layer.text, fontSize: layer.fontSize,
        visible: layer.visible, locked: layer.locked,
      );
    }).toList(growable: false);
  }

  void _openDesignEcho() {
    final variants = const DesignEchoEngine().generate(_creativeSnapshots());
    if (variants.isEmpty) { toast('Add visible objects before generating composition alternatives.'); return; }
    var active = 0;
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.auto_awesome_mosaic, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('DESIGN ECHO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              const Text('Explore editable composition alternatives. Your current artwork stays untouched until Apply.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              Expanded(child: ListView(children: [
                for (var i = 0; i < variants.length; i++)
                  Card(color: active == i ? studioSurface : const Color(0xFF202024),
                    child: ListTile(
                      leading: Icon(active == i ? Icons.radio_button_checked : Icons.radio_button_off, color: studioBlue),
                      title: Text(variants[i].name),
                      subtitle: Text(variants[i].description, style: const TextStyle(fontSize: 11, color: Colors.white60)),
                      onTap: () => setSheetState(() => active = i),
                    )),
              ])),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () {
                  final chosen = variants[active];
                  _recordHistory();
                  setState(() {
                    for (final object in chosen.objects) {
                      final matches = layers.where((layer) => layer.id == object.id).toList();
                      if (matches.isEmpty) continue;
                      final target = matches.first;
                      if (target.locked) continue;
                      target.x = target.kind == LayerKind.text ? object.left + object.width / 2 : object.left;
                      target.y = target.kind == LayerKind.text ? object.top + object.height / 2 : object.top;
                    }
                  });
                  Navigator.pop(sheetContext);
                  toast('Design Echo composition applied. Use Undo to restore the previous layout.');
                },
                icon: const Icon(Icons.check), label: const Text('Apply editable composition'),
              )),
            ],
          )),
        )),
      ),
    );
  }

  void _openVoidArchitect() {
    final report = const VoidArchitectEngine().analyze(_creativeSnapshots());
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .68,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.crop_free, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('VOID ARCHITECT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              Text('Approximate occupied bounding-box area: ' + (report.occupiedRatio * 100).toStringAsFixed(1) + '%',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              const Text('LARGEST CLEAR REGIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 8),
              Expanded(child: report.regions.isEmpty
                ? const Center(child: Text('No clear region large enough was found.'))
                : ListView.separated(itemCount: report.regions.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                    itemBuilder: (_, i) {
                      final r = report.regions[i];
                      return ListTile(
                        leading: const Icon(Icons.space_dashboard_outlined, color: studioBlue),
                        title: Text('Clear zone ' + (i + 1).toString()),
                        subtitle: Text('Left ' + (r.left * 100).toStringAsFixed(0) + '% · Top ' +
                          (r.top * 100).toStringAsFixed(0) + '% · ' + (r.width * 100).toStringAsFixed(0) +
                          '% × ' + (r.height * 100).toStringAsFixed(0) + '% of artboard'),
                        trailing: Text((r.area * 100).toStringAsFixed(1) + '%', style: const TextStyle(color: studioBlue)),
                      );
                    })),
              const Text('Clear zones are geometric estimates from object bounds, not pixel-level segmentation.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openObjectDna() {
    final objects = _creativeSnapshots();
    final report = const ObjectDnaEngine().analyze(objects);
    final names = {for (final o in objects) o.id: o.name};
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .7,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.hub_outlined, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('OBJECT DNA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              Text(report.relationships.length.toString() + ' relationships · ' +
                report.isolatedObjectIds.length.toString() + ' isolated objects',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 10),
              Expanded(child: ListView(children: [
                for (final relation in report.relationships)
                  ListTile(
                    dense: true, leading: const Icon(Icons.link, color: studioBlue),
                    title: Text((names[relation.firstId] ?? 'Object') + ' ↔ ' + (names[relation.secondId] ?? 'Object')),
                    subtitle: Text(relation.type),
                    trailing: Text((relation.strength * 100).round().toString() + '%'),
                    onTap: () {
                      selectLayer(relation.firstId);
                      setState(() => selectedIds..clear()..addAll([relation.firstId, relation.secondId]));
                    },
                  ),
                if (report.isolatedObjectIds.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.circle_outlined, color: Colors.white54),
                    title: const Text('Unconnected objects'),
                    subtitle: Text(report.isolatedObjectIds.map((id) => names[id] ?? 'Object').join(', ')),
                  ),
                if (report.relationships.isEmpty && report.isolatedObjectIds.isEmpty)
                  const ListTile(title: Text('No visible objects to relate.')),
              ])),
              const Text('Relationships are inferred from overlap, shared axes and normalized proximity.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openFocusPath() {
    final report = const FocusPathEngine().analyze(
      _creativeSnapshots(),
      backgroundArgb: canvasBackgroundColors.isEmpty ? 0xFFFFFFFF : canvasBackgroundColors.first.value,
    );
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => SafeArea(
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .68,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.route, color: studioBlue),
                const SizedBox(width: 10),
                const Expanded(child: Text('FOCUS PATH', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
              ]),
              const Text('Estimated visual attention order, from strongest to weakest.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              Expanded(child: report.targets.isEmpty
                ? const Center(child: Text('Add visible objects to analyze visual attention.'))
                : ListView.separated(itemCount: report.targets.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                    itemBuilder: (_, i) {
                      final item = report.targets[i];
                      return ListTile(
                        leading: CircleAvatar(radius: 15, backgroundColor: studioSurface,
                          child: Text((i + 1).toString(), style: const TextStyle(color: studioBlue, fontSize: 12))),
                        title: Text(item.name),
                        subtitle: Text(item.reason + ' · center ' +
                          (item.centerX * 100).round().toString() + '%, ' +
                          (item.centerY * 100).round().toString() + '%'),
                        trailing: Text((item.score * 100).round().toString() + '%'),
                        onTap: () { selectLayer(item.objectId); Navigator.pop(sheetContext); },
                      );
                    })),
              const Text('Attention is a heuristic based on area, position, contrast and text signal; it is not eye-tracking data.',
                style: TextStyle(fontSize: 10, color: Colors.white38)),
            ],
          )),
        ),
      ));
  }

  void _openFormulaZero() {
    final shapeCount = layers.where((layer) => selectedIds.contains(layer.id) && layer.kind == LayerKind.shape).length;
    showModalBottomSheet<void>(context: context, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.polyline, color: studioBlue),
              const SizedBox(width: 10),
              const Expanded(child: Text('FORMULA ZERO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
            ]),
            Text(shapeCount.toString() + ' selected shape objects · Boolean operations create a new editable Bezier layer.',
              style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 12),
            for (final entry in <MapEntry<String, ui.PathOperation>>[
              MapEntry('Union', ui.PathOperation.union),
              MapEntry('Intersect', ui.PathOperation.intersect),
              MapEntry('Subtract', ui.PathOperation.difference),
              MapEntry('Exclusive OR', ui.PathOperation.xor),
            ])
              ListTile(
                dense: true, leading: const Icon(Icons.merge_type, color: studioBlue),
                title: Text(entry.key),
                onTap: () { Navigator.pop(sheetContext); _applyFormulaZero(entry.value, entry.key); },
              ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.gesture, color: studioBlue),
              title: const Text('Draw gesture → Bezier geometry'),
              subtitle: const Text('Sketch a path with your finger, then simplify and create editable nodes.'),
              onTap: () { Navigator.pop(sheetContext); _openGestureGeometry(); },
            ),
          ]),
      )));
  }

  ui.Path _formulaShapePath(DesignLayer layer) {
    final width = 112 * layer.scale * layer.widthScale / canvasWidth;
    final height = 112 * layer.scale / canvasHeight;
    final rect = Rect.fromLTWH(layer.x, layer.y, width, height);

    ui.Path rotated(ui.Path source) {
      if (layer.rotation == 0) return source;
      final cosine = math.cos(layer.rotation);
      final sine = math.sin(layer.rotation);
      final center = rect.center;
      final translateX = center.dx - cosine * center.dx + sine * center.dy;
      final translateY = center.dy - sine * center.dx - cosine * center.dy;
      return source.transform(Float64List.fromList([
        cosine, sine, 0, 0,
        -sine, cosine, 0, 0,
        0, 0, 1, 0,
        translateX, translateY, 0, 1,
      ]));
    }

    final path = ui.Path();
    if (layer.shapeType == 'Circle') {
      path.addOval(Rect.fromCenter(
        center: rect.center,
        width: 112 * layer.scale * .92 * layer.widthScale / canvasWidth,
        height: 112 * layer.scale * .92 / canvasHeight,
      ));
      return rotated(path);
    }
    if (layer.shapeType == 'Triangle' || layer.shapeType == 'Star' || layer.shapeType == 'Polygon') {
      final count = layer.shapeType == 'Triangle' ? 3 : layer.shapeType == 'Star' ? 10 : 6;
      final radiusX = 112 * layer.scale * .46 * layer.widthScale / canvasWidth;
      final radiusY = 112 * layer.scale * .46 / canvasHeight;
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / count;
        final inner = layer.shapeType == 'Star' && i.isOdd;
        final factor = inner ? .21 / .46 : 1.0;
        final point = Offset(
          rect.center.dx + radiusX * factor * math.cos(angle),
          rect.center.dy + radiusY * factor * math.sin(angle),
        );
        if (i == 0) { path.moveTo(point.dx, point.dy); }
        else { path.lineTo(point.dx, point.dy); }
      }
      path.close();
      return rotated(path);
    }
    path.addRect(rect);
    return rotated(path);
  }

  void _applyFormulaZero(ui.PathOperation operation, String label) {
    final selectedShapes = layers.where((layer) =>
      selectedIds.contains(layer.id) && layer.kind == LayerKind.shape && layer.visible).toList();
    if (selectedShapes.length < 2) {
      toast('Select at least two visible shape layers for a Boolean operation.');
      return;
    }
    var combined = _formulaShapePath(selectedShapes.first);
    try {
      for (final layer in selectedShapes.skip(1)) {
        combined = ui.Path.combine(operation, combined, _formulaShapePath(layer));
      }
      final bounds = combined.getBounds();
      if (bounds.isEmpty || bounds.width <= 0 || bounds.height <= 0) {
        toast('That Boolean operation produced an empty shape.');
        return;
      }
      final contours = <List<Offset>>[];
      for (final metric in combined.computeMetrics(forceClosed: true)) {
        final count = math.max(12, math.min(120, (metric.length / .004).round()));
        final contour = <Offset>[];
        for (var i = 0; i < count; i++) {
          final tangent = metric.getTangentForOffset(metric.length * i / count);
          if (tangent != null) {
            contour.add(Offset(
              ((tangent.position.dx - bounds.left) / bounds.width).clamp(0.0, 1.0).toDouble(),
              ((tangent.position.dy - bounds.top) / bounds.height).clamp(0.0, 1.0).toDouble(),
            ));
          }
        }
        if (contour.length >= 3) contours.add(contour);
      }
      if (contours.isEmpty) { toast('The Boolean result could not be converted into editable contours.'); return; }
      _recordHistory();
      setState(() {
        final scaleX = bounds.width * canvasWidth / 180;
        final scaleY = bounds.height * canvasHeight / 180;
        final scale = math.max(scaleX, scaleY).clamp(.05, 8.0).toDouble();
        final result = DesignLayer(nextId++, 'Formula Zero ' + label, LayerKind.bezier,
          x: bounds.left, y: bounds.top, color: selectedShapes.first.color);
        result.bezierPoints = contours.first;
        result.bezierSubpaths = contours.skip(1).toList();
        result.bezierClosed = true;
        result.bezierShowNodes = false;
        result.bezierAutoRefine = false;
        result.bezierStrokeWidth = 0;
        result.scale = scale;
        result.widthScale = scaleX / scale;
        layers.insert(0, result);
        selectedId = result.id;
        selectedIds..clear()..add(result.id);
      });
      toast('Formula Zero ' + label + ' created as an editable Bezier layer.');
    } catch (error) {
      toast('Boolean operation failed: ' + error.toString());
    }
  }

  void _openGestureGeometry() {
    var points = <Offset>[];
    final drawingKey = GlobalKey();
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: studioPanel, builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(child: Padding(
          padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('GESTURE TO GEOMETRY', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 8),
              const Text('Draw a continuous path. Formula Zero simplifies the points while preserving the outline.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 12),
              GestureDetector(
                onPanStart: (details) {
                  final box = drawingKey.currentContext!.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  setSheetState(() => points = [Offset(
                    (local.dx / box.size.width).clamp(0.0, 1.0).toDouble(),
                    (local.dy / box.size.height).clamp(0.0, 1.0).toDouble())]);
                },
                onPanUpdate: (details) {
                  final box = drawingKey.currentContext!.findRenderObject() as RenderBox;
                  final local = box.globalToLocal(details.globalPosition);
                  setSheetState(() => points.add(Offset(
                    (local.dx / box.size.width).clamp(0.0, 1.0).toDouble(),
                    (local.dy / box.size.height).clamp(0.0, 1.0).toDouble())));
                },
                child: Container(key: drawingKey, height: 210, width: double.infinity,
                  decoration: BoxDecoration(color: const Color(0xFF101012),
                    border: Border.all(color: studioBorder), borderRadius: BorderRadius.circular(12)),
                  child: CustomPaint(painter: _BezierPainter(
                    points: points, subpaths: const [], nodes: const [], color: studioBlue,
                    closed: false, autoRefine: true, showNodes: false, strokeWidth: 3, edgeSmooth: 0)),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => setSheetState(() => points.clear()), child: const Text('Clear'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: points.length < 2 ? null : () {
                  final simplified = const FormulaZeroEngine().simplifyGesture(
                    points.map((p) => OffsetPoint(p.dx, p.dy)).toList(),
                  );
                  _recordHistory();
                  setState(() {
                    final layer = DesignLayer(nextId++, 'Gesture path', LayerKind.bezier,
                      x: .03, y: .1, color: studioBlue);
                    layer.widthScale = ((MediaQuery.sizeOf(context).width - 32) / 210).clamp(.7, 2.5).toDouble();
                    layer.bezierPoints = simplified.map((p) => Offset(p.x, p.y)).toList();
                    layer.bezierClosed = false;
                    layer.bezierShowNodes = true;
                    layer.bezierAutoRefine = true;
                    layers.insert(0, layer);
                    selectedId = layer.id;
                    selectedIds..clear()..add(layer.id);
                  });
                  Navigator.pop(sheetContext);
                  toast('Gesture converted into an editable Bezier path.');
                }, child: const Text('Create Bezier'))),
              ]),
            ],
          )),
        )),
      );
  }


  void _openMaterialMind() {
    final layer = selected;
    if (layer == null) { toast('Select a text, shape or image first.'); return; }
    final presets = <String, List<Color>>{
      'Polished gold': [const Color(0xFFFFE7A3), const Color(0xFF9A6414)],
      'Chrome': [const Color(0xFFF4F7FA), const Color(0xFF59636F)],
      'Copper': [const Color(0xFFFFC49A), const Color(0xFF7C351C)],
      'Obsidian': [const Color(0xFF59616D), const Color(0xFF090B10)],
      'Marble': [const Color(0xFFEDEBE6), const Color(0xFF8F969D)],
      'Emerald glass': [const Color(0xFFB8F4DB), const Color(0xFF176B58)],
      'Midnight velvet': [const Color(0xFF67506F), const Color(0xFF17121D)],
      'Warm wood': [const Color(0xFFC88A4B), const Color(0xFF59351F)],
    };
    var chosen = 'Polished gold';
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .76,
          child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.texture, color: studioBlue),
              const SizedBox(width: 10),
              const Expanded(child: Text('MATERIAL MIND', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
            ]),
            Text('Apply an editable 2D material treatment to “${layer.name}”. Geometry is preserved.',
              style: const TextStyle(color: Colors.white60, fontSize: 11)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final entry in presets.entries)
                SizedBox(width: 145, child: InkWell(
                  onTap: () => setSheetState(() => chosen = entry.key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: chosen == entry.key ? studioBlue : Colors.white12, width: chosen == entry.key ? 2 : 1),
                      gradient: LinearGradient(colors: entry.value)),
                    child: Text(entry.key, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
                  ),
                )),
            ]),
            const SizedBox(height: 14),
            const Text('The preset uses editable fill, outline and shadow properties. It is a 2D treatment, not a physically based 3D shader or reconstructed texture.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: () {
                final colors = presets[chosen]!;
                _recordHistory();
                _updateToolPanel(() {
                  if (layer.kind == LayerKind.image) {
                    layer.brightness = chosen == 'Chrome' ? .12 : chosen == 'Obsidian' ? -.08 : .04;
                    layer.contrast = chosen == 'Marble' ? .18 : .28;
                    layer.saturation = chosen == 'Chrome' || chosen == 'Obsidian' ? -.65 : .12;
                  } else {
                    layer.gradientEnabled = true;
                    layer.gradientStart = colors.first;
                    layer.gradientEnd = colors.last;
                    layer.color = colors.first;
                    layer.outlineWidth = chosen == 'Chrome' || chosen == 'Polished gold' ? 1.4 : .7;
                    layer.outlineColor = colors.last;
                    layer.outlineOpacity = .82;
                    layer.shadowEnabled = true;
                    layer.shadowColor = colors.last;
                    layer.shadowBlur = chosen == 'Emerald glass' ? 12 : 7;
                    layer.shadowOpacity = .42;
                  }
                });
                Navigator.pop(sheetContext);
                toast('$chosen treatment applied. Use Undo to restore the previous appearance.');
              },
              icon: const Icon(Icons.check), label: const Text('Apply material treatment'))),
          ],
        )))),
      ),
    );
  }

  void _openDesignShield() {
    final snapshots = _creativeSnapshots().where((o) => o.visible).toList();
    final report = const DesignDnaAnalyzer().analyze(
      objects: snapshots, canvasWidth: canvasWidth, canvasHeight: canvasHeight,
      backgroundArgb: canvasBackgroundColors.isEmpty ? 0xFFFFFFFF : canvasBackgroundColors.first.value);
    final exportWarnings = <String>[];
    if (canvasWidth <= 0 || canvasHeight <= 0) exportWarnings.add('Canvas dimensions are invalid.');
    if (canvasBackgroundImageData != null && canvasBackgroundImageData!.isEmpty) exportWarnings.add('Background image data is empty.');
    for (final layer in layers.where((l) => l.visible && l.kind == LayerKind.image)) {
      if (layer.imageData == null || layer.imageData!.isEmpty) exportWarnings.add('${layer.name}: image data is missing.');
    }
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .8,
        child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.verified_user_outlined, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('DESIGN SHIELD', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          Text('Design health: ${report.overallScore}/100 · ${report.issues.length + exportWarnings.length} review items',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          const Text('Scan results are advisory. Nothing is changed automatically.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 10),
          Expanded(child: ListView(children: [
            for (final issue in report.issues)
              ListTile(dense: true, leading: Icon(issue.severity >= 4 ? Icons.warning_amber : Icons.info_outline,
                color: issue.severity >= 4 ? Colors.orangeAccent : studioBlue),
                title: Text(issue.title, style: const TextStyle(fontSize: 12)),
                subtitle: Text('${issue.explanation}\nSuggested: ${issue.recommendation}',
                  style: const TextStyle(fontSize: 10, color: Colors.white60)),
                onTap: issue.objectId == null ? null : () { selectLayer(issue.objectId!); Navigator.pop(sheetContext); }),
            for (final warning in exportWarnings)
              ListTile(dense: true, leading: const Icon(Icons.error_outline, color: Colors.orangeAccent),
                title: Text(warning, style: const TextStyle(fontSize: 11))),
            if (report.issues.isEmpty && exportWarnings.isEmpty)
              const ListTile(leading: Icon(Icons.check_circle_outline, color: Colors.greenAccent),
                title: Text('No measurable issues found in this scan.'),
                subtitle: Text('Visual judgement and device-specific export checks are still required.')),
          ])),
        ])))));
  }

  void _openLayoutTimeMachine() {
    final nameController = TextEditingController();
    var query = '';
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .8,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.history, color: studioBlue), const SizedBox(width: 10),
              const Expanded(child: Text('LAYOUT TIME MACHINE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
            const Text('Create named in-session checkpoints. Restoring adds the current state to Undo first.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 10),
            TextField(controller: nameController, style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: const InputDecoration(labelText: 'Checkpoint name', hintText: 'e.g. First Revision')),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) { toast('Enter a checkpoint name.'); return; }
                setState(() => _designCheckpoints.add(_NamedDesignCheckpoint(
                  name: name, createdAt: DateTime.now(), snapshot: _captureEditorState())));
                nameController.clear();
                setSheetState(() {});
              }, icon: const Icon(Icons.bookmark_add), label: const Text('Save checkpoint'))),
            TextField(style: const TextStyle(color: Colors.white, fontSize: 12),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search checkpoints'),
              onChanged: (v) => setSheetState(() => query = v.toLowerCase())),
            const SizedBox(height: 8),
            Expanded(child: ListView(children: [
              for (var i = _designCheckpoints.length - 1; i >= 0; i--)
                if (_designCheckpoints[i].name.toLowerCase().contains(query))
                  Card(color: const Color(0xFF242229), child: ListTile(
                    leading: const Icon(Icons.history_toggle_off, color: studioBlue),
                    title: Text(_designCheckpoints[i].name, style: const TextStyle(fontSize: 12)),
                    subtitle: Text('${_designCheckpoints[i].createdAt.toLocal()} · ${_designCheckpoints[i].snapshot.layers.length} layers',
                      style: const TextStyle(fontSize: 9, color: Colors.white54)),
                    trailing: IconButton(tooltip: 'Restore checkpoint', icon: const Icon(Icons.restore),
                      onPressed: () {
                        _recordHistory();
                        setState(() => _applyEditorState(_designCheckpoints[i].snapshot));
                        Navigator.pop(sheetContext);
                        toast('Checkpoint restored. Your previous state is available through Undo.');
                      }),
                  )),
            ])),
          ]))),
        )),
      );
  }

  void _openScaleIntelligence() {
    final presets = <String, (int, int)>{
      'Square post': (1080, 1080), 'Portrait post': (1080, 1350),
      'Story / Reel': (1080, 1920), 'Landscape banner': (1920, 1080),
      'Presentation': (1920, 1080), 'A4 portrait': (2480, 3508),
    };
    var chosen = 'Portrait post';
    var previewWidth = presets[chosen]!.$1;
    var previewHeight = presets[chosen]!.$2;
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.aspect_ratio, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('SCALE INTELLIGENCE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          const Text('Preview a new artboard format. Existing object proportions and normalized positions are retained.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 12),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final entry in presets.entries)
              ChoiceChip(label: Text(entry.key), selected: chosen == entry.key,
                onSelected: (_) => setSheetState(() { chosen = entry.key; previewWidth = entry.value.$1; previewHeight = entry.value.$2; })),
          ]),
          const SizedBox(height: 10),
          Text('$previewWidth × $previewHeight px · ${layers.length} editable layers',
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: () {
              _recordHistory();
              setState(() { canvasWidth = previewWidth; canvasHeight = previewHeight; preset = chosen; });
              Navigator.pop(sheetContext);
              toast('Artboard changed to $chosen. Original layer objects remain editable; inspect margins before export.');
            }, icon: const Icon(Icons.fit_screen), label: const Text('Apply new canvas size'))),
        ]))),
      ),
    );
  }

  void _openDesignForensics() {
    final objects = _creativeSnapshots().where((o) => o.visible).toList();
    final colors = <int, int>{};
    for (final object in objects) { colors[object.colorArgb] = (colors[object.colorArgb] ?? 0) + 1; }
    final textLayers = layers.where((l) => l.visible && l.kind == LayerKind.text).toList();
    final bounds = objects.isEmpty ? null : <double>[
      objects.map((o) => o.left).reduce((a, b) => math.min(a, b).toDouble()), objects.map((o) => o.top).reduce((a, b) => math.min(a, b).toDouble()),
      objects.map((o) => o.right).reduce((a, b) => math.max(a, b).toDouble()), objects.map((o) => o.bottom).reduce((a, b) => math.max(a, b).toDouble())];
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .76,
        child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.manage_search, color: studioBlue), const SizedBox(width: 10),
            const Expanded(child: Text('DESIGN FORENSICS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
            IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          const Text('Source-aware inspection of editable project layers. Flattened-image decomposition is not available in this scan.',
            style: TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 12),
          Text('${objects.length} visible objects · ${textLayers.length} text layers · ${colors.length} object colours',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (bounds != null) Text('Estimated object bounds: L ${bounds[0].toStringAsFixed(3)} · T ${bounds[1].toStringAsFixed(3)} · R ${bounds[2].toStringAsFixed(3)} · B ${bounds[3].toStringAsFixed(3)}',
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 10),
          Expanded(child: ListView(children: [
            const Text('DOMINANT OBJECT COLOURS', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final entry in colors.entries.toList()..sort((a,b) => b.value.compareTo(a.value)))
              ListTile(dense: true, leading: Container(width: 24, height: 24, decoration: BoxDecoration(
                color: Color(entry.key), borderRadius: BorderRadius.circular(5))),
                title: Text('#${entry.key.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}'),
                trailing: Text('${entry.value} objects')),
            const Divider(color: Colors.white12),
            const Text('TYPOGRAPHY INVENTORY', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final layer in textLayers)
              ListTile(dense: true, title: Text(layer.name), subtitle: Text('${layer.fontFamily} · ${layer.fontSize.toStringAsFixed(1)} px · ${layer.bold ? 'Bold' : 'Regular'}')),
            const Divider(color: Colors.white12),
            const Text('GEOMETRY INVENTORY', style: TextStyle(color: studioBlue, fontSize: 10, letterSpacing: 1)),
            for (final object in objects)
              ListTile(dense: true, title: Text(object.name), subtitle: Text('${object.kind} · x ${object.left.toStringAsFixed(3)} y ${object.top.toStringAsFixed(3)} · w ${object.width.toStringAsFixed(3)} h ${object.height.toStringAsFixed(3)}')),
          ])),
        ])))));
  }

  void _openRealityStage() {
    final visible = layers.where((l) => l.visible).toList();
    var scene = 'Desk presentation';
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: studioPanel,
      builder: (sheetContext) => StatefulBuilder(builder: (sheetContext, setSheetState) =>
        SafeArea(child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.view_in_ar_outlined, color: studioBlue), const SizedBox(width: 10),
              const Expanded(child: Text('REALITY STAGE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
              IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
            const Text('Presentation scene preview. The source project remains unchanged.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
            const SizedBox(height: 12),
            Wrap(spacing: 7, children: [
              for (final item in ['Desk presentation', 'Gallery wall', 'Storefront sign'])
                ChoiceChip(label: Text(item), selected: scene == item, onSelected: (_) => setSheetState(() => scene = item)),
            ]),
            const SizedBox(height: 14),
            Expanded(child: Center(child: AspectRatio(aspectRatio: scene == 'Storefront sign' ? 1.7 : 1.25,
              child: Container(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: scene == 'Gallery wall' ? [const Color(0xFFDDD7CB), const Color(0xFF9A9184)] :
                    scene == 'Storefront sign' ? [const Color(0xFF343B43), const Color(0xFF12171D)] :
                    [const Color(0xFF8A6B4E), const Color(0xFF33261E)]),
                borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 9))]),
                alignment: Alignment.center,
                child: Container(margin: const EdgeInsets.all(28), padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFF5F0E6), borderRadius: BorderRadius.circular(5),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(2, 4))]),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(projectTitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('${visible.length} source objects · ${canvasWidth} × ${canvasHeight}',
                      style: const TextStyle(color: Colors.black54, fontSize: 9)),
                    const SizedBox(height: 6),
                    const Text('PRESENTATION PREVIEW', style: TextStyle(color: Colors.black45, fontSize: 8, letterSpacing: 1)),
                  ]),
                ),
              ),
            ))),
            const Text('This is a scene concept preview, not a perspective-warped render of the actual canvas artwork.',
              style: TextStyle(color: Colors.white54, fontSize: 10)),
          ]))),
        )),
      );
  }

  void _openVeltrixLabs() {
    final engines = <({String name, String group, IconData icon, String detail, VoidCallback? action})>[
      (name: 'Design DNA', group: 'CREATIVE INTELLIGENCE', icon: Icons.auto_awesome, detail: 'Analyse composition, alignment, hierarchy and visual balance.', action: _openDesignDna),
      (name: 'Design Echo', group: 'CREATIVE INTELLIGENCE', icon: Icons.auto_awesome_mosaic, detail: 'Explore alternative editable layout arrangements.', action: _openDesignEcho),
      (name: 'Void Architect', group: 'CREATIVE INTELLIGENCE', icon: Icons.crop_free, detail: 'Inspect usable negative space on the artboard.', action: _openVoidArchitect),
      (name: 'Formula Zero', group: 'CREATIVE INTELLIGENCE', icon: Icons.polyline, detail: 'Build and combine supported editable vector paths.', action: _openFormulaZero),
      (name: 'Object DNA', group: 'CREATIVE INTELLIGENCE', icon: Icons.hub_outlined, detail: 'Inspect relationships between selected design objects.', action: _openObjectDna),
      (name: 'Focus Path', group: 'CREATIVE INTELLIGENCE', icon: Icons.route, detail: 'Estimate the visual attention order of artwork.', action: _openFocusPath),
      (name: 'Material Mind', group: 'MATERIAL & SURFACE', icon: Icons.texture, detail: 'Apply editable 2D material treatments to selected text, shapes and images.', action: _openMaterialMind),
      (name: 'Design Shield', group: 'QUALITY & PROTECTION', icon: Icons.verified_user_outlined, detail: 'Scan measurable layout, overlap, contrast and export integrity issues.', action: _openDesignShield),
      (name: 'Layout Time Machine', group: 'HISTORY & RECOVERY', icon: Icons.history, detail: 'Save searchable named checkpoints and restore through Undo.', action: _openLayoutTimeMachine),
      (name: 'Scale Intelligence', group: 'RESPONSIVE DESIGN', icon: Icons.aspect_ratio, detail: 'Adapt the artboard to social, print and presentation formats.', action: _openScaleIntelligence),
      (name: 'Design Forensics', group: 'DESIGN ANALYSIS', icon: Icons.manage_search, detail: 'Inspect editable-layer geometry, object colours and typography metadata.', action: _openDesignForensics),
      (name: 'Reality Stage', group: 'PRESENTATION', icon: Icons.view_in_ar_outlined, detail: 'Preview presentation-scene concepts without altering the source project.', action: _openRealityStage),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: studioPanel,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .84,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.science_outlined, color: studioBlue, size: 23),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('VELTRIX LABS',
                    style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2))),
                  IconButton(onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close)),
                ]),
                const Text('A dedicated home for VELTRIX creative intelligence engines.',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      for (final group in engines.map((e) => e.group).toSet()) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 14, 2, 7),
                          child: Text(group, style: const TextStyle(
                            color: studioBlue, fontSize: 9, fontWeight: FontWeight.w800,
                            letterSpacing: 1.1)),
                        ),
                        for (final engine in engines.where((e) => e.group == group))
                          Card(
                            color: const Color(0xFF211F24),
                            margin: const EdgeInsets.only(bottom: 7),
                            child: ListTile(
                              leading: Icon(engine.icon, color: studioBlue),
                              title: Text(engine.name, style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                              subtitle: Text(engine.detail,
                                style: const TextStyle(fontSize: 10, color: Colors.white60)),
                              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                              onTap: engine.action == null ? null : () {
                                Navigator.pop(sheetContext);
                                engine.action!();
                              },
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void _openAccountSettings() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LuminaAccountHome(child: widget, returnToPrevious: true),
    ));
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF100B26),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 250, child: Column(children: [
        _SheetTitle(title),
        Expanded(child: ListView(scrollDirection: Axis.horizontal, children: options.map((option) =>
          GestureDetector(onTap: () {
            if (title == 'Design presets') setState(() => preset = option);
            if (title == 'Shapes') addShape(option);
            if (title == 'More tools') {
              if (option == 'Image size') { _openCanvasSizeTool(); Navigator.pop(sheetContext); return; }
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
    setState(() {
      activeTab = 1;
      inlineEditor = null;
      quickTool = null;
      showContextToolbar = true;
    });
    editText();
  }

  void addQuoteText() {
    add(LayerKind.text);
    final quote = selected;
    if (quote != null) {
      setState(() {
        quote.name = 'Quote';
        quote.text = '“Your quote here”';
        quote.fontSize = 34;
        quote.italic = true;
        quote.color = const Color(0xFFF7F2FF);
      });
    }
    _openToolPanel(1);
  }

  void openShapeTool() {
    _openToolPanel(2);
    if (selected != null && selected!.kind == LayerKind.shape) setState(() => inlineEditor = 'shape');
  }

  void openImageTool() => _openToolPanel(3);

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
  Widget _buildToolPanel() {
    final layer = selected;
    Widget swatches({required ValueChanged<Color> onPick, Color? active, bool showGradient = true, ValueChanged<List<Color>>? onGradient}) => SizedBox(
      height: 46,
      child: Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: () => _showColorStudio(initialColor: active ?? Colors.white, onColor: onPick),
          icon: const Icon(Icons.palette_outlined, size: 16), label: const Text('Color'))),
        if (showGradient) ...[
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(
          onPressed: () => _showColorStudio(initialColor: active ?? Colors.white, onColor: onPick,
            startWithGradient: true,
            onGradient: (colors) {
              if (onGradient != null) { onGradient(colors); return; }
              final item = selected;
              if (item != null && item.kind == LayerKind.text) {
                _updateToolPanel(() { item.gradientEnabled = true; item.gradientConfig = null;
                item.gradientStart = colors[0]; item.gradientEnd = colors[1]; item.gradientStartOpacity = colors[0].opacity; item.gradientEndOpacity = colors[1].opacity; });
              } else if (item != null && item.kind == LayerKind.shape) {
                _updateToolPanel(() { item.shapeGradientEnabled = true; item.gradientStart = colors[0]; item.gradientEnd = colors[1]; item.gradientStartOpacity = colors[0].opacity; item.gradientEndOpacity = colors[1].opacity; });
              } else if (activeTab == 0) {
                _updateToolPanel(() => canvasBackgroundColors = colors);
              }
            }),
          icon: const Icon(Icons.gradient, size: 16), label: const Text('Gradient'))),
        ],
      ]),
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
        ]),
      ),
    );
    Widget content;
    switch (activeTab == 6 ? 5 : activeTab) {
      case 1:
        content = layer == null || layer.kind != LayerKind.text
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Create and style editable typography'),
              fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Add text', Icons.add, editText)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('TEXT STUDIO', 'Edit content, size and colour'),
              fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Wrap(spacing: 7, runSpacing: 7, children: [
                actionChip('Edit text', Icons.edit, editText),
              actionChip('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id)),
                actionChip('Duplicate', Icons.copy, () => duplicateLayer(layer.id)),
                actionChip('Delete', Icons.delete_outline, () => deleteLayer(layer.id)),
              ])),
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
                  active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = false; layer.outlineColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = true; layer.outlineGradientStart = colors[0]; layer.outlineGradientEnd = colors[1]; layer.outlineColor = colors[0]; }); })),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF0D0920),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide.none)),
                  items: availableFonts.map((family) => DropdownMenuItem(
                    value: family, child: Text(family),
                  )).toList(),
                  onChanged: (value) async { if (value != null && await _ensureBundledFontLoaded(value)) { _recordHistory(); _updateToolPanel(() => layer.fontFamily = value); } },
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
              actionChip('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id)),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF0D0920),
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
            heading('POSITION', 'Arrange the selected object on the canvas'),
            fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
              actionChip('Front', Icons.flip_to_front, bringSelectedToFront),
              actionChip('Back', Icons.flip_to_back, sendSelectedToBack),
              actionChip('Left', Icons.align_horizontal_left, () => alignSelected('Left')),
              actionChip('Center', Icons.align_horizontal_center, () => alignSelected('Center')),
              actionChip('Right', Icons.align_horizontal_right, () => alignSelected('Right')),
              actionChip('Top', Icons.vertical_align_top, () => alignSelected('Top')),
              actionChip('Middle', Icons.vertical_align_center, () => alignSelected('Middle')),
              actionChip('Bottom', Icons.vertical_align_bottom, () => alignSelected('Bottom')),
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
      case 5:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('OBJECT EFFECTS', 'Shadow and stroke controls for text and images'),
          if (layer == null || (layer.kind != LayerKind.text && layer.kind != LayerKind.image)) ...[
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Select a text or image object to edit its effects.', style: TextStyle(fontSize: 11, color: studioMuted))),
          ] else ...[
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Wrap(spacing: 7, runSpacing: 7, children: [
                actionChip('Shadow', Icons.blur_on, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'shadow' ? null : 'shadow';
                    if (_activeUniversalEffect == 'shadow') layer.shadowEnabled = true;
                  });
                }),
                actionChip('Stroke', Icons.border_color, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'stroke' ? null : 'stroke';
                    if (_activeUniversalEffect == 'stroke' && layer.outlineWidth == 0) layer.outlineWidth = 2;
                  });
                }),
                actionChip('Text background stroke', Icons.border_outer, () {
                  _recordHistory();
                  _updateToolPanel(() {
                    _activeUniversalEffect = _activeUniversalEffect == 'background' ? null : 'background';
                    if (_activeUniversalEffect == 'background' && layer.backgroundStrokeWidth == 0) layer.backgroundStrokeWidth = 2;
                  });
                }),
              ])),
            if (_activeUniversalEffect == 'shadow') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('BLUR / SIZE', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 32, divisions: 32, value: layer.shadowBlur.clamp(0, 32).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() { layer.shadowEnabled = true; layer.shadowBlur = v; }))),
                SizedBox(width: 30, child: Text(layer.shadowBlur.round().toString(), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
                active: layer.shadowColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.shadowGradientEnabled = false; layer.shadowColor = color; }); },
                onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.shadowGradientEnabled = true; layer.shadowGradientStart = colors[0]; layer.shadowGradientEnd = colors[1]; layer.shadowColor = colors[0]; }); })),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('INTENSITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.shadowOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() { layer.shadowEnabled = true; layer.shadowOpacity = v; }))),
                SizedBox(width: 34, child: Text('${(layer.shadowOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'stroke') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('THICKNESS', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 16, divisions: 32, value: layer.outlineWidth.clamp(0, 16).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineWidth = v))),
                SizedBox(width: 30, child: Text(layer.outlineWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.outlineOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.outlineOpacity = v))),
                SizedBox(width: 34, child: Text('${(layer.outlineOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'background') ...[
              Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [
                const SizedBox(width: 82, child: Text('THICKNESS', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 16, divisions: 32, value: layer.backgroundStrokeWidth.clamp(0, 16).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundStrokeWidth = v))),
                SizedBox(width: 30, child: Text(layer.backgroundStrokeWidth.toStringAsFixed(1), style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: Row(children: [
                const SizedBox(width: 82, child: Text('OPACITY', style: TextStyle(fontSize: 9, letterSpacing: .5, color: studioMuted))),
                Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: layer.backgroundStrokeOpacity.clamp(0, 1).toDouble(),
                  onChangeStart: (_) => _recordHistory(), onChanged: (v) => _updateToolPanel(() => layer.backgroundStrokeOpacity = v))),
                SizedBox(width: 34, child: Text('${(layer.backgroundStrokeOpacity * 100).round()}%', style: const TextStyle(fontSize: 10, color: Colors.white))),
              ])),
            ],
            if (_activeUniversalEffect == 'stroke') Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
              active: layer.outlineColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = false; layer.outlineColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.outlineGradientEnabled = true; layer.outlineGradientStart = colors[0]; layer.outlineGradientEnd = colors[1]; layer.outlineColor = colors[0]; }); })),
            if (_activeUniversalEffect == 'background') Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
              active: layer.backgroundStrokeColor, onPick: (color) { _recordHistory(); _updateToolPanel(() { layer.backgroundStrokeGradientEnabled = false; layer.backgroundStrokeColor = color; }); },
              onGradient: (colors) { _recordHistory(); _updateToolPanel(() { layer.backgroundStrokeGradientEnabled = true; layer.backgroundStrokeGradientStart = colors[0]; layer.backgroundStrokeGradientEnd = colors[1]; layer.backgroundStrokeColor = colors[0]; }); })),
          ],
        ]);
        break;
      default:
        content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          heading('CANVAS & BACKGROUND', 'Choose a colour or gradient for your artboard'),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 6, children: [
            actionChip('Ivory', Icons.circle, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]); }),
            actionChip('Midnight', Icons.dark_mode, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF111827), const Color(0xFF273449)]); }),
            actionChip('Sunset', Icons.wb_twilight, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFFFF8066), const Color(0xFFFFC857)]); }),
            actionChip('Ocean', Icons.water, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF123C69), const Color(0xFF2A9D8F)]); }),
            actionChip('Violet', Icons.gradient, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [const Color(0xFF42275A), const Color(0xFF734B6D)]); }),
            actionChip('Reset', Icons.restart_alt_rounded, () { _recordHistory(); _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; }); }),
            actionChip('Clear image', Icons.hide_image_outlined, () { _recordHistory(); _updateToolPanel(() => canvasBackgroundImageData = null); }),
          ])),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 0), child: Text('BACKGROUND COLOURS', style: const TextStyle(fontSize: 9, letterSpacing: 1, color: studioMuted))),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: swatches(
            active: canvasBackgroundColors.first,
            onPick: (color) { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [color, canvasBackgroundColors.last]); })),
          fw.Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: swatches(
            active: canvasBackgroundColors.last,
            onPick: (color) { _recordHistory(); _updateToolPanel(() => canvasBackgroundColors = [canvasBackgroundColors.first, color]); })),
          fw.Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: actionChip('Export editable SVG', Icons.code, exportSvg)),
          heading('DESIGN PRESETS', 'Choose a starting look for your artwork'),
          SizedBox(height: 78, child: ListView(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            children: ['Default', 'Editorial', 'Minimal', 'Bold', 'Neon'].map((name) => GestureDetector(
              onTap: () { _recordHistory(); _updateToolPanel(() => preset = name); },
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


  void _openCanvasSizeTool() {
    setState(() {
      activeTab = 0;
      inlineEditor = null;
      quickTool = 'canvas';
      showContextToolbar = true;
      draftCanvasWidth = canvasWidth;
      draftCanvasHeight = canvasHeight;
      draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
      canvasWidthController.text = '$canvasWidth';
      canvasHeightController.text = '$canvasHeight';
    });
  }


  void _openToolPanel(int index) {
    if (index == 0) {
      _showColorStudio(
        initialColor: canvasBackgroundColors.isNotEmpty
          ? canvasBackgroundColors.first : Colors.white,
        forBackground: true,
        onColor: (color) => setState(() => canvasBackgroundColors = [color, color]),
        onGradient: (colors) => setState(() => canvasBackgroundColors = List<Color>.from(colors)),
      );
      return;
    }
    setState(() {
      activeTab = index;
      inlineEditor = null;
      quickTool = null;
      showContextToolbar = true;
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => SizedBox(
    width: 68, height: 60,
    child: Material(color: Colors.transparent, child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 21, color: studioBlue),
        const SizedBox(height: 5),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8, color: Color(0xFFD8D0E5),
              fontWeight: FontWeight.w600, letterSpacing: .1))),
      ]),
    )),
  );

  Widget _buildTextInspector(DesignLayer layer, Widget Function() closeEditor) {
    const accent = Color(0xFFFF5968);
    const panel = Color(0xFF171719);
    const muted = Color(0xFFBDB8BC);
    const tabs = ['Text', 'Stroke', 'Shadow', 'Background', 'Spacing', 'Align'];

    void mutate(VoidCallback action) {
      _recordHistory();
      setState(action);
    }

    Widget tabButton(String label, int index) => SizedBox(
      width: switch (label) {
        'Background' => 92.0,
        'Spacing' => 76.0,
        'Shadow' => 70.0,
        'Stroke' => 66.0,
        'Align' => 62.0,
        _ => 58.0,
      },
      child: InkWell(
        onTap: () => setState(() => _textInspectorTab = index),
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(
              color: _textInspectorTab == index ? accent : Colors.transparent,
              width: 2.5,
            )),
          ),
          child: Text(label, maxLines: 1,
            style: TextStyle(fontSize: 11, fontWeight: _textInspectorTab == index ? FontWeight.w800 : FontWeight.w600,
              color: _textInspectorTab == index ? accent : const Color(0xFFE7E3E5))),
        ),
      ),
    );

    Widget iconAction(IconData icon, String tooltip, bool active, VoidCallback action) =>
      Tooltip(message: tooltip, child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 36, height: 36, margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(
            color: active ? const Color(0x22E34B55) : const Color(0xFF202023),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: active ? accent.withValues(alpha: .65) : const Color(0xFF29272A)),
          ),
          child: Icon(icon, size: 18, color: active ? accent : const Color(0xFFE6E2E4)),
        ),
      ));

    Widget colorChip(Color color, VoidCallback action) => InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(7),
      child: Container(width: 34, height: 34, margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7),
          border: Border.all(color: Colors.white70, width: 1.2))),
    );

    Widget sliderControl(String label, double value, double min, double max, ValueChanged<double> onChanged) =>
      SizedBox(width: 150, height: 38, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(height: 11, child: Text('$label  ${value.toStringAsFixed(1)}',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted, fontSize: 8))),
          SizedBox(height: 22, child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
            ),
            child: Slider(
              value: value.clamp(min, max).toDouble(), min: min, max: max,
              activeColor: accent, inactiveColor: const Color(0xFF414045),
              onChanged: onChanged,
            ),
          )),
        ]),
      ));

    Widget controls;
    switch (_textInspectorTab) {
      case 1:
        controls = Column(children: [
          Row(children: [
            const SizedBox(width: 8, child: Text('Stroke', style: TextStyle(color: muted, fontSize: 10))),
            sliderControl('Thickness', layer.outlineWidth, 0, 24,
              (v) => setState(() => layer.outlineWidth = v)),
            colorChip(layer.outlineColor, () => setState(() => inlineEditor = 'colour')),
          ]),
          Row(children: [
            const SizedBox(width: 8),
            iconAction(Icons.remove_circle_outline, 'Remove stroke', layer.outlineWidth == 0,
              () => mutate(() => layer.outlineWidth = 0)),
            iconAction(Icons.add_circle_outline, 'Add stroke', layer.outlineWidth > 0,
              () => mutate(() => layer.outlineWidth = layer.outlineWidth > 0 ? layer.outlineWidth : 2)),
          ]),
        ]);
        break;
      case 2:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.blur_on, 'Toggle shadow', layer.shadowEnabled,
              () => mutate(() => layer.shadowEnabled = !layer.shadowEnabled)),
            sliderControl('Blur', layer.shadowBlur, 0, 40,
              (v) => setState(() => layer.shadowBlur = v)),
            sliderControl('Opacity', layer.shadowOpacity, 0, 1,
              (v) => setState(() => layer.shadowOpacity = v)),
          ]),
          Row(children: [
            colorChip(layer.shadowColor, () => setState(() => inlineEditor = 'colour')),
            const Text('Shadow colour', style: TextStyle(color: muted, fontSize: 10)),
          ]),
        ]);
        break;
      case 3:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.format_color_fill, 'Toggle text background', layer.backgroundEnabled,
              () => mutate(() => layer.backgroundEnabled = !layer.backgroundEnabled)),
            colorChip(layer.textBackgroundColor, () => setState(() => inlineEditor = 'colour')),
            sliderControl('Padding', layer.backgroundPadding, 0, 40,
              (v) => setState(() => layer.backgroundPadding = v)),
            sliderControl('Radius', layer.backgroundRadius, 0, 40,
              (v) => setState(() => layer.backgroundRadius = v)),
          ]),
        ]);
        break;
      case 4:
        controls = Column(children: [
          Row(children: [
            sliderControl('Letter spacing', layer.letterSpacing, -2, 20,
              (v) => setState(() => layer.letterSpacing = v)),
            iconAction(Icons.space_bar, 'Reset spacing', layer.letterSpacing == 0,
              () => mutate(() => layer.letterSpacing = 0)),
          ]),
        ]);
        break;
      case 5:
        controls = Column(children: [
          Row(children: [
            iconAction(Icons.format_align_left, 'Align left', layer.textAlign == TextAlign.left,
              () => mutate(() => layer.textAlign = TextAlign.left)),
            iconAction(Icons.format_align_center, 'Align center', layer.textAlign == TextAlign.center,
              () => mutate(() => layer.textAlign = TextAlign.center)),
            iconAction(Icons.format_align_right, 'Align right', layer.textAlign == TextAlign.right,
              () => mutate(() => layer.textAlign = TextAlign.right)),
            iconAction(Icons.format_align_justify, 'Justify', layer.textAlign == TextAlign.justify,
              () => mutate(() => layer.textAlign = TextAlign.justify)),
            const Spacer(),
            iconAction(Icons.align_horizontal_center, 'Center object on canvas', false,
              () => mutate(() { layer.x = .5; layer.y = .5; })),
          ]),
        ]);
        break;
      default:
        final fonts = availableFonts.toSet().toList()..sort();
        final fontValue = fonts.contains(layer.fontFamily) ? layer.fontFamily : (fonts.isEmpty ? null : fonts.first);
        const sizes = <double>[18, 24, 32, 40, 48, 56, 64, 72, 80, 96, 120, 144];
        final sizeValue = sizes.contains(layer.fontSize) ? layer.fontSize : 18.0;
        controls = Column(children: [
          SizedBox(height: 42, child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(children: [
              iconAction(Icons.format_align_left, 'Align left', layer.textAlign == TextAlign.left,
                () => mutate(() => layer.textAlign = TextAlign.left)),
              iconAction(Icons.format_align_center, 'Align center', layer.textAlign == TextAlign.center,
                () => mutate(() => layer.textAlign = TextAlign.center)),
              iconAction(Icons.format_align_right, 'Align right', layer.textAlign == TextAlign.right,
                () => mutate(() => layer.textAlign = TextAlign.right)),
              const SizedBox(width: 4),
              Container(width: 112, height: 34, padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: fontValue, isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: fonts.map((font) => DropdownMenuItem(value: font, child: Text(font, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (font) { if (font != null) mutate(() => layer.fontFamily = font); },
                )),
              ),
              const SizedBox(width: 6),
              Container(width: 82, height: 34, padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: layer.bold ? 'Bold' : 'Regular', isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: const ['Regular', 'Bold'].map((weight) => DropdownMenuItem(value: weight, child: Text(weight))).toList(),
                  onChanged: (weight) { if (weight != null) mutate(() => layer.bold = weight == 'Bold'); },
                )),
              ),
              const SizedBox(width: 6),
              Container(width: 62, height: 34, padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(color: const Color(0xFF242427), borderRadius: BorderRadius.circular(7)),
                child: DropdownButtonHideUnderline(child: DropdownButton<double>(
                  value: sizeValue, isExpanded: true, dropdownColor: panel,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  items: sizes.map((size) => DropdownMenuItem(value: size, child: Text(size.round().toString()))).toList(),
                  onChanged: (size) { if (size != null) mutate(() => layer.fontSize = size); },
                )),
              ),
            ]),
          )),
          SizedBox(height: 42, child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              colorChip(layer.color, () => setState(() => inlineEditor = 'colour')),
              iconAction(Icons.format_bold, 'Bold', layer.bold,
                () => mutate(() => layer.bold = !layer.bold)),
              iconAction(Icons.format_italic, 'Italic', layer.italic,
                () => mutate(() => layer.italic = !layer.italic)),
              iconAction(Icons.text_fields, 'Uppercase', layer.uppercase,
                () => mutate(() => layer.uppercase = !layer.uppercase)),
              sliderControl('Letter spacing', layer.letterSpacing, -2, 20,
                (v) => setState(() => layer.letterSpacing = v)),
            ]),
          )),
        ]);
    }

    return Container(
      height: 154,
      decoration: const BoxDecoration(
        color: Color(0xFF101012),
        border: Border(top: BorderSide(color: Color(0xFF292629)), bottom: BorderSide(color: Color(0xFF292629))),
      ),
      child: Column(children: [
        SizedBox(height: 17, child: Align(alignment: Alignment.centerLeft,
          child: Padding(padding: const EdgeInsets.only(left: 12),
            child: Text('TEXT TOOLS', style: const TextStyle(color: accent, fontSize: 9,
              fontWeight: FontWeight.w900, letterSpacing: 1.2))))),
        SizedBox(height: 37, child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++) tabButton(tabs[i], i),
            ]),
          )),
          SizedBox(width: 38, child: IconButton(
            tooltip: 'Close text tools',
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() {
              inlineEditor = null;
              quickTool = null;
              showContextToolbar = false;
            }),
            icon: const Icon(Icons.close, size: 19, color: muted),
          )),
        ])),
        const Divider(height: 1, thickness: 1, color: Color(0xFF292629)),
        Expanded(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_textInspectorTab == 0) SizedBox(height: 36,
              child: SingleChildScrollView(scrollDirection: Axis.horizontal,
                child: Row(children: [
                  TextButton(onPressed: editText, child: const Text('Edit text')),
                  TextButton(onPressed: showFontLibrary, child: const Text('Font')),
                  TextButton(onPressed: () => mutate(() => layer.textAlign = TextAlign.center), child: const Text('Center')),
                  TextButton(onPressed: () => mutate(() => layer.uppercase = !layer.uppercase), child: const Text('Uppercase')),
                  TextButton(onPressed: () => mutate(() => layer.backgroundEnabled = !layer.backgroundEnabled), child: const Text('Text BG')),
                  TextButton(onPressed: () => mutate(() => layer.bold = !layer.bold), child: Text(layer.bold ? 'Bold on' : 'Bold')),
                  TextButton(onPressed: () => setState(() => inlineEditor = 'colour'), child: const Text('Colour')),
                ]))),
            controls,
          ]))),
      ]),
    );
  }

  Widget _buildContextToolbar() {
    final layer = selected;
    if (inlineEditor == 'colorStudio') return _buildInlineColorStudio();
    if (quickTool == 'canvas') {
      const presets = <String, Size>{
        'Custom': Size(1080, 1080),
        'Square 1:1': Size(1080, 1080),
        'Instagram Post 1:1': Size(1080, 1080),
        'Portrait 4:5': Size(1080, 1350),
        'Instagram Portrait 4:5': Size(1080, 1350),
        'Instagram Story 9:16': Size(1080, 1920),
        'Facebook Post': Size(1200, 630),
        'Facebook Cover': Size(1640, 624),
        'YouTube Thumbnail 16:9': Size(1280, 720),
        'YouTube Channel Art': Size(2560, 1440),
        'A4 Portrait': Size(2480, 3508),
        'A4 Landscape': Size(3508, 2480),
        'HD 1280 × 720': Size(1280, 720),
        'Full HD 1920 × 1080': Size(1920, 1080),
        '2K': Size(2560, 1440),
        '4K': Size(3840, 2160),
      };
      void choosePreset(String? name) {
        if (name == null || !presets.containsKey(name)) return;
        final size = presets[name]!;
        setState(() {
          draftCanvasWidth = size.width.toInt();
          draftCanvasHeight = size.height.toInt();
          draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
          canvasWidthController.text = '$draftCanvasWidth';
          canvasHeightController.text = '$draftCanvasHeight';
        });
      }
      Widget dimensionField(String label, TextEditingController controller, bool isWidth) =>
        SizedBox(width: 76, child: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: InputDecoration(labelText: label, isDense: true,
            labelStyle: const TextStyle(color: Colors.white60, fontSize: 10),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white30)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: studioBlue))),
          onChanged: (raw) {
            final value = int.tryParse(raw);
            if (value == null || value < 1) return;
            setState(() {
              if (isWidth) {
                draftCanvasWidth = value;
                if (lockCanvasRatio && draftCanvasRatio > 0) {
                  draftCanvasHeight = (value / draftCanvasRatio).round().clamp(1, 8192).toInt();
                  canvasHeightController.text = '$draftCanvasHeight';
                }
              } else {
                draftCanvasHeight = value;
                if (lockCanvasRatio && draftCanvasRatio > 0) {
                  draftCanvasWidth = (value * draftCanvasRatio).round().clamp(1, 8192).toInt();
                  canvasWidthController.text = '$draftCanvasWidth';
                }
              }
              if (!lockCanvasRatio && draftCanvasWidth > 0 && draftCanvasHeight > 0) {
                draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
              }
            });
          },
        ));
      return Container(
        height: 76,
        color: const Color(0xFF100B26),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              SizedBox(width: 152, child: DropdownButtonFormField<String>(
                value: presets.entries.firstWhere(
                  (entry) => entry.value.width.toInt() == draftCanvasWidth &&
                    entry.value.height.toInt() == draftCanvasHeight,
                  orElse: () => const MapEntry('Custom', Size(1080, 1080)),
                ).key,
                isExpanded: true,
                dropdownColor: const Color(0xFF100B26),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Image size preset',
                  labelStyle: TextStyle(color: Colors.white60, fontSize: 10),
                  isDense: true, border: UnderlineInputBorder()),
                items: presets.keys.map((name) => DropdownMenuItem(
                  value: name, child: Text(name, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: choosePreset,
              )),
              const SizedBox(width: 8),
              dimensionField('Width px', canvasWidthController, true),
              const SizedBox(width: 6),
              dimensionField('Height px', canvasHeightController, false),
              Text('${draftCanvasWidth}:${draftCanvasHeight}',
                style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
          )),
          SizedBox(width: 40, child: IconButton(
            tooltip: lockCanvasRatio ? 'Unlock aspect ratio' : 'Lock aspect ratio',
            padding: EdgeInsets.zero,
            onPressed: () => setState(() {
              lockCanvasRatio = !lockCanvasRatio;
              if (lockCanvasRatio && draftCanvasHeight > 0) {
                draftCanvasRatio = draftCanvasWidth / draftCanvasHeight;
              }
            }),
            icon: Icon(lockCanvasRatio ? Icons.link : Icons.link_off,
              color: lockCanvasRatio ? studioBlue : Colors.white70, size: 18),
          )),
          SizedBox(width: 52, child: TextButton(
            onPressed: () {
              if (draftCanvasWidth < 1 || draftCanvasHeight < 1 ||
                  draftCanvasWidth > 8192 || draftCanvasHeight > 8192) {
                toast('Canvas dimensions must be between 1 and 8192 pixels.');
                return;
              }
              _recordHistory();
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Image resized to $canvasWidth × $canvasHeight px.');
            },
            child: const Text('Apply', style: TextStyle(color: studioDark, fontWeight: FontWeight.w800, fontSize: 11)),
          )),
          SizedBox(width: 52, child: TextButton(
            onPressed: () => setState(() {
              draftCanvasWidth = canvasWidth;
              draftCanvasHeight = canvasHeight;
              canvasWidthController.text = '$canvasWidth';
              canvasHeightController.text = '$canvasHeight';
            }),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70, fontSize: 11)),
          )),
          IconButton(
            tooltip: 'Upload canvas background',
            onPressed: importCanvasBackground,
            icon: const Icon(Icons.wallpaper_outlined, color: Colors.white, size: 19),
          ),
          if (canvasBackgroundImageData != null)
            IconButton(
              tooltip: 'Remove canvas background',
              onPressed: removeCanvasBackground,
              icon: const Icon(Icons.layers_clear_outlined, color: Colors.white70, size: 18),
            ),
          IconButton(
            tooltip: 'Close tool options',
            onPressed: () => setState(() { inlineEditor = null; showContextToolbar = false; }),
            icon: const Icon(Icons.close, color: Colors.white70, size: 18),
          ),
        ]),
      );
    }
    Widget closeEditor() => IconButton(
      tooltip: 'Close tool options',
      onPressed: () => setState(() { inlineEditor = null; showContextToolbar = false; }),
      icon: const Icon(Icons.close, color: Colors.white70, size: 18),
    );

    if (activeTab == 6) {
      // The Effects destination reuses the complete universal-effects inspector.
      // Keep it scrollable and inline so it never covers the artboard.
      return Container(
        height: 190,
        color: studioPanel,
        child: SingleChildScrollView(
          child: _buildToolPanel(),
        ),
      );
    }

    if (inlineEditor == 'font' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final family in availableFonts)
                _contextTool(family, Icons.font_download_outlined, () {
                  _recordHistory(); _updateToolPanel(() => layer.fontFamily = family);
                }),
              _contextTool('Import font', Icons.upload_file, importFont),
              _contextTool('Get fonts', Icons.download, () => showFontLibrary()),
              _contextTool('My Fonts', Icons.folder_open, () => showFontLibrary(initialTab: 1)),
            ]),
          )),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'bezier') {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
            _contextTool('Add node', Icons.add, () {
              var path = selected;
              if (path == null || path.kind != LayerKind.bezier) {
                add(LayerKind.bezier);
                path = selected;
              }
              final currentPath = path;
              if (currentPath != null) {
                _recordHistory();
                _updateToolPanel(() {
                  if (currentPath.bezierNodes.isEmpty && currentPath.bezierPoints.isNotEmpty) {
                    currentPath.bezierNodes = BezierEngine.migrateAnchors(currentPath.bezierPoints);
                  }
                  final anchor = Offset(.15 + currentPath.bezierPoints.length * .14, .5);
                  currentPath.bezierPoints.add(anchor);
                  currentPath.bezierNodes.add(BezierNode(anchor: anchor));
                });
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() { path.bezierPoints.removeLast(); if (path.bezierNodes.isNotEmpty) path.bezierNodes.removeLast(); });
              }
            }),
            _contextTool('Close path', Icons.check, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.length > 2) {
                _recordHistory(); _updateToolPanel(() => path.bezierClosed = true);
              }
            }),
            _contextTool(
              selected != null && selected!.kind == LayerKind.bezier &&
                  selected!.bezierAutoRefine ? 'Auto refine: ON' : 'Auto refine: OFF',
              Icons.auto_fix_high_rounded, () {
                final path = selected;
                if (path == null || path.kind != LayerKind.bezier) {
                  toast('Create or select a Bezier path first.');
                  return;
                }
                _recordHistory();
                _updateToolPanel(() => path.bezierAutoRefine = !path.bezierAutoRefine);
              }),
            if (selected != null && selected!.kind == LayerKind.bezier)
              SizedBox(width: 190, child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('EDGE SMOOTH  ${selected!.bezierEdgeSmooth.round()}%',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: studioMuted)),
                  Expanded(child: Slider(
                    min: 0, max: 100, divisions: 20,
                    value: selected!.bezierEdgeSmooth.clamp(0, 100).toDouble(),
                    onChanged: (value) => _updateToolPanel(() => selected!.bezierEdgeSmooth = value),
                  )),
                ]),
              )),
            _contextTool('Optimize path', Icons.auto_awesome_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.optimize(path.bezierNodes);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Mirror H', Icons.flip_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.mirror(path.bezierNodes, horizontal: true);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Reverse', Icons.swap_horiz_rounded, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                path.bezierNodes = BezierEngine.reverse(path.bezierNodes);
                path.bezierPoints = path.bezierNodes.map((node) => node.anchor).toList();
              });
            }),
            _contextTool('Toggle corner', Icons.rounded_corner, () {
              final path = selected;
              if (path == null || path.kind != LayerKind.bezier || path.bezierPoints.isEmpty) return;
              _recordHistory();
              _updateToolPanel(() {
                if (path.bezierNodes.isEmpty) path.bezierNodes = BezierEngine.migrateAnchors(path.bezierPoints);
                final last = path.bezierNodes.last;
                final type = last.type == BezierNodeType.corner ? BezierNodeType.smooth : BezierNodeType.corner;
                path.bezierNodes[path.bezierNodes.length - 1] = last.copyWith(type: type,
                  inHandle: type == BezierNodeType.corner ? Offset.zero : last.inHandle,
                  outHandle: type == BezierNodeType.corner ? Offset.zero : last.outHandle);
              });
            }),
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval) ...[
              _contextTool('Compare', Icons.compare_rounded, showBezierComparison),
              _contextTool('Cancel trace', Icons.close_rounded, cancelBezierArtwork),
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
            ],
            _contextTool('Create logo', Icons.done_all, () {
              var path = selected;
              if (path == null || path.kind != LayerKind.bezier) add(LayerKind.bezier);
              path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isEmpty) {
                _updateToolPanel(() => path!.bezierPoints.addAll(const [Offset(.15,.5), Offset(.5,.15), Offset(.85,.5), Offset(.5,.85)]));
              }
            }),
            ]),
          )),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'shape' && layer != null && layer.kind == LayerKind.shape) {
      Widget shapeTypeButton(String type, IconData icon) {
        final isSelected = layer.shapeType == type;
        return SizedBox(
          width: 66,
          height: 34,
          child: OutlinedButton(
            onPressed: () {
              if (isSelected) return;
              _recordHistory();
              _updateToolPanel(() {
                layer.shapeType = type;
                layer.name = type;
              });
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              side: BorderSide(color: isSelected ? studioAccent : studioBorder),
              backgroundColor: isSelected
                  ? studioAccent.withValues(alpha: .14)
                  : studioSurface,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: isSelected ? studioAccent : studioMuted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    type,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.white : studioMuted,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      void applyShapeGradient(List<Color> colors) {
        if (colors.length < 2) return;
        _recordHistory();
        _updateToolPanel(() {
          layer.shapeGradientEnabled = true;
          layer.gradientConfig = null;
          layer.gradientStart = colors[0];
          layer.gradientEnd = colors[1];
          layer.gradientStartOpacity = colors[0].opacity;
          layer.gradientEndOpacity = colors[1].opacity;
          layer.color = colors[0];
        });
      }

      return Container(
        height: (MediaQuery.sizeOf(context).height * .30).clamp(174.0, 205.0),
        color: studioPanel,
        padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
        child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'SHAPE TOOLS',
                    style: TextStyle(
                      color: studioBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit shape details',
                  visualDensity: VisualDensity.compact,
                  onPressed: editShape,
                  icon: const Icon(Icons.tune, color: studioMuted, size: 18),
                ),
                IconButton(
                  tooltip: 'Duplicate shape',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => duplicateLayer(layer.id),
                  icon: const Icon(Icons.copy, color: studioMuted, size: 17),
                ),
                IconButton(
                  tooltip: 'Delete shape',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => deleteLayer(layer.id),
                  icon: const Icon(Icons.delete_outline, color: studioMuted, size: 18),
                ),
                IconButton(
                  tooltip: 'Close shape controls',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    inlineEditor = null;
                    showContextToolbar = false;
                  }),
                  icon: const Icon(Icons.close, color: studioMuted, size: 18),
                ),
              ],
            ),
            SizedBox(
              height: 38,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    shapeTypeButton('Rectangle', Icons.crop_square),
                    const SizedBox(width: 5),
                    shapeTypeButton('Circle', Icons.circle_outlined),
                    const SizedBox(width: 5),
                    shapeTypeButton('Triangle', Icons.change_history),
                    const SizedBox(width: 5),
                    shapeTypeButton('Star', Icons.star_outline),
                    const SizedBox(width: 5),
                    shapeTypeButton('Polygon', Icons.hexagon_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Tooltip(
                  message: 'Open Color Theory',
                  child: Material(
                    color: layer.color.withValues(alpha: .18),
                    shape: const CircleBorder(side: BorderSide(color: studioBorder)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _showWheelColorPicker(
                        initialColor: layer.color,
                        onColor: (color) {
                          _recordHistory();
                          _updateToolPanel(() {
                            layer.color = color;
                            layer.shapeGradientEnabled = false;
                            layer.gradientConfig = null;
                          });
                        },
                        onGradient: applyShapeGradient,
                      ),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: layer.color,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white70, width: 1.3),
                            ),
                            child: const Align(
                              alignment: Alignment.bottomRight,
                              child: Icon(Icons.colorize, size: 10, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showColorStudio(
                      initialColor: layer.gradientStart,
                      startWithGradient: true,
                      onColor: (color) {
                        _recordHistory();
                        _updateToolPanel(() {
                          layer.color = color;
                          layer.shapeGradientEnabled = false;
                          layer.gradientConfig = null;
                        });
                      },
                      onGradient: applyShapeGradient,
                    ),
                    icon: const Icon(Icons.gradient, size: 16),
                    label: const Text('Gradient', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openAdvancedGradientEditor(layer),
                    icon: const Icon(Icons.tune, size: 16),
                    label: const Text('Advanced', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(
                  width: 48,
                  child: Text('Radius', style: TextStyle(color: studioMuted, fontSize: 10)),
                ),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 56,
                    divisions: 28,
                    value: layer.shapeRadius.clamp(0, 56).toDouble(),
                    onChangeStart: (_) => _recordHistory(),
                    onChanged: (value) => _updateToolPanel(() => layer.shapeRadius = value),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    '${layer.shapeRadius.round()} px',
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _recordHistory();
                    _updateToolPanel(() {
                      layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3;
                    });
                  },
                  icon: Icon(
                    layer.shapeStrokeWidth > 0 ? Icons.border_clear : Icons.border_outer,
                    size: 14,
                  ),
                  label: Text(
                    layer.shapeStrokeWidth > 0 ? 'Outline on' : 'Outline',
                    style: const TextStyle(fontSize: 9),
                  ),
                ),
                const SizedBox(width: 7),
                const Text('Opacity', style: TextStyle(color: studioMuted, fontSize: 9)),
                Expanded(
                  child: Slider(
                    min: 0,
                    max: 1,
                    divisions: 20,
                    value: layer.opacity.clamp(0, 1).toDouble(),
                    onChangeStart: (_) => _recordHistory(),
                    onChanged: (value) => _updateToolPanel(() => layer.opacity = value),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${(layer.opacity * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                  ),
                ),
              ],
            ),
          ],
        )),
      );
    }

    if (inlineEditor == 'blend' && layer != null) {
      const modes = <String>['Normal','Multiply','Screen','Overlay','Darken','Lighten','Color Dodge','Color Burn','Hard Light','Soft Light','Difference','Exclusion','Hue','Saturation','Color','Luminosity'];
      return Container(height: 78, color: const Color(0xFF100B26),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(children: [
          const Icon(Icons.layers_outlined, color: studioBlue, size: 20),
          const SizedBox(width: 7),
          const Text('Blend', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(width: 7),
          Expanded(child: DropdownButtonFormField<String>(
            value: modes.contains(layer.blendModeName) ? layer.blendModeName : 'Normal',
            isExpanded: true, dropdownColor: studioPanel,
            style: const TextStyle(color: Colors.white, fontSize: 11),
            decoration: const InputDecoration(labelText: 'Mode', isDense: true, labelStyle: TextStyle(color: Colors.white60, fontSize: 10)),
            items: modes.map((mode) => DropdownMenuItem(value: mode, child: Text(mode))).toList(),
            onChanged: (mode) { if (mode == null) return; _recordHistory(); _updateToolPanel(() => layer.blendModeName = mode); },
          )),
          const SizedBox(width: 6),
          OutlinedButton.icon(
            onPressed: () => _showColorStudio(initialColor: layer.blendColor, onColor: (color) {
              _recordHistory(); _updateToolPanel(() => layer.blendColor = color);
            }),
            icon: const Icon(Icons.palette_outlined, size: 14),
            label: const Text('Tint', style: TextStyle(fontSize: 10)),
          ),
          closeEditor(),
        ]),
      );
    }

    if (inlineEditor == 'colour' && layer != null) {
      void applySolidColor(Color colour) {
        _recordHistory();
        _updateToolPanel(() {
          layer.color = colour;
          layer.gradientConfig = null;
          if (layer.kind == LayerKind.text || layer.kind == LayerKind.image || layer.kind == LayerKind.bezier) {
            layer.gradientEnabled = false;
          }
          // Images render solid transparency through the layer opacity
          // channel instead of tinting or destructively changing photo pixels.
          if (layer.kind == LayerKind.image) {
            layer.opacity = colour.opacity.clamp(0.0, 1.0).toDouble();
          }
          if (layer.kind == LayerKind.shape) layer.shapeGradientEnabled = false;
        });
      }

      void applyGradientColors(List<Color> colors) {
        if (colors.length < 2) return;
        _recordHistory();
        _updateToolPanel(() {
          layer.color = colors.first;
          layer.gradientConfig = null;
          layer.gradientStart = colors[0];
          layer.gradientEnd = colors[1];
          layer.gradientStartOpacity = colors[0].opacity;
          layer.gradientEndOpacity = colors[1].opacity;
          if (layer.kind == LayerKind.shape) {
            layer.shapeGradientEnabled = true;
          } else {
            layer.gradientEnabled = true;
          }
        });
      }

      return Container(
        height: 64,
        color: studioPanel,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            Tooltip(
              message: 'Open Color Theory',
              child: Material(
                color: layer.color.withValues(alpha: .18),
                shape: const CircleBorder(side: BorderSide(color: studioBorder)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _showWheelColorPicker(
                    initialColor: layer.color,
                    onColor: applySolidColor,
                    onGradient: applyGradientColors,
                  ),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: Container(
                        width: 23,
                        height: 23,
                        decoration: BoxDecoration(
                          color: layer.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70, width: 1.4),
                        ),
                        child: const Align(
                          alignment: Alignment.bottomRight,
                          child: Icon(Icons.colorize, size: 11, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showColorStudio(
                  initialColor: layer.gradientStart,
                  startWithGradient: true,
                  onColor: applySolidColor,
                  onGradient: applyGradientColors,
                ),
                icon: const Icon(Icons.gradient, size: 17),
                label: const Text('Gradient', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: const BorderSide(color: studioBorder),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openAdvancedGradientEditor(layer),
                icon: const Icon(Icons.tune, size: 17),
                label: const Text('Advanced', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  side: BorderSide(color: studioAccent.withValues(alpha: .65)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
            ),
            const SizedBox(width: 5),
            closeEditor(),
          ],
        ),
      );
    }

    if (activeTab == 1 && layer != null && layer.kind == LayerKind.text) {
      return _buildTextInspector(layer, closeEditor);
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, editText);
        } else {
          addTool('Edit text', Icons.edit, editText);
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          // Keep Font at the start of the horizontal toolbar so it is immediately
          // visible and reachable on narrow phone screens.
          addTool('Font', Icons.font_download_outlined, showFontLibrary);
          addTool(layer.bold ? 'Bold on' : 'Bold', Icons.format_bold, () {
            _recordHistory(); _updateToolPanel(() => layer.bold = !layer.bold);
          });
          addTool(layer.italic ? 'Italic on' : 'Italic', Icons.format_italic, () {
            _recordHistory(); _updateToolPanel(() => layer.italic = !layer.italic);
          });
          addTool('Size +', Icons.add, () {
            _recordHistory(); _updateToolPanel(() => layer.fontSize = (layer.fontSize + 2).clamp(12.0, 180.0).toDouble());
          });
          addTool('Size −', Icons.remove, () {
            _recordHistory(); _updateToolPanel(() => layer.fontSize = (layer.fontSize - 2).clamp(12.0, 180.0).toDouble());
          });
          addTool(layer.shadowEnabled ? 'Shadow on' : 'Shadow', Icons.blur_on, () {
            _recordHistory(); _updateToolPanel(() => layer.shadowEnabled = !layer.shadowEnabled);
          });
          addTool(layer.outlineWidth > 0 ? 'Stroke on' : 'Stroke', Icons.border_color, () {
            _recordHistory(); _updateToolPanel(() => layer.outlineWidth = layer.outlineWidth > 0 ? 0 : 2);
          });
          addTool(layer.gradientEnabled ? 'Gradient on' : 'Gradient', Icons.gradient, () {
            _recordHistory(); _updateToolPanel(() => layer.gradientEnabled = !layer.gradientEnabled);
          });
          addTool('Center', Icons.align_horizontal_center, () {
            _recordHistory(); _updateToolPanel(() { layer.x = .5; layer.y = .5; });
          });
          addTool('Uppercase', Icons.text_fields, () {
            _recordHistory(); _updateToolPanel(() => layer.uppercase = !layer.uppercase);
          });
          addTool(layer.backgroundEnabled ? 'Text BG on' : 'Text BG', Icons.format_color_fill, () {
            _recordHistory(); _updateToolPanel(() => layer.backgroundEnabled = !layer.backgroundEnabled);
          });
          addTool('Spacing +', Icons.space_bar, () {
            _recordHistory(); _updateToolPanel(() => layer.letterSpacing = (layer.letterSpacing + .5).clamp(-2.0, 20.0).toDouble());
          });
          addTool('Spacing −', Icons.compress, () {
            _recordHistory(); _updateToolPanel(() => layer.letterSpacing = (layer.letterSpacing - .5).clamp(-2.0, 20.0).toDouble());
          });
          addTool(layer.locked ? 'Unlock' : 'Lock', layer.locked ? Icons.lock_open : Icons.lock,
            () => toggleLayerLock(layer.id));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 2:
        for (final item in [
          ('Rectangle', Icons.crop_square), ('Circle', Icons.circle_outlined),
          ('Triangle', Icons.change_history), ('Star', Icons.star_outline), ('Polygon', Icons.hexagon_outlined),
        ]) {
          addTool(item.$1, item.$2, () => addShape(item.$1));
        }
        if (layer != null && layer.kind == LayerKind.shape) {
          addTool('Shape settings', Icons.tune, () => setState(() => inlineEditor = 'shape'));
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));

          addTool('Flip', Icons.flip, () => _updateToolPanel(() => layer.flipHorizontal = !layer.flipHorizontal));
          addTool('Brighten', Icons.brightness_high, () => _updateToolPanel(() => layer.brightness = (layer.brightness + .1).clamp(-1.0, 1.0).toDouble()));
          addTool('Dim', Icons.brightness_low, () => _updateToolPanel(() => layer.brightness = (layer.brightness - .1).clamp(-1.0, 1.0).toDouble()));
        }
        break;
      case 4:
        addTool('Select all', Icons.select_all, () {
          setState(() => selectedIds..clear()..addAll(layers.map((item) => item.id)));
        });
        if (layer != null) {
          addTool(layer.locked ? 'Unlock' : 'Lock', layer.locked ? Icons.lock_open : Icons.lock,
            () => toggleLayerLock(layer.id));
          addTool('Forward', Icons.flip_to_front, () => changeLayerOrder(layer.id, -1));
          addTool('Backward', Icons.flip_to_back, () => changeLayerOrder(layer.id, 1));
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        // Keep Blend and Eraser easy to discover in the More tools panel,
        // regardless of whether the selected object is text, a shape, or an image.
        if (layer != null) {
          addTool('Blend', Icons.layers_outlined, () => setState(() => inlineEditor = 'blend'));
          addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
        }
        // Put Canvas size first so it is reachable without horizontal scrolling.
        addTool('Account', Icons.account_circle_outlined, _openAccountSettings);
        addTool('Image size', Icons.aspect_ratio, _openCanvasSizeTool);
        addTool('VELTRIX LABS', Icons.science_outlined, _openVeltrixLabs);
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, openTextTool);
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import image', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
        addTool('Image filters', Icons.filter_vintage_rounded, () {
          final image = selected;
          if (image == null || image.kind != LayerKind.image) {
            toast('Select an image layer to use image filters.');
            return;
          }
          _updateToolPanel(() => image.imageFilter =
            image.imageFilter == 'Original' ? 'Mono' :
            image.imageFilter == 'Mono' ? 'Warm' :
            image.imageFilter == 'Warm' ? 'Cool' :
            image.imageFilter == 'Cool' ? 'Vintage' : 'Original');
        });
        addTool('Blur effect', Icons.blur_on_rounded, () {
          final image = selected;
          if (image == null || image.kind != LayerKind.image) {
            toast('Select an image layer to adjust blur.');
            return;
          }
          _updateToolPanel(() => image.blur = image.blur >= 12 ? 0 : image.blur + 2);
        });
        addTool('Opacity', Icons.opacity_rounded, () {
          final item = selected;
          if (item == null) { toast('Select an object first.'); return; }
          _updateToolPanel(() => item.opacity = item.opacity <= .2 ? 1 : item.opacity - .2);
        });
        addTool('Flip horizontal', Icons.flip_rounded, () {
          final item = selected;
          if (item == null) { toast('Select an object first.'); return; }
          _updateToolPanel(() => item.flipHorizontal = !item.flipHorizontal);
        });
        break;
      default:
        for (final name in ['Ivory', 'Midnight', 'Sunset', 'Ocean', 'Violet']) {
          addTool(name, Icons.palette_outlined, () => _updateToolPanel(() {
            canvasBackgroundColors = switch (name) {
              'Midnight' => [const Color(0xFF111827), const Color(0xFF273449)],
              'Sunset' => [const Color(0xFFFF8066), const Color(0xFFFFC857)],
              'Ocean' => [const Color(0xFF123C69), const Color(0xFF2A9D8F)],
              'Violet' => [const Color(0xFF42275A), const Color(0xFF734B6D)],
              _ => [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)],
            };
          }));
        }
        addTool('Square', Icons.crop_square, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1080; }));
        addTool('Portrait', Icons.crop_portrait, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1350; }));
        addTool('Story', Icons.phone_android, () => _updateToolPanel(() { canvasWidth = 1080; canvasHeight = 1920; }));
        break;
    }
    // Universal selected-object action: keep Eraser visible in the contextual shelf
    // regardless of whether the active object is text, a shape, or an image.
    if (layer != null) {
      addTool('Eraser', Icons.auto_fix_high_rounded, () => _openEraser(layer.id));
    }
    if (layer != null && !layer.locked) {
      addTool('Rotate', Icons.rotate_right_rounded, () {
        _recordHistory();
        setState(() => layer.rotation += math.pi / 12);
      });
    }
    final toolTitle = switch (activeTab) {
      0 => 'CANVAS TOOLS', 1 => 'TEXT TOOLS', 2 => 'SHAPE TOOLS',
      3 => 'IMAGE TOOLS', 4 => 'LAYER TOOLS', 5 => 'ADVANCED TOOLS',
      _ => 'DESIGN TOOLS',
    };
    return Container(
      // Keep the text shelf's viewport reservation while its object is
      // deselected; otherwise the artboard jumps vertically by 35 px.
      height: activeTab == 1 ? 154 : 84,
      decoration: const BoxDecoration(
        color: Color(0xFF08051B),
        border: Border(top: BorderSide(color: Color(0xFF352126)), bottom: BorderSide(color: Color(0xFF352126))),
      ),
      child: Column(children: [
        SizedBox(height: 21, child: Padding(
          padding: const EdgeInsets.only(left: 13, right: 4),
          child: Row(children: [
            Expanded(child: Text(toolTitle, style: const TextStyle(
              color: Color(0xFFD84A55), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4))),
            closeEditor(),
          ]),
        )),
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Row(children: actions),
        )),
      ]),
    );
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, size) {
    if (_showWelcome) return _buildWelcomeScreen(context, size.maxWidth);
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Stack(children: [
      Column(children: [
      if (desktop)
        _TopToolbar(
          onAdd: showAddMenu,
          onSave: importImage,
          onSaveProject: showSaveMenu,
          onShare: showShareMenu,
          onText: openTextTool,
          onQuotes: addQuoteText,
          onFonts: showFontLibrary,
          onMore: showMoreTools,
          onUndo: undo,
          onRedo: redo,
          onDelete: selected == null ? null : () => deleteLayer(selectedId),
          zoom: zoom,
          zoomMode: zoomMode,
          onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
          onZoomIn: () => _updateCanvasZoom(zoom + .1),
          onZoomOut: () => _updateCanvasZoom(zoom - .1),
          onZoomReset: resetCanvasZoom,
          onGrid: () => setState(() => grid = !grid),
          onLayers: showLayers,
        )
      else
        AnimatedSize(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: ClipRect(child: Align(
            heightFactor: _focusMode ? 0 : 1,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeInOutCubic,
              offset: _focusMode ? const Offset(-1, 0) : Offset.zero,
              child: _TopToolbar(
                onAdd: showAddMenu,
                onSave: importImage,
                onSaveProject: showSaveMenu,
                onShare: showShareMenu,
                onText: openTextTool,
                onQuotes: addQuoteText,
                onFonts: showFontLibrary,
                onMore: showMoreTools,
                onUndo: undo,
                onRedo: redo,
                onDelete: selected == null ? null : () => deleteLayer(selectedId),
                zoom: zoom,
                zoomMode: zoomMode,
                onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
                onZoomIn: () => _updateCanvasZoom(zoom + .1),
                onZoomOut: () => _updateCanvasZoom(zoom - .1),
                onZoomReset: resetCanvasZoom,
                onGrid: () => setState(() => grid = !grid),
                onLayers: showLayers,
              ),
            ),
          )),
        ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onClearSelection: clearCanvasSelection, onDragSelect: selectLayer, onZoomStart: _beginCanvasZoom, onZoomScaleUpdate: _applyCanvasZoomScale, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onWidthResize: stretchLayerWidth, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 270, child: _DesktopLayers(
              layers: layers, selectedId: selectedId, onSelect: openSelectedTools,
              onReorder: _reorderLayers,
              onVisibility: (id) { final item = layers.firstWhere((layer) => layer.id == id); _recordHistory(); setState(() => item.visible = !item.visible); },
              onLock: toggleLayerLock, onDuplicate: duplicateLayer, onDelete: deleteLayer,
            )),
          ])
        : Stack(
            fit: StackFit.expand,
            children: [
              Row(children: [
                // Animate the rail's layout width to zero in focus mode so
                // the canvas receives the released space. Canvas coordinates
                // and layer data are untouched; only the viewport is resized.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeInOutCubic,
                  width: _mobileRailHidden ? 0 : 60,
                  child: _mobileRailHidden
                      ? const SizedBox.shrink()
                      : _MobileToolRail(
                          hidden: false,
                          onToggleVisibility: () => setState(() => _mobileRailHidden = true),
                          onText: openTextTool,
                          onShape: openShapeTool,
                          onImage: openImageTool,
                          onMore: showMoreTools,
                        ),
                ),
                Expanded(
                  child: _CanvasArea(
                    repaintKey: canvasKey,
                    layers: layers,
                    selectedId: exportingCanvas ? -1 : selectedId,
                    zoom: zoom,
                    zoomMode: zoomMode,
                    grid: grid && !exportingCanvas,
                    backgroundColors: canvasBackgroundColors,
                    backgroundImageData: canvasBackgroundImageData,
                    canvasWidth: canvasWidth,
                    canvasHeight: canvasHeight,
                    onSelect: openSelectedTools,
                    onClearSelection: clearCanvasSelection,
                    onDragSelect: selectLayer,
                    onZoomStart: _beginCanvasZoom,
                    onZoomScaleUpdate: _applyCanvasZoomScale,
                    onMove: moveLayer,
                    onMoveStart: _recordHistory,
                    onMoveEnd: endLayerMove,
                    onResize: resizeLayer,
                    onWidthResize: stretchLayerWidth,
                    onRotate: rotateLayer,
                    verticalGuideX: exportingCanvas ? null : verticalGuideX,
                    horizontalGuideY: exportingCanvas ? null : horizontalGuideY,
                  ),
                ),
              ]),
              // Keep the transparent toggle at the exact same screen
              // position while the rail is collapsed. It floats over the
              // expanded canvas without reserving any layout width.
              if (_mobileRailHidden)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 60,
                  child: _MobileToolRail(
                    hidden: true,
                    onToggleVisibility: () => setState(() => _mobileRailHidden = false),
                    onText: openTextTool,
                    onShape: openShapeTool,
                    onImage: openImageTool,
                    onMore: showMoreTools,
                  ),
                ),
            ],
          )),
      if (!desktop)
        AnimatedSize(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.bottomCenter,
          child: ClipRect(child: Align(
            heightFactor: _focusMode ? 0 : 1,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeInOutCubic,
              offset: _focusMode ? const Offset(-1, 0) : Offset.zero,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (showContextToolbar) _buildContextToolbar(),
                _BottomBar(
                  active: activeTab,
                  onTap: _openToolPanel,
                  onProjects: openProject,
                  onToggleFocus: _toggleFocusMode,
                ),
              ]),
            ),
          )),
        ),
        if (!desktop) const HarmonyAdsBanner(),
      ]),
      // The mobile top-right LAYERS action toggles this overlay. The state
      // previously changed, but the panel was never added to the active Stack.
      if (!desktop && layersPanelOpen) _buildFloatingLayersPanel(),
      if (_focusMode)
        Positioned(bottom: 18, left: 0, right: 0,
          child: Center(child: _FloatingFocusButton(onTap: _toggleFocusMode))),
    ])));
  });
  }
}

class _VeltrixWelcomeMarkPainter extends CustomPainter {
  const _VeltrixWelcomeMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = const LinearGradient(colors: [Color(0xFFE34B55), Color(0xFFA51C2B), Color(0xFF7A1420), Color(0xFFD13A49)]).createShader(rect);
    final v = Path()
      ..moveTo(size.width * .20, size.height * .12)
      ..lineTo(size.width * .38, size.height * .12)
      ..lineTo(size.width * .50, size.height * .88)
      ..lineTo(size.width * .62, size.height * .12)
      ..lineTo(size.width * .80, size.height * .12);
    canvas.drawPath(v, Paint()..shader = gradient..style = PaintingStyle.stroke..strokeWidth = size.width * .035..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round);
    final infinity = Path()
      ..moveTo(size.width * .50, size.height * .54)
      ..cubicTo(size.width * .31, size.height * .24, size.width * .09, size.height * .34, size.width * .09, size.height * .54)
      ..cubicTo(size.width * .09, size.height * .80, size.width * .32, size.height * .83, size.width * .50, size.height * .54)
      ..cubicTo(size.width * .68, size.height * .25, size.width * .91, size.height * .34, size.width * .91, size.height * .54)
      ..cubicTo(size.width * .91, size.height * .80, size.width * .68, size.height * .83, size.width * .50, size.height * .54);
    canvas.drawPath(infinity, Paint()..shader = gradient..style = PaintingStyle.stroke..strokeWidth = size.width * .045..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }
  @override
  bool shouldRepaint(covariant _VeltrixWelcomeMarkPainter oldDelegate) => false;
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onQuotes, required this.onFonts, required this.onMore,
    required this.onSaveProject, required this.onUndo, required this.onRedo, required this.onDelete, required this.zoom, required this.zoomMode,
    required this.onZoomModeToggle, required this.onZoomIn, required this.onZoomOut, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onSaveProject, onShare, onText, onQuotes, onFonts, onMore, onUndo, onRedo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle, onZoomIn, onZoomOut, onZoomReset;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth <= 430;
    final shortScreen = MediaQuery.sizeOf(context).height <= 620;
    // On phones, divide the available width evenly between all seven actions.
    // This keeps MORE flush with the right edge instead of leaving a dead gap.
    final headerActionWidth = compact ? null : 76.0;
    return Container(
      height: shortScreen ? 68 : MediaQuery.sizeOf(context).height <= 800 ? 126 : compact ? 132 : 136,
      decoration: const BoxDecoration(
        color: Color(0xFF08090B),
        border: Border(bottom: BorderSide(color: Color(0xFF292326), width: 1)),
      ),
      child: Column(children: [
        SizedBox(
          height: shortScreen ? 36 : MediaQuery.sizeOf(context).height <= 800 ? 62 : compact ? 66 : 68,
          child: LayoutBuilder(builder: (context, constraints) {
            final actionWidth = headerActionWidth ?? constraints.maxWidth / 7;
            return SizedBox(
              width: constraints.maxWidth,
              child: Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                  _headerAction('NEW', Icons.add_rounded, onAdd, tooltip: 'Add', width: actionWidth),
                  _headerAction('IMPORT', Icons.file_download_outlined, onSave, tooltip: 'Import image', width: actionWidth),
                  _headerAction('SHARE', Icons.share_outlined, onShare, tooltip: 'Share / export', width: actionWidth),
                  _headerAction('QUOTES', Icons.format_quote_rounded, onQuotes, tooltip: 'Add quote', width: actionWidth),
                  _headerAction('TEXT', Icons.text_fields_rounded, onText, active: true, tooltip: 'Text', width: actionWidth),
                  _headerAction('FONT', Icons.text_fields_outlined, onFonts, tooltip: 'Font Library', width: actionWidth),
                  _headerAction('MORE', Icons.more_horiz_rounded, onMore, tooltip: 'More tools', width: actionWidth),
                ]),
            );
          }),
        ),
        Container(height: 1, color: const Color(0xFF242124)),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          // Give the zoom controls a genuinely wider, dedicated area.
          // The previous equal sixth-width cell forced FittedBox to shrink
          // the whole group, making the controls look unchanged on phones.
          final zoomWidth = constraints.maxWidth * .34;
          final actionWidth = (constraints.maxWidth - zoomWidth) / 5;
          return SizedBox(
            width: constraints.maxWidth,
            child: Row(children: [
              _secondaryAction('SAVE', Icons.save_outlined, onSaveProject, width: actionWidth),
              _secondaryAction('UNDO', Icons.undo_rounded, onUndo, width: actionWidth),
              _secondaryAction('REDO', Icons.redo_rounded, onRedo, width: actionWidth),
              SizedBox(
                width: zoomWidth,
                height: double.infinity,
                child: Center(
                  // Keep the zoom controls visually prominent, but scale the
                  // group down only when a very narrow phone/test viewport
                  // cannot fit all three controls inside its equal-width cell.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: 'Zoom out',
                        onPressed: onZoomOut,
                        icon: const Icon(Icons.remove, color: Color(0xFFBFC0C5), size: 26),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 30, height: 48),
                      ),
                      Tooltip(
                        message: zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
                        child: InkWell(
                          onTap: onZoomModeToggle,
                          onLongPress: onZoomReset,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                            child: Text(
                              '${(zoom * 100).round()}%',
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Return canvas to 100%',
                        onPressed: onZoomReset,
                        icon: const Icon(Icons.zoom_out_map_rounded, color: Color(0xFFBFC0C5), size: 21),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 26, height: 48),
                      ),
                      IconButton(
                        tooltip: 'Zoom in',
                        onPressed: onZoomIn,
                        icon: const Icon(Icons.add, color: Color(0xFFE34B55), size: 26),
                        visualDensity: VisualDensity.standard,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(width: 30, height: 48),
                      ),
                    ]),
                  ),
                ),
              ),
              _secondaryAction('GRID', Icons.grid_on_rounded, onGrid, width: actionWidth),
              _secondaryAction('LAYERS', Icons.layers_outlined, onLayers, width: actionWidth),
            ]),
          );
        })),
      ]),
    );
  }

  Widget _headerAction(String label, IconData icon, VoidCallback action, {
    bool active = false, String? tooltip, required double width,
  }) => Tooltip(message: tooltip ?? label, child: InkWell(onTap: action, child: Container(
      width: width, height: double.infinity,
      decoration: BoxDecoration(
        color: active ? const Color(0x22D93448) : Colors.transparent,
        border: Border(left: BorderSide(color: const Color(0xFF29272A), width: .7),
          bottom: active ? const BorderSide(color: Color(0xFFE34B55), width: 2) : BorderSide.none),
      ),
      child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 23, color: active ? const Color(0xFFFF5968) : const Color(0xFFE6E2E4)),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(fontSize: 8, letterSpacing: .6,
          color: active ? const Color(0xFFFF5968) : const Color(0xFFE6E2E4))),
      ]))),
    )));

  Widget _secondaryAction(String label, IconData icon, VoidCallback action, {required double width}) {
    final tooltip = switch (label) {
      'SAVE' => 'Save project', 'UNDO' => 'Undo', 'REDO' => 'Redo',
      'GRID' => 'Grid', 'LAYERS' => 'Layers panel', _ => label,
    };
    return SizedBox(width: width, child: Tooltip(message: tooltip, child: InkWell(onTap: action, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 19, color: const Color(0xFFE34B55)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 7, color: Color(0xFFB9B3B7), letterSpacing: .4)),
    ]))))));
  }

}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  MemoryImage? _provider;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadImage(widget.imageData);
  }

  Future<void> _loadImage(String data) async {
    final generation = ++_loadGeneration;
    // Tiny thumbnails and test/sample images decode immediately; larger
    // imported assets are decoded away from the UI isolate.
    if (data.length <= 512 * 1024) {
      try {
        _provider = MemoryImage(base64Decode(data));
      } catch (_) {
        _provider = null;
      }
      return;
    }
    try {
      final bytes = await compute(_decodeBase64Image, data,
        debugLabel: 'Decode canvas background bytes');
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _provider = MemoryImage(bytes));
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _provider = null);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) _loadImage(widget.imageData);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) return const SizedBox.expand();
    return RepaintBoundary(
      child: Image(
        key: const ValueKey('veltrix-locked-canvas-background'),
        image: provider,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.onZoomStart, required this.onZoomScaleUpdate, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onClearSelection, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onWidthResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final ValueChanged<ScaleStartDetails> onZoomStart;
  final ValueChanged<ScaleUpdateDetails> onZoomScaleUpdate;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
  final int canvasWidth;
  final int canvasHeight;
  final ValueChanged<int> onSelect;
  final VoidCallback onClearSelection;
  final ValueChanged<int> onDragSelect;
  final void Function(int, Offset, double) onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final double? verticalGuideX;
  final double? horizontalGuideY;
  final void Function(int, double, double, double) onResize;
  final void Function(int, double, double) onWidthResize;
  final void Function(int, double) onRotate;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final aspect = canvasWidth / canvasHeight;
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasArtwork = RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 0)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen, canvasZoom: zoom,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 // The layer reports global pointer movement converted back
                 // into unscaled artboard pixels. Do not apply the canvas
                 // aspect ratio or object transform a second time here.
                 onMove: (delta) => onMove(layer.id, delta, side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta, side, canvasHeightOnScreen),
                 onWidthResize: (delta) => onWidthResize(layer.id, delta, side),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ));
    final scaledCanvasArtwork = Transform.scale(
      scale: zoom,
      alignment: Alignment.center,
      child: canvasArtwork,
    );
    return Container(
       color: studioDark,
      // The viewport stays fixed. Only the artboard scales around its centre;
      // no pan or translation can move the editor while zooming.
      child: zoomMode
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: onZoomStart,
            onScaleUpdate: onZoomScaleUpdate,
            child: ClipRect(child: Stack(
              alignment: Alignment.center,
              children: [scaledCanvasArtwork],
            )),
          )
        : GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onClearSelection,
            // Preserve the zoomed artboard when returning to object editing.
            child: ClipRect(child: Stack(
              alignment: Alignment.center,
              children: [scaledCanvasArtwork],
            )),
          ),
    );
  });
}

class _CapturedResizeHandle extends StatefulWidget {
  const _CapturedResizeHandle({
    super.key,
    required this.onStart,
    required this.onDelta,
    required this.onEnd,
    required this.child,
  });

  final VoidCallback onStart;
  final ValueChanged<Offset> onDelta;
  final VoidCallback onEnd;
  final Widget child;

  @override
  State<_CapturedResizeHandle> createState() => _CapturedResizeHandleState();
}

class _CapturedResizeHandleState extends State<_CapturedResizeHandle> {
  int? _activePointer;
  Offset? _lastGlobalPosition;

  // Keep routing the active pointer globally after the initial hit. The
  // handle can move as its layer is resized, and the finger can leave its
  // hit area; neither should interrupt the current drag.
  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _lastGlobalPosition = event.position;
    GestureBinding.instance.pointerRouter.addRoute(
      event.pointer, _handleRoutedPointerEvent,
    );
    widget.onStart();
  }

  void _handleRoutedPointerEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (event is PointerMoveEvent) {
      final previous = _lastGlobalPosition;
      if (previous != null) widget.onDelta(event.position - previous);
      _lastGlobalPosition = event.position;
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _finishPointer(event.pointer);
    }
  }

  void _finishPointer(int pointer) {
    if (pointer != _activePointer) return;
    GestureBinding.instance.pointerRouter.removeRoute(
      pointer, _handleRoutedPointerEvent,
    );
    _activePointer = null;
    _lastGlobalPosition = null;
    widget.onEnd();
  }

  @override
  void dispose() {
    final pointer = _activePointer;
    if (pointer != null) {
      GestureBinding.instance.pointerRouter.removeRoute(
        pointer, _handleRoutedPointerEvent,
      );
      _activePointer = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _handlePointerDown,
        // Keep a local release fallback as well as the global route. Some
        // platforms deliver the terminal event through the hit-test path
        // while the handle is rebuilding during a resize.
        onPointerUp: (event) => _finishPointer(event.pointer),
        onPointerCancel: (event) => _finishPointer(event.pointer),
        child: widget.child,
      ),
    );
  }
}

/// Retains the decoded frame across editor rebuilds (including every drag tick).
/// Image.memory creates a new MemoryImage provider on each build; without
/// gapless playback that can briefly clear the old frame while the new provider
/// resolves, making a dragged image appear to disappear and then return.
class _CanvasLayerImage extends StatefulWidget {
  const _CanvasLayerImage({super.key, required this.imageData});

  final String imageData;

  @override
  State<_CanvasLayerImage> createState() => _CanvasLayerImageState();
}

class _CanvasLayerImageState extends State<_CanvasLayerImage> {
  MemoryImage? _provider;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadImage(widget.imageData);
  }

  Future<void> _loadImage(String data) async {
    final generation = ++_loadGeneration;
    if (data.length <= 512 * 1024) {
      try {
        _provider = MemoryImage(base64Decode(data));
      } catch (_) {
        _provider = null;
      }
      return;
    }
    try {
      final bytes = await compute(_decodeBase64Image, data,
        debugLabel: 'Decode canvas image bytes');
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _provider = MemoryImage(bytes));
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _provider = null);
      }
    }
  }

  @override
  void didUpdateWidget(covariant _CanvasLayerImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) _loadImage(widget.imageData);
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return const SizedBox(width: 160, height: 160,
        child: ColoredBox(color: Color(0xFFE7E7E7)));
    }
    return Image(
      image: provider,
      width: 160,
      height: 160,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

class _CanvasLayerPanDetector extends StatefulWidget {
  const _CanvasLayerPanDetector({required this.child, required this.onTap, required this.onStart, required this.onUpdate, required this.onEnd});
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  State<_CanvasLayerPanDetector> createState() => _CanvasLayerPanDetectorState();
}

class _CanvasLayerPanDetectorState extends State<_CanvasLayerPanDetector> {
  Offset? _lastGlobalPosition;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onPanStart: (details) {
      _lastGlobalPosition = details.globalPosition;
      widget.onStart();
    },
    onPanUpdate: (details) {
      final current = details.globalPosition;
      final previous = _lastGlobalPosition;
      if (previous != null) widget.onUpdate(current - previous);
      _lastGlobalPosition = current;
    },
    onPanEnd: (_) {
      _lastGlobalPosition = null;
      widget.onEnd();
    },
    onPanCancel: () {
      _lastGlobalPosition = null;
      widget.onEnd();
    },
    child: widget.child,
  );
}

class DesignCanvasLayer extends StatelessWidget {
  const DesignCanvasLayer({super.key, required this.layer, required this.selected, required this.canvasSide, required this.canvasHeight, this.canvasZoom = 1, required this.onTap, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onWidthResize, required this.onRotate});
  final DesignLayer layer;
  final bool selected;
  final double canvasSide;
  final double canvasHeight;
  final double canvasZoom;
  final VoidCallback onTap;
  final VoidCallback onDragSelect;
  final ValueChanged<Offset> onMove;
  final VoidCallback onMoveStart;
  final VoidCallback onMoveEnd;
  final ValueChanged<double> onResize;
  final ValueChanged<double> onWidthResize;
  final ValueChanged<double> onRotate;

  @override
  Widget build(BuildContext context) {
    Widget content;
    Size? textContentSize;
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, subpaths: layer.bezierSubpaths, nodes: layer.bezierNodes, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth, edgeSmooth: layer.bezierEdgeSmooth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, cornerRadius: layer.shapeRadius, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, gradientConfig: layer.gradientConfig, blendModeName: layer.shapeBlendMode)));
    } else if (layer.kind == LayerKind.image) {
      final imageArtwork = layer.imageData == null
        ? Container(width: 120, height: 90, color: const Color(0xFFE7E7E7),
            child: const Icon(Icons.add_photo_alternate_outlined, color: Colors.black45, size: 38))
        : ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0),
            child: ColorFiltered(colorFilter: _imageFilter(layer.imageFilter),
              child: ColorFiltered(colorFilter: _adjustmentFilter(layer.brightness, layer.contrast, layer.saturation),
                child: _CanvasLayerImage(key: ValueKey('canvas-image-${layer.id}'), imageData: layer.imageData!))));
      content = Container(
        padding: EdgeInsets.all(layer.backgroundStrokeWidth),
        decoration: BoxDecoration(
          color: layer.backgroundStrokeWidth > 0 && !layer.backgroundStrokeGradientEnabled
            ? layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0, 1)) : Colors.transparent,
          gradient: layer.backgroundStrokeWidth > 0 && layer.backgroundStrokeGradientEnabled
            ? LinearGradient(colors: [
                layer.backgroundStrokeGradientStart.withValues(alpha: layer.backgroundStrokeGradientStart.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                layer.backgroundStrokeGradientEnd.withValues(alpha: layer.backgroundStrokeGradientEnd.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
              ]) : null,
          boxShadow: layer.shadowEnabled ? [BoxShadow(
            color: (layer.shadowGradientEnabled ? layer.shadowGradientStart : layer.shadowColor).withValues(alpha: layer.shadowOpacity.clamp(0, 1)),
            blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null,
        ),
        child: layer.outlineWidth > 0 && layer.outlineGradientEnabled
          ? Container(
              padding: EdgeInsets.all(layer.outlineWidth),
              decoration: BoxDecoration(gradient: LinearGradient(colors: [
                layer.outlineGradientStart.withValues(alpha: layer.outlineGradientStart.opacity * layer.outlineOpacity.clamp(0, 1)),
                layer.outlineGradientEnd.withValues(alpha: layer.outlineGradientEnd.opacity * layer.outlineOpacity.clamp(0, 1)),
              ])),
              child: imageArtwork,
            )
          : Container(
              decoration: BoxDecoration(border: layer.outlineWidth > 0 ? Border.all(
                color: layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0, 1)),
                width: layer.outlineWidth) : null),
              child: imageArtwork,
            ),
      );
    } else {
      final displayText = layer.uppercase ? layer.text.toUpperCase() : layer.text;
      final textStyle = TextStyle(color: layer.color, fontSize: layer.fontSize,
        height: 1, fontWeight: layer.bold ? FontWeight.w800 : FontWeight.w400,
        fontStyle: layer.italic ? FontStyle.italic : FontStyle.normal,
        fontFamily: layer.fontFamily, letterSpacing: layer.letterSpacing,
        shadows: layer.shadowEnabled && !layer.shadowGradientEnabled ? [Shadow(color: layer.shadowColor.withValues(alpha: layer.shadowOpacity.clamp(0, 1)),
          blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null);
      final textPadding = 10.0 +
          (layer.backgroundEnabled ? layer.backgroundPadding * 2 : 0) +
          layer.backgroundStrokeWidth * 2;
      final textPainter = TextPainter(
        text: TextSpan(text: displayText, style: textStyle),
        textAlign: layer.textAlign,
        textDirection: Directionality.of(context),
      )..layout();
      // Match the resize handler's generous limit so text can be stretched
      // well beyond the artboard and then repositioned freely.
      final maxTextWidth = math.max(1.0, canvasSide * 4.0 - textPadding);
      final naturalTextWidth = textPainter.width;
      final textBoxWidth = (naturalTextWidth * layer.widthScale)
          .clamp(math.min(24.0, maxTextWidth), maxTextWidth).toDouble();
      // PixelLab-style text-box resizing: line width changes with the right
      // handle, allowing words to wrap instead of horizontally compressing.
      textPainter.layout(maxWidth: textBoxWidth);
      textContentSize = Size(textBoxWidth + textPadding, textPainter.height + textPadding);
      content = Container(padding: const EdgeInsets.all(5),
        foregroundDecoration: selected ? BoxDecoration(
          border: Border.all(color: studioBlue, width: 2),
          borderRadius: BorderRadius.circular(2),
        ) : null,
        child: Container(
          padding: layer.backgroundEnabled ? EdgeInsets.all(layer.backgroundPadding) : EdgeInsets.zero,
          decoration: (layer.backgroundEnabled || layer.backgroundStrokeWidth > 0) ? BoxDecoration(
            color: layer.backgroundEnabled ? layer.textBackgroundColor : Colors.transparent,
            borderRadius: BorderRadius.circular(layer.backgroundRadius),
            border: layer.backgroundStrokeWidth > 0 && !layer.backgroundStrokeGradientEnabled ? Border.all(
              color: layer.backgroundStrokeColor.withValues(alpha: layer.backgroundStrokeOpacity.clamp(0, 1)),
              width: layer.backgroundStrokeWidth) : null,
            gradient: layer.backgroundStrokeWidth > 0 && layer.backgroundStrokeGradientEnabled
              ? LinearGradient(colors: [
                  layer.backgroundStrokeGradientStart.withValues(alpha: layer.backgroundStrokeGradientStart.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                  layer.backgroundStrokeGradientEnd.withValues(alpha: layer.backgroundStrokeGradientEnd.opacity * layer.backgroundStrokeOpacity.clamp(0, 1)),
                ]) : null,
            boxShadow: layer.shadowEnabled ? [BoxShadow(color: (layer.shadowGradientEnabled ? layer.shadowGradientStart : layer.shadowColor).withValues(alpha: layer.shadowOpacity.clamp(0, 1)), blurRadius: layer.shadowBlur, offset: const Offset(3, 3))] : null,
          ) : null,
          child: SizedBox(width: textBoxWidth, height: textPainter.height,
            child: Stack(fit: StackFit.expand, children: [
            if (layer.shadowEnabled && layer.shadowGradientEnabled)
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(colors: [
                  layer.shadowGradientStart.withValues(alpha: layer.shadowGradientStart.opacity * layer.shadowOpacity.clamp(0, 1)),
                  layer.shadowGradientEnd.withValues(alpha: layer.shadowGradientEnd.opacity * layer.shadowOpacity.clamp(0, 1)),
                ]).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: layer.shadowBlur, sigmaY: layer.shadowBlur),
                  child: Transform.translate(
                    offset: const Offset(3, 3),
                    child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(color: Colors.white, shadows: null)),
                  ),
                ),
              ),
            if (layer.outlineWidth > 0 && layer.outlineGradientEnabled)
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(colors: [
                  layer.outlineGradientStart.withValues(alpha: layer.outlineGradientStart.opacity * layer.outlineOpacity.clamp(0, 1)),
                  layer.outlineGradientEnd.withValues(alpha: layer.outlineGradientEnd.opacity * layer.outlineOpacity.clamp(0, 1)),
                ]).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(
                  color: null, foreground: Paint()..style = PaintingStyle.stroke..color = Colors.white..strokeWidth = layer.outlineWidth)))
            else if (layer.outlineWidth > 0)
              Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(
                color: null, foreground: Paint()..style = PaintingStyle.stroke
                  ..strokeWidth = layer.outlineWidth..color = layer.outlineColor.withValues(alpha: layer.outlineOpacity.clamp(0, 1)))),
            if (layer.gradientEnabled)
              ShaderMask(shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0), StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1)])).createShader(bounds),
                blendMode: BlendMode.srcIn,
                child: Text(displayText, textAlign: layer.textAlign, style: textStyle.copyWith(color: Colors.white))),
            if (!layer.gradientEnabled) Text(displayText, textAlign: layer.textAlign, style: textStyle),
          ])),
        ));
    }

    // Image gradients tint the image without discarding its alpha silhouette;
    // Bezier gradients replace the path fill while preserving its geometry.
    if (layer.kind == LayerKind.image && layer.gradientEnabled) {
      content = ShaderMask(
        shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [
          StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
          StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
        ])).createShader(bounds),
        blendMode: BlendMode.modulate,
        child: content,
      );
    } else if (layer.kind == LayerKind.bezier && layer.gradientEnabled) {
      content = ShaderMask(
        shaderCallback: (bounds) => (layer.gradientConfig ?? StudioGradientConfig(stops: [
          StudioGradientStop(id: 'legacy-start', color: layer.gradientStart, position: 0),
          StudioGradientStop(id: 'legacy-end', color: layer.gradientEnd, position: 1),
        ])).createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: content,
      );
    }

    final Widget erasedContent = layer.eraseStrokes.isNotEmpty && layer.kind != LayerKind.image
        ? ClipPath(clipper: _LayerEraserClipper(layer.eraseStrokes), child: content)
        : content;
    final Widget layerContent = layer.blur > 0
        ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: layer.blur, sigmaY: layer.blur), child: erasedContent)
        : erasedContent;

    final isText = layer.kind == LayerKind.text;
    final textSize = textContentSize;
    // Keep the text layer's layout frame identical in selected and unselected
    // states. Selection controls are overlays inside this reserved frame, so
    // dismissing the nodes can never change the artwork's canvas coordinates.
    final layerLeft = isText && textSize != null
        ? layer.x * canvasSide - textSize.width / 2 - 27
        : layer.x * canvasSide;
    final layerTop = isText && textSize != null
        ? layer.y * canvasHeight - textSize.height / 2 - 32
        : layer.y * canvasHeight;

    final Widget selectionContent;
    if (isText && textSize != null) {
      selectionContent = Stack(
        key: layer.selectionBoundsKey,
        clipBehavior: Clip.none,
        children: [
          // This frame is always present, even when the selection nodes are
          // hidden. Its fixed padding prevents selected/unselected layout jumps.
          Padding(
            padding: const EdgeInsets.fromLTRB(27, 32, 27, 32),
            child: SizedBox(
              width: textSize.width,
              height: textSize.height,
              // Keep the body drag recognizer mounted before and after
              // selection. Selection is deferred until pan end so rebuilding
              // the selection handles cannot interrupt the active pointer.
              child: _CanvasLayerPanDetector(
                onTap: selected ? () {} : onTap,
                onStart: onMoveStart,
                onUpdate: (globalDelta) => onMove(
                  globalDragDeltaToCanvas(globalDelta, canvasZoom)),
                onEnd: () {
                  onMoveEnd();
                  if (!selected) onDragSelect();
                },
                child: layerContent,
              ),
            ),
          ),
          if (selected) ...[
            // Lower-left node scales the text uniformly from the corner.
            Positioned(left: 0, bottom: 18.5, width: 27, height: 27, child: GestureDetector(
              key: ValueKey('text-handle-resize-left-${layer.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              onPanStart: (_) => onMoveStart(),
              onPanUpdate: (details) => onResize((-details.delta.dx + details.delta.dy) * .7071),
              child: const _TextSelectionNode(),
            )),
            // The compact visible handle captures its pointer globally,
            // so the finger can leave the 27px node and still drag back cleanly.
            // Keep the resize grip comfortably inside the text frame so
            // it remains hit-testable on narrow phone canvases and can be
            // dragged in both directions without being clipped by the artboard.
            // Align the hit target with the text body's right edge, not
            // the outer selection frame, keeping it inside narrow phone canvases.
            Positioned(right: 27, top: 32, bottom: 32, width: 27,
              child: _CapturedResizeHandle(
                key: ValueKey('layer-handle-resize-right-${layer.id}'),
                onStart: onMoveStart,
                onDelta: (delta) => onWidthResize(globalDragDeltaToCanvas(delta, canvasZoom).dx),
                onEnd: onMoveEnd,
                child: Center(child: _TextSelectionNode(color: Color(0xFF36A9E8))),
              )),
            // Curved lower handle rotates around the text's actual centre.
            Positioned(left: 27, right: 27, bottom: 0, height: 32,
              child: _CanvasRotationHandle(
                key: ValueKey('text-handle-rotate-${layer.id}'),
                centerKey: layer.selectionBoundsKey,
                onPanStart: onMoveStart,
                onRotate: onRotate,
              )),
          ],
        ],
      );
    } else {
      selectionContent = Stack(
        key: layer.selectionBoundsKey,
        clipBehavior: Clip.none,
        children: [
          // The artwork body owns dragging; transform handles are
          // sibling hit targets and therefore keep their own gestures.
          _CanvasLayerPanDetector(
            onTap: selected ? () {} : onTap,
            onStart: onMoveStart,
            onUpdate: (globalDelta) => onMove(
              globalDragDeltaToCanvas(globalDelta, canvasZoom)),
            onEnd: () {
              onMoveEnd();
              if (!selected) onDragSelect();
            },
            child: content,
          ),
          if (selected) ...[
            // Same captured pointer tracking for images, shapes and Bezier.
            // Keep a generous touch target around each visible node. The
            // target is anchored to the transformed edge so it remains easy
            // to grab after repeated resize/reselect cycles on a phone.
            Positioned(
              // Compensate the handle's local offset as well as its size.
              // Counter-scaling alone kept the grip size fixed but caused its
              // centre to drift inward as widthScale increased, so the next
              // touch landed on the artwork instead of the visible edge.
              right: 22 / (layer.scale * layer.widthScale) - 22,
              top: 0, bottom: 0, width: 44,
              child: Transform.scale(
                // Keep the grab target a constant screen size while the
                // artwork stretches. The outer layer transforms still place
                // this grip exactly on the newly stretched right edge.
                // Transform.scale cannot combine scale with scaleX/scaleY.
                // Counter-scale each axis independently so the grip remains
                // a constant 44px touch target after repeated stretching.
                scaleX: 1 / (layer.scale * layer.widthScale),
                scaleY: 1 / layer.scale,
                child: _CapturedResizeHandle(
                  key: ValueKey('layer-handle-resize-right-${layer.id}'),
                  onStart: onMoveStart,
                  onDelta: (delta) => onWidthResize(
                    globalDragDeltaToCanvas(delta, canvasZoom).dx),
                  onEnd: onMoveEnd,
                  child: Center(child: _TransformHandle(icon: Icons.open_in_full_rounded)),
                ),
              )),
            Positioned(right: -16, bottom: -16,
              child: Transform.scale(
                // Transform.scale cannot combine scale with scaleX/scaleY.
                // Counter-scale each axis independently so the grip remains
                // a constant 44px touch target after repeated stretching.
                scaleX: 1 / (layer.scale * layer.widthScale),
                scaleY: 1 / layer.scale,
                child: SizedBox(width: 44, height: 44,
                  child: _CapturedResizeHandle(
                    key: ValueKey('layer-handle-resize-corner-${layer.id}'),
                    onStart: onMoveStart,
                    onDelta: (delta) => onResize(
                      globalDragDeltaToCanvas(delta, canvasZoom).dy),
                    onEnd: onMoveEnd,
                    child: Center(child: _TransformHandle(icon: Icons.open_in_full_rounded)),
                  )),
              )),
            Positioned(left: -7, top: -27, child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              onPanStart: (_) => onMoveStart(),
              onPanUpdate: (details) => onRotate(details.delta.dx * .012),
              child: _TransformHandle(icon: Icons.rotate_right_rounded))),
          ],
        ],
      );
    }

    // Give the transformed artwork a layout/hit-test box matching its
    // visible size. Flutter transforms paint outside the child's original
    // layout bounds, but ordinary proxy boxes can reject those outside taps.
    // Expanding this box keeps enlarged images, shapes, text and Bezier paths
    // draggable from anywhere on the visible artwork.
    final baseWidth = isText && textSize != null
        ? textSize.width + 54
        : layer.kind == LayerKind.image
            ? 160 + 2 * (layer.backgroundStrokeWidth + layer.outlineWidth)
            : layer.kind == LayerKind.shape ? 112.0 : 180.0;
    final baseHeight = isText && textSize != null
        ? textSize.height + 64
        : layer.kind == LayerKind.image
            ? 160 + 2 * (layer.backgroundStrokeWidth + layer.outlineWidth)
            : layer.kind == LayerKind.shape ? 112.0 : 180.0;
    final effectiveScaleX = layer.scale *
        (isText ? 1.0 : layer.widthScale).abs();
    final effectiveScaleY = layer.scale;
    final scaledWidth = baseWidth * effectiveScaleX;
    final scaledHeight = baseHeight * effectiveScaleY;
    final cosine = math.cos(layer.rotation).abs();
    final sine = math.sin(layer.rotation).abs();
    final hitWidth = cosine * scaledWidth + sine * scaledHeight;
    final hitHeight = sine * scaledWidth + cosine * scaledHeight;
    final centerX = layerLeft + baseWidth / 2;
    final centerY = layerTop + baseHeight / 2;

    return Positioned(
      key: ValueKey('canvas-layer-${layer.id}'),
      left: centerX - hitWidth / 2,
      top: centerY - hitHeight / 2,
      child: SizedBox(
        width: hitWidth,
        height: hitHeight,
        child: Opacity(
          opacity: layer.visible ? layer.opacity.clamp(0.0, 1.0) : 0,
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(
              layer.blendColor, _layerBlendMode(layer.blendModeName)),
            child: Center(
              child: Transform.rotate(
                angle: layer.rotation,
                child: Transform.scale(
                  scale: layer.scale,
                  child: Transform.scale(
                    scaleX: (isText ? 1.0 : layer.widthScale) *
                        (layer.flipHorizontal ? -1 : 1),
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: baseWidth,
                      height: baseHeight,
                      child: selectionContent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _SnapGuidePainter extends CustomPainter {
  const _SnapGuidePainter({this.vertical, this.horizontal});
  final double? vertical;
  final double? horizontal;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = studioAccent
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

class _TextSelectionNode extends StatelessWidget {
  const _TextSelectionNode({this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 27,
    height: 27,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFD7D7D7), width: 1),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
    ),
    child: null,
  );
}

class _CanvasRotationHandle extends StatefulWidget {
  const _CanvasRotationHandle({
    super.key,
    required this.centerKey,
    required this.onPanStart,
    required this.onRotate,
  });

  final GlobalKey centerKey;
  final VoidCallback onPanStart;
  final ValueChanged<double> onRotate;

  @override
  State<_CanvasRotationHandle> createState() => _CanvasRotationHandleState();
}

class _CanvasRotationHandleState extends State<_CanvasRotationHandle> {
  double? _lastAngle;

  double? _angleAt(Offset globalPosition) {
    final renderObject = widget.centerKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final center = renderObject.localToGlobal(
      renderObject.size.center(Offset.zero),
    );
    return math.atan2(
      globalPosition.dy - center.dy,
      globalPosition.dx - center.dx,
    );
  }

  void _handlePanStart(DragStartDetails details) {
    widget.onPanStart();
    _lastAngle = _angleAt(details.globalPosition);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    final nextAngle = _angleAt(details.globalPosition);
    final previousAngle = _lastAngle;
    if (nextAngle == null || previousAngle == null) return;

    var delta = nextAngle - previousAngle;
    if (delta > math.pi) delta -= math.pi * 2;
    if (delta < -math.pi) delta += math.pi * 2;
    if (delta.abs() > 0.0001) widget.onRotate(delta);
    _lastAngle = nextAngle;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: _handlePanStart,
    onPanUpdate: _handlePanUpdate,
    onPanEnd: (_) => _lastAngle = null,
    onPanCancel: () => _lastAngle = null,
    child: Center(
      child: SizedBox(
        width: 44,
        height: 22,
        child: CustomPaint(painter: _TextRotationGripPainter()),
      ),
    ),
  );
}

class _TextRotationGripPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(4, 3)
      ..quadraticBezierTo(size.width / 2, size.height + 2, size.width - 4, 3);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TextRotationGripPainter oldDelegate) => false;
}

class _TransformHandle extends StatelessWidget {
  const _TransformHandle({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 17, height: 17,
    decoration: BoxDecoration(
      color: const Color(0xFFF4F1F2),
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: studioAccent, width: 1.2),
    ),
    child: Icon(icon, size: 9, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF6520A8), Color(0xFFB313F3), Color(0xFFED21D3)];
  if (name.toLowerCase().contains('thin') || name == 'Minimal') return const [Color(0xFF59616F), Color(0xFF242A35)];
  if (name == 'Bold') return const [Color(0xFFB45C48), Color(0xFF542D3A)];
  if (name == 'Neon') return const [Color(0xFF3B356B), Color(0xFF1A2035)];
  return const [Color(0xFF344A5C), Color(0xFF121C2B)];
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.active, required this.onTap, required this.onProjects, required this.onToggleFocus});
  final int active;
  final ValueChanged<int> onTap;
  final VoidCallback onProjects, onToggleFocus;
  Widget _item(BuildContext context, String label, IconData icon, int tabIndex) {
    final selected = active == tabIndex;
    return Expanded(child: Material(color: selected ? const Color(0x12E83E50) : Colors.transparent,
      child: InkWell(key: ValueKey('bottom-nav-$label'), onTap: () => onTap(tabIndex),
        child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: MediaQuery.sizeOf(context).height <= 620 ? 23 : MediaQuery.sizeOf(context).height <= 800 ? 25 : 29, color: selected ? const Color(0xFFFF6875) : const Color(0xFFE8E5E7)),
          SizedBox(height: MediaQuery.sizeOf(context).height <= 800 ? 4 : 7),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, letterSpacing: .35, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? const Color(0xFFFF6875) : const Color(0xFFE8E5E7))),
        ]))))));
  }
  Widget _divider(BuildContext context) => const SizedBox(width: 3);
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    final shortScreen = MediaQuery.sizeOf(context).height <= 620;
    final coreSize = shortScreen ? 38.0 : compact ? 52.0 : 68.0;
    return Container(
      height: shortScreen ? 48 : MediaQuery.sizeOf(context).height <= 800 ? 78 : compact ? 74 : 88,
      margin: const EdgeInsets.fromLTRB(7, 4, 7, 6),
      decoration: const BoxDecoration(
        color: Color(0xFF101012),
        border: Border(top: BorderSide(color: Color(0xFF292629), width: 1)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Row(children: [
            Expanded(child: Padding(
              padding: EdgeInsets.symmetric(vertical: shortScreen ? 2 : 7, horizontal: 5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('bottom-nav-projects'),
                  onTap: onProjects,
                  child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_outlined, size: shortScreen ? 21 : compact ? 24 : 29, color: const Color(0xFFFF6472)),
                      SizedBox(height: shortScreen ? 3 : 6),
                      Text('Projects', style: TextStyle(fontSize: shortScreen ? 8 : 9, letterSpacing: .35, color: const Color(0xFFE8E5E7))),
                    ],
                  ))),
                ),
              ),
            )),
            _divider(context),
            _item(context, 'Color', Icons.circle_outlined, 0),
            _divider(context),
            _item(context, 'Style', Icons.tune_rounded, 1),
          ])),
          SizedBox(
            width: coreSize + 10,
            child: Center(
              child: GestureDetector(
                key: const ValueKey('bottom-nav-focus-toggle'),
                onTap: onToggleFocus,
                child: SizedBox(
                  width: coreSize,
                  height: coreSize,
                  child: Center(
                    child: Icon(
                      Icons.send_rounded,
                      size: compact ? 23 : 25,
                      color: const Color(0xFFFF596B),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Row(children: [
            _item(context, 'Shapes', Icons.hexagon_outlined, 2),
            _divider(context),
            _item(context, 'Layers', Icons.layers_outlined, 4),
            _divider(context),
            _item(context, 'Effects', Icons.auto_awesome_outlined, 6),
          ])),
        ],
      ),
    );
  }
}
// ignore: unused_element
class _FloatingFocusButton extends StatelessWidget {
  const _FloatingFocusButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xE8171719),
    shape: const CircleBorder(),
    elevation: 10,
    shadowColor: const Color(0x887D1421),
    child: InkWell(
      key: const ValueKey('veltrix-focus-restore'),
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: studioBlue.withValues(alpha: .9), width: 1.5),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF21191B), Color(0xFF0B0B0D)],
          ),
        ),
        child: const CustomPaint(painter: _VeltrixWelcomeMarkPainter()),
      ),
    ),
  );
}

// ignore: unused_element
class _OrbitNavigation extends StatelessWidget {
  const _OrbitNavigation({required this.onToggle, required this.onSelect, required this.onShape, required this.onPen,
    required this.onText, required this.onMedia, required this.onEffects});
  final VoidCallback onToggle, onSelect, onShape, onPen, onText, onMedia, onEffects;

  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    margin: const EdgeInsets.fromLTRB(2, 10, 0, 10),
    decoration: const BoxDecoration(boxShadow: [
      BoxShadow(color: Color(0x553D111A), blurRadius: 14, offset: Offset(2, 0)),
    ]),
    child: CustomPaint(
        painter: _OrbitRailPainter(),
        child: LayoutBuilder(builder: (context, constraints) {
          final available = (constraints.maxHeight - 24).clamp(120.0, 620.0);
          final toggleSize = available < 190 ? 36.0 : available < 260 ? 42.0 : available < 340 ? 48.0 : available < 430 ? 52.0 : 58.0;
          final itemHeight = ((available - toggleSize) / 6).clamp(18.0, 62.0);
          final iconSize = itemHeight < 30 ? 14.0 : itemHeight < 38 ? 17.0 : itemHeight < 48 ? 21.0 : 25.0;
          return Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _orbitItem('1', 'SELECT', Icons.near_me_outlined, onSelect, itemHeight, iconSize),
              _orbitItem('2', 'SHAPE', Icons.hexagon_outlined, onShape, itemHeight, iconSize),
              _orbitItem('3', 'PEN', Icons.edit_outlined, onPen, itemHeight, iconSize),
              Listener(
                key: const ValueKey('veltrix-orbit-toggle'),
                behavior: HitTestBehavior.opaque,
                onPointerUp: (_) => onToggle(),
                child: Container(width: toggleSize, height: toggleSize,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE34B55), width: 2),
                    boxShadow: const [BoxShadow(color: Color(0x99D62B42), blurRadius: 17, spreadRadius: 2)],
                    gradient: const LinearGradient(colors: [Color(0xFF31151D), Color(0xFF0C0C0F)])),
                  // Keep the Orbit control functional without repeating the
                  // studio logo inside the editor navigation.
                  child: Center(child: Icon(Icons.keyboard_double_arrow_left_rounded,
                    size: toggleSize * .48, color: const Color(0xFFE8E3E5))),
                ),
              ),
              _orbitItem('4', 'TEXT', Icons.title_rounded, onText, itemHeight, iconSize),
              _orbitItem('5', 'MEDIA', Icons.image_outlined, onMedia, itemHeight, iconSize),
              _orbitItem('6', 'FX', Icons.auto_awesome_outlined, onEffects, itemHeight, iconSize),
            ]),
          );
        }),
    ),
  );

  Widget _orbitItem(String number, String label, IconData icon, VoidCallback action, double height, double iconSize) =>
    InkWell(onTap: action, borderRadius: BorderRadius.circular(15),
      child: SizedBox(width: 70, height: height, child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Align(alignment: Alignment.centerLeft, child: Text(number, style: const TextStyle(color: Color(0xFFE34B55), fontSize: 9))),
          Icon(icon, size: iconSize, color: const Color(0xFFE8E3E5)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600)),
        ]),
      )));
}

class _OrbitRailClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * .08, 0)
    ..cubicTo(s.width * .72, 0, s.width, s.height * .12, s.width * .92, s.height * .28)
    ..cubicTo(s.width * .88, s.height * .39, s.width * .60, s.height * .43, s.width * .40, s.height * .50)
    ..cubicTo(s.width * .48, s.height * .57, s.width * .88, s.height * .61, s.width * .92, s.height * .72)
    ..cubicTo(s.width, s.height * .88, s.width * .72, s.height, s.width * .08, s.height)
    ..cubicTo(0, s.height, 0, s.height * .78, s.width * .06, s.height * .68)
    ..cubicTo(s.width * .40, s.height * .58, s.width * .40, s.height * .42, s.width * .06, s.height * .32)
    ..cubicTo(0, s.height * .22, 0, 0, s.width * .08, 0)
    ..close();

  @override
  bool shouldReclip(covariant _OrbitRailClipper oldClipper) => false;
}

class _OrbitRailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _OrbitRailClipper().getClip(size);
    canvas.drawPath(path, Paint()..color = const Color(0xF00B0C0F));
    canvas.drawPath(path, Paint()..color = const Color(0xFF503038)
      ..style = PaintingStyle.stroke..strokeWidth = 1.2);
    final divider = Paint()..color = const Color(0x665A343D)..strokeWidth = 1;
    canvas.drawLine(Offset(size.width * .12, size.height * .17),
      Offset(size.width * .83, size.height * .28), divider);
    canvas.drawLine(Offset(size.width * .12, size.height * .83),
      Offset(size.width * .83, size.height * .72), divider);
  }

  @override
  bool shouldRepaint(covariant _OrbitRailPainter oldDelegate) => false;
}

// Replaced in the editor by the PixelLab-style layers dock.
// ignore: unused_element
class _RightObjectRail extends StatelessWidget {
  const _RightObjectRail({required this.layer, required this.onVisibility, required this.onLock,
    required this.onDuplicate, required this.onDelete});
  final DesignLayer? layer;
  final VoidCallback onVisibility, onLock, onDuplicate, onDelete;

  @override
  Widget build(BuildContext context) => Container(
    width: 43, margin: const EdgeInsets.fromLTRB(2, 12, 5, 12),
    decoration: BoxDecoration(color: const Color(0xE90B0C0F), borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF493239))),
    child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      _railIcon(Icons.visibility_outlined, 'Visibility', onVisibility, enabled: layer != null),
      _railIcon(layer?.locked == true ? Icons.lock_outline : Icons.lock_open_outlined, 'Lock', onLock, enabled: layer != null),
      _railIcon(Icons.content_copy_rounded, 'Duplicate', onDuplicate, enabled: layer != null),
      _railIcon(Icons.delete_outline_rounded, 'Delete', onDelete, enabled: layer != null),
    ]),
  );

  Widget _railIcon(IconData icon, String label, VoidCallback action, {required bool enabled}) =>
    IconButton(tooltip: label, onPressed: enabled ? action : null, icon: Icon(icon, size: 20,
      color: enabled ? const Color(0xFFE8E3E5) : const Color(0xFF555156)), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 38, minHeight: 42));
}

class _MobileToolRail extends StatelessWidget {
  const _MobileToolRail({
    required this.hidden, required this.onToggleVisibility,
    required this.onText, required this.onShape, required this.onImage, required this.onMore,
  });
  final bool hidden;
  final VoidCallback onToggleVisibility;
  final VoidCallback onText, onShape, onImage, onMore;
  Widget _tool(IconData icon, String label, VoidCallback onTap) => Tooltip(
    message: label,
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(6),
      child: SizedBox(width: 58, height: 54, child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 21, color: const Color(0xFFE8E5E7)),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, style: const TextStyle(color: Color(0xFFBEB9BC),
            fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: .25)),
        ],
      )),
    ),
  );
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('mobile-tool-rail'), width: 60,
    margin: const EdgeInsets.fromLTRB(4, 8, 2, 8),
    decoration: BoxDecoration(
      color: hidden ? Colors.transparent : const Color(0xFF101012),
      border: hidden ? null : const Border(right: BorderSide(color: Color(0xFF292629))),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      if (!hidden) _tool(Icons.near_me_outlined, 'SELECT', () {}),
      if (!hidden) _tool(Icons.category_outlined, 'SHAPE', onShape),
      if (!hidden) _tool(Icons.edit_outlined, 'PEN', onMore),
      if (!hidden) _tool(Icons.title_rounded, 'TEXT', onText),
      if (!hidden) _tool(Icons.image_outlined, 'MEDIA', onImage),
      if (!hidden) _tool(Icons.auto_awesome_outlined, 'FX', onMore),
      Semantics(button: true, label: hidden ? 'Show tools' : 'Hide tools',
        child: IconButton(
          key: const ValueKey('mobile-tool-rail-toggle'),
          tooltip: hidden ? 'Show tools' : 'Hide tools', onPressed: onToggleVisibility,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: Icon(hidden ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
            size: 22, color: const Color(0xFFE34B55)),
        ),
      ),
    ]),
  );
}

class _DesktopTools extends StatelessWidget {
  const _DesktopTools({required this.onText, required this.onShape, required this.onImage});
  final VoidCallback onText, onShape, onImage;
  @override
  Widget build(BuildContext context) => Container(color: studioDark, child: Column(children: [
    IconButton(tooltip: 'Text tools', onPressed: onText, icon: const Icon(Icons.title)),
    IconButton(tooltip: 'Shape tools', onPressed: onShape, icon: const Icon(Icons.crop_square)),
    IconButton(tooltip: 'Image tools', onPressed: onImage, icon: const Icon(Icons.image_outlined)),
  ]));
}

class _DesktopLayers extends StatelessWidget {
  const _DesktopLayers({
    required this.layers, required this.selectedId, required this.onSelect,
    required this.onReorder, required this.onVisibility, required this.onLock,
    required this.onDuplicate, required this.onDelete,
  });
  final List<DesignLayer> layers;
  final int selectedId;
  final ValueChanged<int> onSelect;
  final void Function(int, int) onReorder;
  final ValueChanged<int> onVisibility, onLock, onDuplicate, onDelete;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF0B0C10),
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 10, 11),
        child: Row(children: [
          const Icon(Icons.layers_rounded, size: 18, color: studioAccent),
          const SizedBox(width: 8),
          Expanded(child: Text('LAYERS', style: const TextStyle(
            color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900,
            letterSpacing: 1.2))),
          Text('${layers.length}', style: const TextStyle(color: studioMuted, fontSize: 11)),
        ]),
      ),
      const Divider(height: 1, color: Colors.white12),
      Expanded(child: layers.isEmpty
        ? const Center(child: Text('Your layers will appear here',
            style: TextStyle(color: studioMuted, fontSize: 11)))
        : ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 5),
            itemCount: layers.length,
            onReorder: onReorder,
            buildDefaultDragHandles: false,
            itemBuilder: (context, index) {
              final item = layers[index];
              final active = item.id == selectedId;
              final kindIcon = switch (item.kind) {
                LayerKind.text => Icons.title,
                LayerKind.shape => Icons.category_outlined,
                LayerKind.bezier => Icons.gesture_rounded,
                LayerKind.image => Icons.image_outlined,
              };
              return Container(
                key: ValueKey(item.id),
                margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: active ? studioAccent.withValues(alpha: .15) : const Color(0xFF15171C),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: active ? studioAccent.withValues(alpha: .65) : Colors.white10),
                ),
                child: Row(children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                      child: Icon(Icons.drag_indicator_rounded, size: 17, color: studioMuted)),
                  ),
                  Icon(kindIcon, size: 17, color: active ? studioAccent : studioMuted),
                  const SizedBox(width: 8),
                  Expanded(child: InkWell(
                    onTap: () => onSelect(item.id),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                            color: item.visible ? Colors.white : studioMuted)),
                        const SizedBox(height: 2),
                        Text(item.kind.name.toUpperCase(), style: const TextStyle(
                          fontSize: 8, letterSpacing: .8, color: studioMuted)),
                      ]),
                    ),
                  )),
                  IconButton(
                    tooltip: item.visible ? 'Hide layer' : 'Show layer',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onVisibility(item.id),
                    icon: Icon(item.visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 16, color: item.visible ? Colors.white70 : studioMuted),
                  ),
                  IconButton(
                    tooltip: item.locked ? 'Unlock layer' : 'Lock layer',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onLock(item.id),
                    icon: Icon(item.locked ? Icons.lock_outline : Icons.lock_open_outlined,
                      size: 15, color: item.locked ? studioAccent : Colors.white70),
                  ),
                ]),
              );
            },
          )),
      const Divider(height: 1, color: Colors.white12),
      Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: selectedId < 0 ? null : () => onDuplicate(selectedId),
          icon: const Icon(Icons.copy_rounded, size: 14),
          label: const Text('Duplicate', style: TextStyle(fontSize: 10)),
        )),
        const SizedBox(width: 7),
        Expanded(child: OutlinedButton.icon(
          onPressed: selectedId < 0 ? null : () => onDelete(selectedId),
          icon: const Icon(Icons.delete_outline_rounded, size: 14),
          label: const Text('Delete', style: TextStyle(fontSize: 10)),
        )),
      ])),
    ]),
  );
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

class _BezierPainter extends CustomPainter {
  const _BezierPainter({required this.points, this.nodes = const [], required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth, required this.edgeSmooth, this.subpaths = const []});
  final List<Offset> points;
  final List<List<Offset>> subpaths;
  final List<BezierNode> nodes;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
  final double strokeWidth;
  final double edgeSmooth;

  Path buildPath(Size size) {
    if (nodes.isNotEmpty) {
      final path = BezierEngine.buildPath(nodes, size, closed: closed);
      path.fillType = PathFillType.evenOdd;
      for (final subpath in subpaths) {
        if (subpath.length >= 3) path.addPolygon(subpath.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList(), true);
      }
      return path;
    }
    final path = Path()..fillType = PathFillType.evenOdd;
    if (points.isEmpty) return path;
    var curvePoints = List<Offset>.from(points);
    final passes = (edgeSmooth / 25).round().clamp(0, 4);
    for (var pass = 0; pass < passes && curvePoints.length >= 3; pass++) {
      final next = <Offset>[];
      final count = curvePoints.length;
      final segments = closed ? count : count - 1;
      if (!closed) next.add(curvePoints.first);
      for (var i = 0; i < segments; i++) {
        final a = curvePoints[i];
        final b = curvePoints[(i + 1) % count];
        next.add(Offset(a.dx * .75 + b.dx * .25, a.dy * .75 + b.dy * .25));
        next.add(Offset(a.dx * .25 + b.dx * .75, a.dy * .25 + b.dy * .75));
      }
      if (!closed) next.add(curvePoints.last);
      curvePoints = next;
    }
    Offset scaled(Offset point) => Offset(point.dx * size.width, point.dy * size.height);
    final first = scaled(curvePoints.first);
    path.moveTo(first.dx, first.dy);
    if (curvePoints.length == 1) {
      path.addOval(Rect.fromCircle(center: first, radius: 3));
      return path;
    }
    if (autoRefine && curvePoints.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = curvePoints.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(curvePoints[(i - 1 + count) % count]);
        final p1 = scaled(curvePoints[i % count]);
        final p2 = scaled(curvePoints[(i + 1) % count]);
        final p3 = scaled(curvePoints[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < curvePoints.length; i++) {
        final previous = scaled(curvePoints[i - 1]);
        final current = scaled(curvePoints[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == curvePoints.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && curvePoints.length > 2) path.close();
    for (final subpath in subpaths) {
      if (subpath.length >= 3) path.addPolygon(subpath.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList(), true);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = buildPath(size);
    if (closed && points.length > 2) {
      canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.fill);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    if (showNodes) {
      for (final point in points) {
        canvas.drawCircle(Offset(point.dx * size.width, point.dy * size.height), 3.5,
          Paint()..color = studioBlue);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BezierPainter oldDelegate) =>
    oldDelegate.points != points || oldDelegate.nodes != nodes || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth ||
    oldDelegate.edgeSmooth != edgeSmooth || oldDelegate.subpaths != subpaths;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.cornerRadius = 0,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.gradientConfig,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final double cornerRadius;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final StudioGradientConfig? gradientConfig;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
    if (type == 'Rectangle' && cornerRadius > 0) {
      return Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(2), Radius.circular(size.shortestSide * cornerRadius.clamp(0, 56) / 100)));
    }
    if (type == 'Circle') {
      return Path()..addOval(Rect.fromCircle(center: rect.center, radius: size.shortestSide * .46));
    }
    if (type == 'Triangle' || type == 'Star' || type == 'Polygon') {
      final path = Path();
      final count = type == 'Triangle' ? 3 : type == 'Star' ? 10 : 6;
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / count;
        final radius = type == 'Star' && i.isOdd ? size.shortestSide * .21 : size.shortestSide * .46;
        final point = Offset(size.width / 2 + radius * math.cos(angle), size.height / 2 + radius * math.sin(angle));
        if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
      }
      return path..close();
    }
    return Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4)));
  }

  BlendMode get _blendMode => switch (blendModeName) {
    'Multiply' => BlendMode.multiply,
    'Screen' => BlendMode.screen,
    'Overlay' => BlendMode.overlay,
    'Darken' => BlendMode.darken,
    'Lighten' => BlendMode.lighten,
    'Difference' => BlendMode.difference,
    'Add' => BlendMode.plus,
    _ => BlendMode.srcOver,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = _shapePath(size);
    // Isolate only the shape fill so blend modes combine with the fixed
    // background and lower artwork without changing the selection controls.
    canvas.saveLayer(rect, Paint()..blendMode = _blendMode);
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    if (gradientEnabled) {
      fill.shader = (gradientConfig ?? StudioGradientConfig(stops: [StudioGradientStop(id: 'legacy-start', color: gradientStart, position: 0), StudioGradientStop(id: 'legacy-end', color: gradientEnd, position: 1)])).createShader(rect);
    } else {
      fill.color = color;
    }
    canvas.drawPath(path, fill);
    canvas.restore();

    if (strokeWidth > 0) {
      canvas.drawPath(path, Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..isAntiAlias = true);
    }
    if (selected) {
      canvas.drawRect(rect.deflate(1), Paint()
        ..color = studioBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
    oldDelegate.type != type || oldDelegate.color != color ||
    oldDelegate.selected != selected || oldDelegate.strokeWidth != strokeWidth ||
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled || oldDelegate.cornerRadius != cornerRadius ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
    oldDelegate.gradientConfig != gradientConfig ||
    oldDelegate.blendModeName != blendModeName;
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

// Select only the logo before tracing so surrounding paper/book content is
// cropped out before the raster analysis ever sees it.
class _LogoTraceSelectionDialog extends StatefulWidget {
  const _LogoTraceSelectionDialog({
    required this.imageBytes,
    required this.imageWidth,
    required this.imageHeight,
  });
  final Uint8List imageBytes;
  final int imageWidth;
  final int imageHeight;

  @override
  State<_LogoTraceSelectionDialog> createState() => _LogoTraceSelectionDialogState();
}

class _LogoTraceSelectionDialogState extends State<_LogoTraceSelectionDialog> {
  Offset? _start;
  Offset? _current;
  Size _previewSize = Size.zero;
  Rect? get _selection {
    if (_start == null || _current == null) return null;
    return Rect.fromPoints(_start!, _current!);
  }

  Offset _clampPoint(Offset point, Size size) => Offset(
    point.dx.clamp(0.0, size.width),
    point.dy.clamp(0.0, size.height),
  );

  @override
  Widget build(BuildContext context) {
    final ratio = widget.imageWidth / widget.imageHeight;
    return AlertDialog(
      backgroundColor: studioPanel,
      title: const Text('SELECT THE LOGO ONLY'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Drag around the logo itself. Keep the book, paper edges and background outside the box.',
              style: TextStyle(color: studioMuted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360, maxWidth: 420),
              child: AspectRatio(
                aspectRatio: ratio,
                child: LayoutBuilder(builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  _previewSize = size;
                  final rect = _selection;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) {
                      final point = _clampPoint(details.localPosition, size);
                      setState(() { _start = point; _current = point; });
                    },
                    onPanUpdate: (details) {
                      setState(() { _current = _clampPoint(details.localPosition, size); });
                    },
                    onPanEnd: (_) {},
                    child: Stack(fit: StackFit.expand, children: [
                      Image.memory(widget.imageBytes, fit: BoxFit.fill),
                      if (rect != null && rect.width > 0 && rect.height > 0)
                        Positioned.fromRect(
                          rect: rect,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(color: studioBlue, width: 2.5),
                              color: studioBlue.withValues(alpha: .10),
                            ),
                          ),
                        ),
                    ]),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
        FilledButton(
          onPressed: _selection == null || _selection!.width < 12 || _selection!.height < 12
              ? null
              : () {
                  final rect = _selection!;
                  final normalized = Rect.fromLTRB(
                    rect.left / _previewSize.width, rect.top / _previewSize.height,
                    rect.right / _previewSize.width, rect.bottom / _previewSize.height,
                  );
                  // Use the actual rendered preview size, not the dialog's
                  // maximum bounds, when converting the selection to image space.
                  Navigator.pop(context, normalized);
                },
          child: const Text('USE SELECTION'),
        ),
      ],
    );
  }
}



class _LayerEraserClipper extends CustomClipper<Path> {
  _LayerEraserClipper(this.strokes);
  final List<Map<String,dynamic>> strokes;
  @override Path getClip(Size size) {
    final removed=Path();
    for(final stroke in strokes){
      final pts=(stroke['points'] as List? ?? []).map((v){final p=Map<String,dynamic>.from(v as Map);return Offset((p['x'] as num).toDouble()*size.width,(p['y'] as num).toDouble()*size.height);}).toList();
      if(pts.isEmpty)continue;
      final radius=((stroke['width'] as num?)?.toDouble() ?? .1)*size.shortestSide/2;
      if(pts.length==1)removed.addOval(Rect.fromCircle(center:pts.first,radius:radius));
      for(var i=1;i<pts.length;i++){final a=pts[i-1],b=pts[i],d=(b-a).distance;final steps=math.max(1,(d/math.max(1,radius)).ceil());for(var j=0;j<=steps;j++){removed.addOval(Rect.fromCircle(center:Offset.lerp(a,b,j/steps)!,radius:radius));}}
    }
    return Path.combine(PathOperation.difference,Path()..addRect(Offset.zero&size),removed);
  }
  @override bool shouldReclip(covariant _LayerEraserClipper old)=>!identical(strokes,old.strokes);
}
class _VectorEraserDialog extends StatefulWidget {
  const _VectorEraserDialog({required this.layer}); final DesignLayer layer;
  @override State<_VectorEraserDialog> createState()=>_VectorEraserDialogState();
}
class _VectorEraserDialogState extends State<_VectorEraserDialog> {
  final List<Map<String,dynamic>> strokes=[];List<Offset> active=[];double brush=.12;late double objectBlur;
  @override void initState(){super.initState();objectBlur=widget.layer.blur;}
  Offset norm(Offset p,Size s)=>Offset((p.dx/s.width).clamp(0.0,1.0),(p.dy/s.height).clamp(0.0,1.0));
  void start(Offset p,Size s)=>setState(()=>active=[norm(p,s)]);
  void move(Offset p,Size s)=>setState(()=>active.add(norm(p,s)));
  void finish(){if(active.isEmpty)return;setState((){strokes.add({'width':brush,'points':active.map((p)=>{'x':p.dx,'y':p.dy}).toList()});active=[];});}
  @override Widget build(BuildContext context)=>AlertDialog(backgroundColor:const Color(0xFF171719),title:const Text('Eraser',style:TextStyle(color:Colors.white)),
    content:SizedBox(width:330,child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Erase parts of this object while keeping its text or vector properties editable.',style:TextStyle(color:Colors.white70,fontSize:12)),
      const SizedBox(height:12),AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,c){final size=Size(c.maxWidth,c.maxHeight);return GestureDetector(
        onPanStart:(d)=>start(d.localPosition,size),onPanUpdate:(d)=>move(d.localPosition,size),onPanEnd:(_)=>finish(),
        child:CustomPaint(size:size,painter:_VectorEraserPreviewPainter(layer:widget.layer,strokes:[...widget.layer.eraseStrokes,...strokes],active:active,brush:brush)));})),
      Row(children:[const Icon(Icons.brush,color:Colors.white70,size:18),const SizedBox(width:7),const SizedBox(width:76,child:Text('ERASE SIZE',style:TextStyle(color:Colors.white70,fontSize:10))),Expanded(child:Slider(value:brush,min:.025,max:.32,onChanged:(v)=>setState(()=>brush=v))),Text((brush*100).round().toString()+'%',style:const TextStyle(color:Colors.white70,fontSize:10))]),
      Row(children:[const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),const SizedBox(width:7),const SizedBox(width:76,child:Text('OBJECT BLUR',style:TextStyle(color:Colors.white70,fontSize:10))),Expanded(child:Slider(value:objectBlur.clamp(0,12).toDouble(),min:0,max:12,onChanged:(v)=>setState(()=>objectBlur=v))),Text(objectBlur.toStringAsFixed(1),style:const TextStyle(color:Colors.white70,fontSize:10))]),
      Row(children:[TextButton(onPressed:strokes.isEmpty?null:()=>setState(()=>strokes.removeLast()),child:const Text('UNDO')),
        TextButton(onPressed:strokes.isEmpty?null:()=>setState(()=>strokes.clear()),child:const Text('RESET')),const Spacer(),
        TextButton(onPressed:()=>Navigator.of(context,rootNavigator:true).pop(),child:const Text('CANCEL'))]),
      const SizedBox(height:10),
      SizedBox(width:double.infinity,height:52,child:FilledButton.icon(
        onPressed:()=>Navigator.of(context,rootNavigator:true).pop<Map<String,dynamic>>({'strokes':List<Map<String,dynamic>>.from(strokes),'blur':objectBlur}),
        icon:const Icon(Icons.check_circle_outline),label:const Text('APPLY CHANGES'),
        style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(52),tapTargetSize:MaterialTapTargetSize.padded))),
    ])));
}
class _VectorEraserPreviewPainter extends CustomPainter {
  _VectorEraserPreviewPainter({required this.layer,required this.strokes,required this.active,required this.brush});
  final DesignLayer layer;final List<Map<String,dynamic>> strokes;final List<Offset> active;final double brush;
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xFF29292D));canvas.save();canvas.scale(size.width/180,size.height/180);
    if(layer.kind==LayerKind.shape){_ShapePainter(type:layer.shapeType,color:layer.color,selected:false,strokeWidth:layer.shapeStrokeWidth,strokeColor:layer.shapeStrokeColor,
      gradientEnabled:layer.shapeGradientEnabled,cornerRadius:layer.shapeRadius,gradientStart:layer.gradientStart,gradientEnd:layer.gradientEnd,
      gradientStartOpacity:layer.gradientStartOpacity,gradientEndOpacity:layer.gradientEndOpacity,blendModeName:layer.shapeBlendMode).paint(canvas,const Size(180,180));}
    else if(layer.kind==LayerKind.bezier){_BezierPainter(points:layer.bezierPoints,subpaths:layer.bezierSubpaths,nodes:const [],color:layer.color,closed:layer.bezierClosed,
      autoRefine:layer.bezierAutoRefine,showNodes:false,strokeWidth:layer.bezierStrokeWidth,edgeSmooth:layer.bezierEdgeSmooth).paint(canvas,const Size(180,180));}
    else{final p=TextPainter(text:TextSpan(text:layer.uppercase?layer.text.toUpperCase():layer.text,style:TextStyle(color:layer.color,fontSize:layer.fontSize.clamp(8,48).toDouble(),
      fontWeight:layer.bold?FontWeight.w800:FontWeight.w400,fontStyle:layer.italic?FontStyle.italic:FontStyle.normal,fontFamily:layer.fontFamily)),
      textDirection:TextDirection.ltr,textAlign:layer.textAlign)..layout(maxWidth:170);p.paint(canvas,Offset(5,(180-p.height)/2));}
    canvas.restore();
    for(final stroke in strokes){final pts=(stroke['points'] as List).map((v){final p=Map<String,dynamic>.from(v as Map);return Offset((p['x'] as num).toDouble()*size.width,(p['y'] as num).toDouble()*size.height);}).toList();
      final w=(stroke['width'] as num).toDouble()*size.shortestSide;final p=Paint()..color=const Color(0xFFEF5350).withValues(alpha:.7)..strokeWidth=w..strokeCap=StrokeCap.round;
      if(pts.length==1)canvas.drawCircle(pts.first,w/2,p);else canvas.drawPoints(ui.PointMode.polygon,pts,p);}
    if(active.isNotEmpty){final pts=active.map((p)=>Offset(p.dx*size.width,p.dy*size.height)).toList();final w=brush*size.shortestSide;final p=Paint()..color=const Color(0xFFEF5350).withValues(alpha:.8)..strokeWidth=w..strokeCap=StrokeCap.round;
      if(pts.length==1)canvas.drawCircle(pts.first,w/2,p);else canvas.drawPoints(ui.PointMode.polygon,pts,p);}
  }
  @override bool shouldRepaint(covariant _VectorEraserPreviewPainter old)=>true;
}


class _ImageEraserDialog extends StatefulWidget {
  const _ImageEraserDialog({required this.imageBytes, required this.initialBlur, required this.imageAspectRatio});
  final Uint8List imageBytes;
  final double initialBlur;
  final double imageAspectRatio;
  @override
  State<_ImageEraserDialog> createState() => _ImageEraserDialogState();
}

class _ImageEraserDialogState extends State<_ImageEraserDialog> {
  late Uint8List _workingBytes;
  final List<Uint8List> _undo = [];
  final List<Offset> _strokePoints = [];
  double _brushSize = 34;
  double _hardness = .85;
  late double _objectBlur;
  Size _canvasSize = Size.zero;
  bool _processingStroke = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _workingBytes = widget.imageBytes;
    _objectBlur = widget.initialBlur;
  }

  Offset _normalizedPoint(Offset p) => Offset(
    (p.dx/_canvasSize.width).clamp(0.0,1.0),
    (p.dy/_canvasSize.height).clamp(0.0,1.0));

  void _beginStroke(Offset p, Size size) {
    if (_processingStroke || size.width<=0 || size.height<=0) return;
    _canvasSize=size;
    _strokePoints..clear()..add(_normalizedPoint(p));
    setState(() {});
  }

  void _continueStroke(Offset p) {
    if (_processingStroke || _strokePoints.isEmpty) return;
    final next=_normalizedPoint(p);
    if ((next-_strokePoints.last).distanceSquared<.00000004) return;
    _strokePoints.add(next);
    setState(() {});
  }

  Future<void> _finishStroke() async {
    if (_strokePoints.isEmpty || _processingStroke) return;
    final points=_strokePoints.map((p)=><double>[p.dx,p.dy]).toList(growable:false);
    final previous=_workingBytes;
    setState(()=>_processingStroke=true);
    try {
      final updated=await compute(_eraseImageStrokeInWorker,<String,Object?>{
        'bytes':previous,'points':points,'canvasWidth':_canvasSize.width,
        'brushSize':_brushSize,'hardness':_hardness,
      },debugLabel:'Apply image eraser stroke');
      if(!mounted)return;
      setState((){
        _undo.add(previous);_workingBytes=updated;_changed=true;
        _strokePoints.clear();_processingStroke=false;
      });
    } catch (_) {
      if(!mounted)return;
      setState((){_processingStroke=false;_strokePoints.clear();});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('Could not apply that erase stroke. Please try again.')));
    }
  }

  void _undoStroke() {
    if(_undo.isEmpty||_processingStroke)return;
    setState(()=>_workingBytes=_undo.removeLast());
    _changed=_undo.isNotEmpty;
  }

  void _resetEraser() {
    if(_processingStroke)return;
    setState((){
      _workingBytes=widget.imageBytes;_undo.clear();_strokePoints.clear();_changed=false;
    });
  }

  void _applyChanges() {
    if(!mounted||_processingStroke||_strokePoints.isNotEmpty)return;
    Navigator.of(context,rootNavigator:true).pop<Map<String,dynamic>>({
      'image':_changed?_workingBytes:null,'blur':_objectBlur,
    });
  }

  @override
  Widget build(BuildContext context) {
    // Dimensions are read from the original bytes once by the caller; use the
    // cached aspect ratio rather than decoding the raster again on every build.
    final ratio=widget.imageAspectRatio;
    return Dialog.fullscreen(
      backgroundColor:const Color(0xFF202020),
      child:SafeArea(child:Column(children:[
        Container(height:64,color:const Color(0xFF3479DF),child:Row(
          mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
            const Icon(Icons.auto_fix_high_rounded,color:Colors.white,size:30),
            IconButton(onPressed:_undoStroke,tooltip:'Undo stroke',icon:const Icon(Icons.undo_rounded,color:Colors.white,size:28)),
            IconButton(onPressed:_resetEraser,tooltip:'Reset eraser',icon:const Icon(Icons.refresh_rounded,color:Colors.white,size:27)),
            IconButton(onPressed:_applyChanges,tooltip:'Apply erasing and blur',icon:const Icon(Icons.check_rounded,color:Colors.white,size:31)),
          ])),
        Container(color:const Color(0xFF29343A),padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),
          child:Row(children:[
            const Icon(Icons.circle,size:11,color:Colors.white),
            Expanded(child:Slider(value:_hardness,min:.05,max:1,onChanged:(v)=>setState(()=>_hardness=v))),
            const SizedBox(width:10),const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),
            Expanded(child:Slider(value:_brushSize,min:4,max:140,onChanged:(v)=>setState(()=>_brushSize=v))),
          ])),
        Expanded(child:Container(color:const Color(0xFF202020),alignment:Alignment.center,padding:const EdgeInsets.all(18),
          child:LayoutBuilder(builder:(context,constraints){
            var width=constraints.maxWidth;var height=width/ratio;
            if(height>constraints.maxHeight){height=constraints.maxHeight;width=height*ratio;}
            final size=Size(width,height);
            return Center(child:SizedBox(width:width,height:height,child:GestureDetector(
              behavior:HitTestBehavior.opaque,
              onPanStart:(d)=>_beginStroke(d.localPosition,size),
              onPanUpdate:(d)=>_continueStroke(d.localPosition),
              onPanEnd:(_)=>_finishStroke(),
              child:Stack(fit:StackFit.expand,children:[
                Image.memory(_workingBytes,fit:BoxFit.fill,gaplessPlayback:true),
                if(_strokePoints.isNotEmpty)IgnorePointer(child:CustomPaint(
                  painter:_EraserStrokePreviewPainter(points:_strokePoints,brushSize:_brushSize))),
                if(_processingStroke)const Positioned(right:10,top:10,child:CircularProgressIndicator(strokeWidth:2)),
              ]),
            )));
          }))),
        Container(color:const Color(0xFF29343A),padding:const EdgeInsets.fromLTRB(12,7,12,10),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            Row(children:[const Icon(Icons.brush,color:Colors.white,size:18),const SizedBox(width:8),
              const SizedBox(width:76,child:Text('ERASE SIZE',style:TextStyle(color:Colors.white70,fontSize:10))),
              Expanded(child:Slider(value:_brushSize,min:4,max:140,onChanged:(v)=>setState(()=>_brushSize=v))),
              SizedBox(width:32,child:Text(_brushSize.round().toString(),style:const TextStyle(color:Colors.white,fontSize:10)))]),
            Row(children:[const Icon(Icons.blur_on,color:Colors.tealAccent,size:18),const SizedBox(width:8),
              const SizedBox(width:76,child:Text('OBJECT BLUR',style:TextStyle(color:Colors.white70,fontSize:10))),
              Expanded(child:Slider(value:_objectBlur.clamp(0,12).toDouble(),min:0,max:12,onChanged:(v)=>setState(()=>_objectBlur=v))),
              SizedBox(width:32,child:Text(_objectBlur.toStringAsFixed(1),style:const TextStyle(color:Colors.white,fontSize:10)))]),
            SizedBox(width:double.infinity,child:FilledButton.icon(
              onPressed:_processingStroke||_strokePoints.isNotEmpty?null:_applyChanges,
              style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(56),tapTargetSize:MaterialTapTargetSize.padded),
              icon:const Icon(Icons.check_circle_outline),
              label:Text(_processingStroke?'APPLYING…':'APPLY CHANGES'))),
          ])),
      ])),
    );
  }

}

class _EraserStrokePreviewPainter extends CustomPainter {
  const _EraserStrokePreviewPainter({required this.points,required this.brushSize});
  final List<Offset> points;
  final double brushSize;
  @override
  void paint(Canvas canvas,Size size) {
    if(points.isEmpty)return;
    final path=Path()..moveTo(points.first.dx*size.width,points.first.dy*size.height);
    for(final point in points.skip(1)){path.lineTo(point.dx*size.width,point.dy*size.height);}
    canvas.drawPath(path,Paint()..color=Colors.redAccent.withValues(alpha:.65)
      ..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round
      ..strokeWidth=brushSize);
    if(points.length==1)canvas.drawCircle(
      Offset(points.first.dx*size.width,points.first.dy*size.height),brushSize/2,
      Paint()..color=Colors.redAccent.withValues(alpha:.65));
  }
  @override
  bool shouldRepaint(covariant _EraserStrokePreviewPainter old) => true;
}


class _ColorWheelPainter extends CustomPainter {
  const _ColorWheelPainter({required this.hue, required this.saturation});
  final double hue;
  final double saturation;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width/2, size.height/2);
    final radius = size.width/2 - 2;
    final rect = Rect.fromCircle(center:center, radius:radius);
    canvas.drawCircle(center, radius, Paint()..shader=const SweepGradient(colors:[
      Color(0xFFFF0000),Color(0xFFFFFF00),Color(0xFF00FF00),Color(0xFF00FFFF),
      Color(0xFF0000FF),Color(0xFFFF00FF),Color(0xFFFF0000),
    ]).createShader(rect));
    canvas.drawCircle(center, radius, Paint()..shader=RadialGradient(
      colors:[Colors.white,Colors.white.withValues(alpha:0)], stops:const [0,1]).createShader(rect));
    canvas.drawCircle(center,radius,Paint()..style=PaintingStyle.stroke..strokeWidth=1.5..color=Colors.black54);
    final marker=Offset(center.dx+math.cos(hue*math.pi/180)*radius*saturation,
      center.dy+math.sin(hue*math.pi/180)*radius*saturation);
    canvas.drawCircle(marker,7,Paint()..color=Colors.white);
    canvas.drawCircle(marker,5.5,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=Colors.black54);
  }
  @override
  bool shouldRepaint(covariant _ColorWheelPainter old) => old.hue!=hue || old.saturation!=saturation;
}

class _TransparencyCheckerboardPainter extends CustomPainter {
  const _TransparencyCheckerboardPainter({
    required this.color,
    this.showRamp = true,
  });

  final Color color;
  final bool showRamp;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 8.0;
    final light = Paint()..color = const Color(0xFFFFFFFF);
    final dark = Paint()..color = const Color(0xFFD0D0D0);
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        final isDark = ((x ~/ cell) + (y ~/ cell)).isOdd;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell, cell),
          isDark ? dark : light,
        );
      }
    }
    if (showRamp) {
      // Composite the selected colour over the checkerboard from fully
      // transparent on the left to fully opaque on the right.
      final solidColor = color.withValues(alpha: 1);
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            colors: [solidColor.withValues(alpha: 0), solidColor],
          ).createShader(Offset.zero & size),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TransparencyCheckerboardPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.showRamp != showRamp;
}
