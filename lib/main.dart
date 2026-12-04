import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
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
    statusBarColor: Color(0xFF151A27),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF151A27),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DesignStudioApp());
}

const studioBlue = Color(0xFFA77E9C); // Deep jade
const studioAccent = Color(0xFFC9CBAA); // Champagne gold
const studioSurface = Color(0xFF242638);
const studioBorder = Color(0xFF39384D);
const studioDark = Color(0xFF151A27);
const studioPanel = Color(0xFF29283D);
const studioMuted = Color(0xFFB9B5C6);
const studioGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF151A27), Color(0xFF514D69), Color(0xFFA77E9C), Color(0xFFC9CBAA)],
  stops: [0, .32, .66, 1],
);

const _fallbackAppFontFamilies = <String>[
  "ABeeZee",
  "Abel",
  "Abhaya Libre",
  "Aboreto",
  "Abril Fatface",
  "Acme",
  "Actor",
  "Adamina",
  "Advent Pro",
  "Afacad",
  "Alegreya",
  "Alegreya Sans",
  "Alex Brush",
  "Alfa Slab One",
  "Alice",
  "Almarai",
  "Amatic SC",
  "Amiri",
  "Andada Pro",
  "Andika",
  "Anonymous Pro",
  "Anton",
  "Antonio",
  "Archivo",
  "Archivo Black",
  "Arimo",
  "Arvo",
  "Asap",
  "Assistant",
  "Atkinson Hyperlegible",
  "Barlow",
  "Barlow Condensed",
  "Bebas Neue",
  "Bellota",
  "BenchNine",
  "Bentham",
  "Berkshire Swash",
  "Bitter",
  "Black Han Sans",
  "Bodoni Moda",
  "Bruno Ace",
  "Brygada 1918",
  "Cabin",
  "Cairo",
  "Calistoga",
  "Cambo",
  "Candal",
  "Cantarell",
  "Cantata One",
  "Cardo",
  "Caveat",
  "Chakra Petch",
  "Changa",
  "Chivo",
  "Comfortaa",
  "Commissioner",
  "Concert One",
  "Cookie",
  "Cormorant Garamond",
  "Courgette",
  "Cousine",
  "Crimson Pro",
  "DM Mono",
  "DM Sans",
  "DM Serif Display",
  "DM Serif Text",
  "Dancing Script",
  "Days One",
  "Didact Gothic",
  "Dosis",
  "Eczar",
  "El Messiri",
  "Encode Sans",
  "Exo 2",
  "Fahkwang",
  "Fira Code",
  "Fira Sans",
  "Fjalla One",
  "Frank Ruhl Libre",
  "Fraunces",
  "Forum",
  "Gloria Hallelujah",
  "Golos Text",
  "Great Vibes",
  "Grenze",
  "Heebo",
  "Hind",
  "Hind Siliguri",
  "IBM Plex Mono",
  "IBM Plex Sans",
  "IBM Plex Serif",
  "Inconsolata",
  "Indie Flower",
  "Instrument Sans",
  "Inter",
  "Italiana",
  "Josefin Sans",
  "Jost",
  "Kanit",
  "Karla",
  "Kaushan Script",
  "Khula",
  "Kosugi",
  "Krub",
  "La Belle Aurore",
  "League Spartan",
  "Lexend",
  "Libre Baskerville",
  "Libre Franklin",
  "Lilita One",
  "Lora",
  "Manrope",
  "Maven Pro",
  "Merriweather",
  "Merriweather Sans",
  "Metrophobic",
  "Micro 5",
  "Mitr",
  "Monda",
  "Monoton",
  "Montserrat",
  "Mulish",
  "Nanum Gothic",
  "Neuton",
  "Newsreader",
  "Nobile",
  "Noticia Text",
  "Noto Sans",
  "Noto Sans Arabic",
  "Noto Sans Bengali",
  "Noto Sans Devanagari",
  "Noto Sans Display",
  "Noto Serif",
  "Nunito",
  "Nunito Sans",
  "Old Standard TT",
  "Onest",
  "Open Sans",
  "Orbitron",
  "Oswald",
  "Outfit",
  "Overpass",
  "Overpass Mono",
  "Oxanium",
  "Oxygen",
  "PT Mono",
  "PT Sans",
  "PT Serif",
  "Pacifico",
  "Pathway Gothic One",
  "Petrona",
  "Philosopher",
  "Play",
  "Playfair Display",
  "Plus Jakarta Sans",
  "Poiret One",
  "Poller One",
  "Prata",
  "Prompt",
  "Public Sans",
  "Quattrocento",
  "Quicksand",
  "Radio Canada",
  "Recursive",
  "Red Hat Display",
  "Red Hat Mono",
  "Red Hat Text",
  "Roboto",
  "Roboto Condensed",
  "Roboto Mono",
  "Roboto Slab",
  "Rokkitt",
  "Rubik",
  "Ruda",
  "Rufina",
  "Rye",
  "Saira",
  "Saira Condensed",
  "Saira Extra Condensed",
  "Saira Semi Condensed",
  "Sarabun",
  "Schibsted Grotesk",
  "Shadows Into Light",
  "Signika",
  "Signika Negative",
  "Silkscreen",
  "Space Grotesk",
  "Space Mono",
  "Special Elite",
  "Spectral",
  "Spartan",
  "Spinnaker",
  "Staatliches",
  "Stick No Bills",
  "Style Script",
  "Sunflower",
  "Syncopate",
  "Tajawal",
  "Teko",
  "Tenor Sans",
];


class DesignStudioApp extends StatelessWidget {
  const DesignStudioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'VELTRIX STUDIO — Create Without Limits.',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: studioDark,
      cardColor: studioPanel,
      dividerColor: studioBorder,
      colorScheme: ColorScheme.fromSeed(seedColor: studioBlue, brightness: Brightness.dark).copyWith(
        primary: studioBlue, onPrimary: Colors.white, secondary: studioAccent,
        onSecondary: studioDark, surface: studioPanel, outline: studioBorder),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: studioBlue, foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
      chipTheme: ChipThemeData(
        backgroundColor: studioSurface, selectedColor: studioBlue.withValues(alpha: .24),
        side: const BorderSide(color: studioBorder), labelStyle: const TextStyle(color: Color(0xFFF4F1EA))),
    ),
    home: const StudioHomePage(),
  );
}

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
  Color outlineColor = const Color(0xFF151A27);
  bool shadowEnabled = false;
  double shadowBlur = 6;
  bool gradientEnabled = false;
  Color gradientStart = const Color(0xFFFFB347);
  Color gradientEnd = const Color(0xFFFF4D8D);
  bool backgroundEnabled = false;
  Color textBackgroundColor = const Color(0xFF39384D);
  double backgroundPadding = 8;
  double backgroundRadius = 8;
  bool uppercase = false;
  bool visible = true;
  bool locked = false;
  String? imageData;
  String shapeType = 'Rectangle';
  List<Offset> bezierPoints = [];
  bool bezierClosed = false;
  bool bezierAutoRefine = true;
  bool bezierShowNodes = true;
  bool bezierNeedsApproval = false;
  int? bezierReferenceLayerId;
  double bezierStrokeWidth = 5;
  double shapeStrokeWidth = 0;
  Color shapeStrokeColor = const Color(0xFF151A27);
  bool shapeGradientEnabled = false;
  double gradientStartOpacity = 1;
  double gradientEndOpacity = 0;
  String shapeBlendMode = 'Normal';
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
    'bezierClosed': bezierClosed, 'bezierAutoRefine': bezierAutoRefine,
    'bezierShowNodes': bezierShowNodes, 'bezierNeedsApproval': bezierNeedsApproval,
    'bezierReferenceLayerId': bezierReferenceLayerId,
    'bezierStrokeWidth': bezierStrokeWidth,
    'shapeStrokeWidth': shapeStrokeWidth, 'shapeStrokeColor': shapeStrokeColor.value,
    'shapeGradientEnabled': shapeGradientEnabled,
    'gradientStartOpacity': gradientStartOpacity, 'gradientEndOpacity': gradientEndOpacity,
    'shapeBlendMode': shapeBlendMode,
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
     ..bezierClosed = json['bezierClosed'] as bool? ?? false
      ..bezierAutoRefine = json['bezierAutoRefine'] as bool? ?? true
     ..bezierShowNodes = json['bezierShowNodes'] as bool? ?? true
     ..bezierNeedsApproval = json['bezierNeedsApproval'] as bool? ?? false
     ..bezierReferenceLayerId = (json['bezierReferenceLayerId'] as num?)?.toInt()
     ..bezierStrokeWidth = (json['bezierStrokeWidth'] as num?)?.toDouble() ?? 5
     ..shapeStrokeWidth = (json['shapeStrokeWidth'] as num?)?.toDouble() ?? 0
     ..shapeStrokeColor = Color((json['shapeStrokeColor'] as num?)?.toInt() ?? 0xFF151A27)
     ..shapeGradientEnabled = json['shapeGradientEnabled'] as bool? ?? false
     ..gradientStartOpacity = (json['gradientStartOpacity'] as num?)?.toDouble() ?? 1
     ..gradientEndOpacity = (json['gradientEndOpacity'] as num?)?.toDouble() ?? 0
     ..shapeBlendMode = json['shapeBlendMode'] as String? ?? 'Normal'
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
     ..outlineColor = Color((json['outlineColor'] as num?)?.toInt() ?? 0xFF151A27)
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
    DesignLayer(1, 'Headline', LayerKind.text, text: 'YOUR DESIGN\nSTARTS HERE', x: .5, y: .5),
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
  bool showContextToolbar = false;
  String? inlineEditor;
  String? quickTool;
  int canvasWidth = 1080;
  int canvasHeight = 1080;
  int draftCanvasWidth = 1080;
  int draftCanvasHeight = 1080;
  bool lockCanvasRatio = true;
  double draftCanvasRatio = 1;
  final TextEditingController canvasWidthController = TextEditingController(text: '1080');
  final TextEditingController canvasHeightController = TextEditingController(text: '1080');
  StateSetter? _toolPanelSetState;
  bool exportingCanvas = false;
  final Map<String, String> installedFonts = {};
  final Set<String> userImportedFonts = {};
  final Map<String, String> appFontCatalog = {};
  bool installingAllFonts = false;
  int fontInstallProgress = 0;
  int fontInstallTotal = 0;
  VoidCallback? _fontLibraryRefresh;
  final List<Color> studioSwatches = const [Color(0xFF151A27), Color(0xFFA77E9C), Color(0xFFC9CBAA), Color(0xFFF4F1EA), Color(0xFF29283D), Color(0xFF8F829F), Color(0xFFB8B99C), Color(0xFFFFFFFF)];
  bool grid = false;
  bool layersPanelOpen = false;
  double? verticalGuideX;
  double? horizontalGuideY;
  double zoom = 1.0;
  bool zoomMode = false;
  final TransformationController canvasTransformController = TransformationController();
  String preset = 'Default';
  String? canvasBackgroundImageData;
  List<Color> canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)];

  @override
  void initState() {
    super.initState();
    _initializeFonts();
    canvasTransformController.addListener(_handleCanvasTransform);
  }
  void _handleCanvasTransform() {
    final value = canvasTransformController.value.getMaxScaleOnAxis().clamp(1.0, 5.0).toDouble();
    if (mounted && (value - zoom).abs() > .005) setState(() => zoom = value);
  }
  void resetCanvasZoom() {
    canvasTransformController.value = Matrix4.identity();
    if (mounted) setState(() {
      zoom = 1.0;
      zoomMode = false;
    });
  }

  Future<void> _initializeFonts() async {
    await _loadFontCatalog();
    await _restoreInstalledFonts();
  }

  List<String> get availableFonts => [
    'Roboto', 'Serif', 'Monospace', 'Cursive', ...installedFonts.keys,
  ];

  Future<void> _loadFontCatalog() async {
    const bundledFonts = <String, String>{
      'Roboto': 'assets/fonts/Roboto.ttf',
      'OpenSans': 'assets/fonts/OpenSans.ttf',
      'Montserrat': 'assets/fonts/Montserrat.ttf',
      'PlayfairDisplay': 'assets/fonts/PlayfairDisplay.ttf',
      'Oswald': 'assets/fonts/Oswald.ttf',
    };
    appFontCatalog
      ..clear()
      ..addAll(bundledFonts);
    for (final entry in bundledFonts.entries) {
      try {
        final data = await rootBundle.load(entry.value);
        final loader = FontLoader(entry.key)..addFont(Future.value(data));
        await loader.load();
        installedFonts[entry.key] = 'bundled';
      } catch (error) {
        debugPrint('Could not load bundled font ${entry.key}: $error');
      }
    }
    if (mounted) _updateToolPanel(() {});
  }

  @override
  void dispose() {
    canvasWidthController.dispose();
    canvasHeightController.dispose();
    canvasTransformController.removeListener(_handleCanvasTransform);
    canvasTransformController.dispose();
    super.dispose();
  }

  Future<void> _restoreInstalledFonts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = <String, String>{};
      // Migrate fonts saved by earlier VELTRIX builds.
      final legacy = prefs.getString('studio_custom_fonts_v1');
      if (legacy != null) {
        final old = Map<String, dynamic>.from(jsonDecode(legacy) as Map);
        for (final entry in old.entries) {
          if (entry.value is String) {
            saved[entry.key] = entry.value as String;
            userImportedFonts.add(entry.key);
          }
        }
      }
      const prefix = 'studio_custom_font_v2_';
      for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
        final family = Uri.decodeComponent(key.substring(prefix.length));
        final value = prefs.getString(key);
        if (value != null) saved[family] = value;
        if (prefs.getBool('studio_user_font_${Uri.encodeComponent(family)}') ?? false) {
          userImportedFonts.add(family);
        }
      }
      for (final entry in saved.entries) {
        try {
          final bytes = base64Decode(entry.value);
          final loader = FontLoader(entry.key)
            ..addFont(Future.value(ByteData.sublistView(bytes)));
          await loader.load();
          installedFonts[entry.key] = entry.value;
          if (userImportedFonts.contains(entry.key) == false &&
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

  Future<void> _installFont(String family, Uint8List bytes, {bool userImported = false, bool silent = false}) async {
    if (bytes.isEmpty) {
      if (!silent) toast('The selected font file is empty.');
      return;
    }
    if (installedFonts.containsKey(family) || availableFonts.contains(family) &&
        !appFontCatalog.containsKey(family)) {
      if (!silent) toast('$family is already available in VELTRIX Font Studio.');
      return;
    }
    try {
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      final encoded = base64Encode(bytes);
      final prefs = await SharedPreferences.getInstance();
      final key = 'studio_custom_font_v2_${Uri.encodeComponent(family)}';
      final stored = await prefs.setString(key, encoded);
      if (!stored) throw Exception('Device font storage is full or unavailable.');
      if (userImported) {
        await prefs.setBool('studio_user_font_${Uri.encodeComponent(family)}', true);
        userImportedFonts.add(family);
      }
      installedFonts[family] = encoded;
      if (mounted) {
        _updateToolPanel(() {});
        if (!silent) toast('$family installed for offline use.');
      }
    } catch (error) {
      if (!silent) toast('Could not install $family: $error');
    }
  }

  Future<void> importFont() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf'],
        allowMultiple: true,
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final files = picked.files;
      var imported = 0;
      var skipped = 0;
      var failed = 0;
      toast('Importing ${files.length} selected font file(s)…');
      for (final file in files) {
        final bytes = file.bytes;
        if (bytes == null || bytes.isEmpty) {
          failed++;
          continue;
        }
        final family = file.name
          .replaceFirst(RegExp(r'\.(ttf|otf), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
          .trim();
        if (family.isEmpty || installedFonts.containsKey(family)) {
          skipped++;
          continue;
        }
        await _installFont(family, bytes, userImported: true, silent: true);
        if (installedFonts.containsKey(family)) {
          imported++;
        } else {
          failed++;
        }
        if (mounted) _fontLibraryRefresh?.call();
      }
      if (mounted) {
        _fontLibraryRefresh?.call();
        toast('Font import complete: $imported installed offline, $skipped skipped, $failed failed.');
      }
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> downloadFont(String family, {bool silent = false}) async {
    if (!appFontCatalog.containsKey(family) && !installedFonts.containsKey(family) && !silent) {
      toast('This font is not available in the bundled library.');
    }
  }


  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String? selectedUserFont;

    void applySelectedFont(String family, BuildContext sheetContext) {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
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
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('These fonts are built into VELTRIX STUDIO and ready to use offline.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: ListView.builder(
                    itemCount: appFontCatalog.length,
                    itemBuilder: (context, index) {
                      final family = appFontCatalog.keys.elementAt(index);
                      final installed = installedFonts.containsKey(family);
                      final isSelected = selectedAppFont == family;
                      return ListTile(
                        selected: isSelected,
                        leading: Icon(Icons.text_fields,
                          color: isSelected ? studioAccent : studioMuted),
                        title: Text(family, style: TextStyle(
                          color: Colors.white, fontFamily: installed ? family : null)),
                        subtitle: const Text('Included · Ready offline'),
                        trailing: Icon(isSelected ? Icons.radio_button_checked : Icons.check_circle_outline,
                          color: isSelected ? studioAccent : studioBlue),
                        onTap: () => setSheetState(() => selectedAppFont = family),
                      );
                    },
                  )),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Browse device and import fonts'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Browse your device to import TTF or OTF files.',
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
                        onPressed: () => applySelectedFont(selectedUserFont!, sheetContext),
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

    // Keep the complete visible object inside the artboard, not just its
    // top-left anchor. Text layers use a centred anchor; other layers use
    // their top-left anchor. Rotation and scale are included in the bounds.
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
    final direction = Directionality.of(context);
    var minDx = double.negativeInfinity;
    var maxDx = double.infinity;
    var minDy = double.negativeInfinity;
    var maxDy = double.infinity;

    for (final item in movingLayers) {
      Size contentSize;
      final isText = item.kind == LayerKind.text;
      if (isText) {
        final displayText =
            item.uppercase ? item.text.toUpperCase() : item.text;
        final textPadding =
            10.0 + (item.backgroundEnabled ? item.backgroundPadding * 2 : 0);
        final painter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
              fontSize: item.fontSize,
              height: 1,
              fontWeight: item.bold ? FontWeight.w800 : FontWeight.w400,
              fontStyle: item.italic ? FontStyle.italic : FontStyle.normal,
              fontFamily: item.fontFamily,
              letterSpacing: item.letterSpacing,
            ),
          ),
          textAlign: item.textAlign,
          textDirection: direction,
        )..layout(maxWidth: math.max(1.0, side - textPadding));
        contentSize = Size(
          painter.width + textPadding,
          painter.height + textPadding,
        );
      } else if (item.kind == LayerKind.shape) {
        contentSize = const Size(112, 112);
      } else if (item.kind == LayerKind.bezier) {
        contentSize = const Size(180, 180);
      } else {
        contentSize = item.imageData == null
            ? const Size(120, 90)
            : const Size(160, 160);
      }

      final scaledWidth = contentSize.width * item.scale;
      final scaledHeight = contentSize.height * item.scale;
      final cosine = math.cos(item.rotation).abs();
      final sine = math.sin(item.rotation).abs();
      final rotatedWidth = cosine * scaledWidth + sine * scaledHeight;
      final rotatedHeight = sine * scaledWidth + cosine * scaledHeight;

      // Leave a small inset on every edge so anti-aliased glyphs, image
      // pixels, strokes and selection outlines never appear clipped by the
      // artboard boundary. Bounds are calculated from the transformed visual
      // rectangle (including rotation), not the untransformed layout box.
      const edgeInset = 6.0;
      final horizontalInset = edgeInset / side;
      final verticalInset = edgeInset / canvasHeightOnScreen;
      final leftLimit = isText
          ? (rotatedWidth / 2 + edgeInset) / side
          : math.max(
              horizontalInset,
              (rotatedWidth - scaledWidth) / (2 * side) + horizontalInset);
      final rightLimit = isText
          ? 1 - (rotatedWidth / 2 + edgeInset) / side
          : 1 - (rotatedWidth + scaledWidth) / (2 * side) -
              horizontalInset;
      final topLimit = isText
          ? (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : math.max(
              verticalInset,
              (rotatedHeight - scaledHeight) /
                      (2 * canvasHeightOnScreen) +
                  verticalInset);
      final bottomLimit = isText
          ? 1 - (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : 1 - (rotatedHeight + scaledHeight) /
                  (2 * canvasHeightOnScreen) -
              verticalInset;

      // If an object is larger than the artboard, keep its anchor centred
      // rather than allowing repeated drags to push it farther off-canvas.
      final safeLeft = leftLimit <= rightLimit ? leftLimit : .5;
      final safeRight = leftLimit <= rightLimit ? rightLimit : .5;
      final safeTop = topLimit <= bottomLimit ? topLimit : .5;
      final safeBottom = topLimit <= bottomLimit ? bottomLimit : .5;
      minDx = math.max(minDx, safeLeft - item.x);
      maxDx = math.min(maxDx, safeRight - item.x);
      minDy = math.max(minDy, safeTop - item.y);
      maxDy = math.min(maxDy, safeBottom - item.y);
    }

    final requestedDx = delta.dx / side;
    final requestedDy = delta.dy / side;
    final boundedDx = minDx <= maxDx
        ? requestedDx.clamp(minDx, maxDx).toDouble()
        : 0.0;
    final boundedDy = minDy <= maxDy
        ? requestedDy.clamp(minDy, maxDy).toDouble()
        : 0.0;

    setState(() {
      for (final item in movingLayers) {
        item.x += boundedDx;
        item.y += boundedDy;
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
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
        backgroundColor: const Color(0xFF29283D),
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

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;
      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFINE YOUR SKETCH', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Choose how you want VELTRIX to turn this sketch into editable vector artwork.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'AUTO TRACE', 'Automatically detect the artwork outline and create a clean editable vector path.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep your sketch as a reference and build or adjust the vector path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = base64Encode(file.bytes!);
      if (mode == 'auto') {
        toast('Tracing sketch…');
        final points = await _traceSketch(file.bytes!);
        if (!mounted) return;
        if (points.length < 3) {
          toast('Could not find a clear outline. Try a darker sketch on a plain, high-contrast background, or choose Manual Trace.');
          return;
        }
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          reference.opacity = .32;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, '${file.name} — vector trace', LayerKind.bezier, x: .12, y: .18,
            color: const Color(0xFF151A27));
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierPoints = points;
          vector.bezierClosed = true;
          vector.bezierAutoRefine = true;
          vector.bezierStrokeWidth = 2.4;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Trace ready. Refine the outline if needed, then tap Okay to clean the artwork.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — tracing reference', LayerKind.image, x: .12, y: .18);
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
        toast('Manual trace ready. Your sketch is retained as a reference layer.');
      }
    } catch (error) {
      if (mounted) toast('Could not process sketch: $error');
    }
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
      if (referenceId != null) layers.removeWhere((item) => item.id == referenceId);
      path.bezierReferenceLayerId = null;
      path.bezierNeedsApproval = false;
      path.bezierShowNodes = false;
      path.name = path.name.replaceAll(' — vector trace', '').replaceAll('Manual logo trace', 'Logo');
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

  Future<List<Offset>> _traceSketch(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320, targetHeight: 320);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) { image.dispose(); codec.dispose(); return const []; }
    final w = image.width, h = image.height;
    final rgba = data.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    int pixelIndex(int x, int y) => (y * w + x) * 4;
    final corners = [pixelIndex(0,0), pixelIndex(w-1,0), pixelIndex(0,h-1), pixelIndex(w-1,h-1)];
    final bg = List<double>.generate(3, (c) =>
      corners.map((i) => rgba[i+c].toDouble()).reduce((a,b) => a+b) / corners.length);
    final backgroundAlpha = corners.map((i) => rgba[i+3].toDouble()).reduce((a,b) => a+b) / (corners.length * 255);
    final mask = List<bool>.filled(w*h, false);
    for (var y=0; y<h; y++) {
      for (var x=0; x<w; x++) {
        final i=pixelIndex(x,y);
        final alpha=rgba[i+3]/255;
        final distance=math.sqrt(math.pow(rgba[i]-bg[0],2)+math.pow(rgba[i+1]-bg[1],2)+math.pow(rgba[i+2]-bg[2],2));
        mask[y*w+x] = alpha > .18 && (backgroundAlpha < .2 || distance > 52);
      }
    }
    final start = mask.indexWhere((v) => v);
    if (start < 0) return const [];
    const dirs = <Offset>[Offset(0,-1),Offset(1,-1),Offset(1,0),Offset(1,1),Offset(0,1),Offset(-1,1),Offset(-1,0),Offset(-1,-1)];
    bool inside(int x,int y) => x>=0 && y>=0 && x<w && y<h && mask[y*w+x];
    var current=Offset((start%w).toDouble(),(start~/w).toDouble());
    var back=Offset(current.dx-1,current.dy);
    final first=current;
    final contour=<Offset>[];
    var guard=0;
    do {
      contour.add(current);
      final bx=back.dx.toInt()-current.dx.toInt();
      final by=back.dy.toInt()-current.dy.toInt();
      var backIndex=dirs.indexWhere((d)=>d.dx.toInt()==bx && d.dy.toInt()==by);
      if(backIndex<0) backIndex=6;
      var found=false;
      Offset next=current, nextBack=back;
      for(var step=1;step<=8;step++) {
        final index=(backIndex+step)%8;
        final d=dirs[index];
        final nx=current.dx.toInt()+d.dx.toInt(), ny=current.dy.toInt()+d.dy.toInt();
        if(inside(nx,ny)) {
          final previous=dirs[(index+7)%8];
          next=Offset(nx.toDouble(),ny.toDouble());
          nextBack=Offset(current.dx+previous.dx,current.dy+previous.dy);
          found=true;
          break;
        }
      }
      if(!found) break;
      back=nextBack;
      current=next;
      guard++;
    } while (!(current==first && guard>1) && guard<w*h);
    if(contour.length<8) return const [];
    final sampled=<Offset>[];
    final stride=math.max(1,(contour.length/140).ceil()).toInt();
    for(var i=0;i<contour.length;i+=stride) sampled.add(contour[i]);
    final minX=sampled.map((p)=>p.dx).reduce((a,b)=>math.min(a,b).toDouble()), maxX=sampled.map((p)=>p.dx).reduce((a,b)=>math.max(a,b).toDouble());
    final minY=sampled.map((p)=>p.dy).reduce((a,b)=>math.min(a,b).toDouble()), maxY=sampled.map((p)=>p.dy).reduce((a,b)=>math.max(a,b).toDouble());
    final spanX=math.max(1.0,maxX-minX).toDouble(), spanY=math.max(1.0,maxY-minY).toDouble();
    final scale=math.min(.88/spanX,.88/spanY).toDouble();
    final usedW=spanX*scale, usedH=spanY*scale;
    final offsetX=(1-usedW)/2, offsetY=(1-usedH)/2;
    return sampled.map((p)=>Offset(offsetX+(p.dx-minX)*scale,offsetY+(p.dy-minY)*scale)).toList();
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
      setState(() => canvasBackgroundImageData = base64Encode(bytes));
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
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
      backgroundColor: const Color(0xFF29283D),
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
                style: const TextStyle(color: studioAccent, fontSize: 11)),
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
    var draftGradientEnabled = existing.shapeGradientEnabled;
    var draftGradientStart = existing.gradientStart;
    var draftGradientEnd = existing.gradientEnd;
    var draftStartOpacity = existing.gradientStartOpacity.clamp(0.0, 1.0).toDouble();
    var draftEndOpacity = existing.gradientEndOpacity.clamp(0.0, 1.0).toDouble();
    var draftBlendMode = existing.shapeBlendMode;
    const palette = <Color>[
      Color(0xFFD5F36A), Color(0xFFF4F1E8), Color(0xFF151A27),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFFFFFFF),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
                const Expanded(child: Text('GRADIENT FILL',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Switch(value: draftGradientEnabled,
                  onChanged: (value) => setDraftState(() => draftGradientEnabled = value)),
              ]),
              if (draftGradientEnabled) ...[
                const Text('GRADIENT COLOURS', style: TextStyle(fontSize: 10,
                  letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  const Text('START', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 8),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientStart = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientStart == colour ? studioBlue : Colors.white30,
                            width: draftGradientStart == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  const Text('END', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 18),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientEnd = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientEnd == colour ? studioBlue : Colors.white30,
                            width: draftGradientEnd == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  Expanded(child: Text('START OPACITY  ${(draftStartOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                  Expanded(child: Text('END OPACITY  ${(draftEndOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                ]),
                Row(children: [
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftStartOpacity,
                    onChanged: (v) => setDraftState(() => draftStartOpacity = v))),
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftEndOpacity,
                    onChanged: (v) => setDraftState(() => draftEndOpacity = v))),
                ]),
                const SizedBox(height: 6),
              ],
              const Text('BLEND MODE', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final mode in ['Normal', 'Multiply', 'Screen', 'Overlay', 'Darken', 'Lighten', 'Difference', 'Add'])
                  ChoiceChip(label: Text(mode), selected: draftBlendMode == mode,
                    onSelected: (_) => setDraftState(() => draftBlendMode = mode)),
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
                      existing.shapeGradientEnabled = draftGradientEnabled;
                      existing.gradientStart = draftGradientStart;
                      existing.gradientEnd = draftGradientEnd;
                      existing.gradientStartOpacity = draftStartOpacity;
                      existing.gradientEndOpacity = draftEndOpacity;
                      existing.shapeBlendMode = draftBlendMode;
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
      Color(0xFF151A27), Color(0xFFA77E9C), Color(0xFFC9CBAA),
      Color(0xFFF4F1EA), Color(0xFF29283D), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF39384D), Color(0xFFB9B5C6), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
    _openToolPanel(5);
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF29283D),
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

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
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
                  hintText: 'Type your text', isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF242638),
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
            actionChip('Reset', Icons.restart_alt_rounded, () => _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; })),
            actionChip('Clear image', Icons.hide_image_outlined, () => _updateToolPanel(() => canvasBackgroundImageData = null)),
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


  void _openToolPanel(int index) {
    setState(() {
      activeTab = index;
      inlineEditor = null;
      showContextToolbar = true;
      if (index == 0) {
        draftCanvasWidth = canvasWidth;
        draftCanvasHeight = canvasHeight;
        draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
        canvasWidthController.text = '$canvasWidth';
        canvasHeightController.text = '$canvasHeight';
      }
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 68, minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: studioSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: studioBorder, width: 1),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: studioAccent),
              const SizedBox(height: 4),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Color(0xFFF4F1EA),
                  fontWeight: FontWeight.w700, letterSpacing: .15)),
            ]),
        ),
      ),
    ),
  );

  Widget _buildContextToolbar() {
    final layer = selected;
    if (activeTab == 0) {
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
        height: 82,
        color: const Color(0xFF29283D),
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
                dropdownColor: const Color(0xFF29283D),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Canvas preset',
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
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Canvas resized to $canvasWidth × $canvasHeight px.');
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

    if (inlineEditor == 'text' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: const Color(0xFF29283D),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          const Icon(Icons.edit, color: studioAccent, size: 19),
          const SizedBox(width: 8),
          Expanded(child: TextFormField(
            key: ValueKey('inline-text-${layer.id}'),
            initialValue: layer.text,
            onChanged: (value) {
              _recordHistoryOnceForInlineEdit(layer.id);
              _updateToolPanel(() => layer.text = value);
            },
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Type your text', isDense: true,
              border: UnderlineInputBorder(),
              hintStyle: TextStyle(color: Colors.white38),
            ),
          )),
          closeEditor(),
        ]),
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
                _updateToolPanel(() => currentPath.bezierPoints.add(
                  Offset(.15 + currentPath.bezierPoints.length * .14, .5)));
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() => path.bezierPoints.removeLast());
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
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval)
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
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

    if (inlineEditor == 'colour' && layer != null) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            children: studioSwatches.map((colour) => GestureDetector(
              onTap: () {
                _recordHistory();
                _updateToolPanel(() => layer.color = colour);
              },
              child: Container(
                width: 31, height: 31, margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: colour, shape: BoxShape.circle,
                  border: Border.all(color: layer.color == colour ? studioBlue : Colors.white38,
                    width: layer.color == colour ? 3 : 1),
                ),
              ),
            )).toList(),
          )),
          closeEditor(),
        ]),
      );
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, () => add(LayerKind.text));
        } else {
          addTool('Edit text', Icons.edit, () => setState(() {
            _inlineHistoryLayerId = null;
            inlineEditor = 'text';
          }));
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
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
          addTool('Rotate', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12));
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
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Canvas size', Icons.aspect_ratio, () { _openToolPanel(0); });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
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
    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: Color(0xFF29283D),
        border: Border(top: BorderSide(color: Color(0xFF39384D)), bottom: BorderSide(color: Color(0xFF343A46))),
      ),
      child: Row(children: [
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: actions),
        )),
        closeEditor(),
      ]),
    );
  }

  int? _inlineHistoryLayerId;
  void _recordHistoryOnceForInlineEdit(int layerId) {
    if (_inlineHistoryLayerId == layerId) return;
    _recordHistory();
    _inlineHistoryLayerId = layerId;
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: openTextTool,
        onFonts: showFontLibrary,
        onMore: showMoreTools,
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        zoom: zoom,
        zoomMode: zoomMode,
        onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
        onZoomReset: resetCanvasZoom,
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: openSelectedTools)),
          ])
        : Stack(fit: StackFit.expand, children: [
            _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer),
            if (layersPanelOpen) _buildFloatingLayersPanel(),
          ])),
      if (!desktop && showContextToolbar) _buildContextToolbar(),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onFonts, required this.onMore, required this.onUndo, required this.onDelete,
    required this.zoom, required this.zoomMode, required this.onZoomModeToggle, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onFonts, onMore, onUndo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle;
  final VoidCallback onZoomReset;

  Widget _headerAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool iconOnly = false}) =>
    Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF514D69).withValues(alpha: .72)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: const Color(0xFFC9CBAA)),
            if (!iconOnly) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .15)),
            ],
          ]),
        ),
      ),
    ));

  Widget _toolAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool destructive = false}) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: destructive ? const Color(0xFF3A2734) : const Color(0xFF242638),
            border: Border.all(color: destructive
              ? const Color(0xFF8F526D).withValues(alpha: .65)
              : const Color(0xFF39384D)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: destructive
              ? const Color(0xFFE7A6B8) : const Color(0xFFC9CBAA)),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(color: destructive
              ? const Color(0xFFF0C4D0) : const Color(0xFFF4F1EA),
              fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: .1)),
          ]),
        ),
      ),
    )),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 126,
    decoration: const BoxDecoration(
      color: Color(0xFF151A27),
      border: Border(bottom: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: Column(children: [
      SizedBox(height: 48, child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 13),
          child: Row(children: [
            Container(
              width: 29, height: 29,
              decoration: BoxDecoration(gradient: studioGradient,
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.layers_rounded, color: Color(0xFF151A27), size: 17),
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              const Text('VELTRIX', style: TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.55)),
            ],
            const Spacer(),
            _headerAction('Save project', 'Save', Icons.save_outlined, onSave, iconOnly: compact),
            const SizedBox(width: 7),
            _headerAction('Share / export', 'Export', Icons.ios_share_rounded, onShare, iconOnly: compact),
          ]),
        );
      })),
      Container(height: 1, color: const Color(0xFF39384D).withValues(alpha: .75)),
      SizedBox(height: 48, child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(children: [
          _toolAction('Add', 'Add', Icons.add_rounded, onAdd),
          _toolAction('Add text', 'Text', Icons.title_rounded, onText),
          _toolAction('Font Library', 'Fonts', Icons.font_download_outlined, onFonts),
          _toolAction('More tools', 'Tools', Icons.tune_rounded, onMore),
          _toolAction('Undo', 'Undo', Icons.undo_rounded, onUndo),
          _toolAction('Grid', 'Grid', Icons.grid_4x4_rounded, onGrid),
          _toolAction('Layers panel', 'Layers', Icons.layers_outlined, onLayers),
          if (onDelete != null)
            _toolAction('Delete selected object', 'Delete',
              Icons.delete_outline_rounded, onDelete!, destructive: true),
        ]),
      )),
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const Icon(Icons.zoom_in_map_rounded, size: 15, color: Color(0xFFC9CBAA)),
          const SizedBox(width: 7),
          Text('${(zoom * 100).round()}%', style: const TextStyle(color: Color(0xFFF4F1EA), fontSize: 10, fontWeight: FontWeight.w800)),
          const Spacer(),
          _headerAction(zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
            zoomMode ? 'Zooming' : 'Zoom', zoomMode ? Icons.pan_tool_alt_rounded : Icons.zoom_in_rounded, onZoomModeToggle),
          const SizedBox(width: 7),
          _headerAction('Return canvas to 100%', '100%', Icons.center_focus_strong_rounded, onZoomReset),
        ]),
      )),
    ]),
  );
}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  late MemoryImage _provider;

  @override
  void initState() {
    super.initState();
    _provider = MemoryImage(base64Decode(widget.imageData));
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) {
      _provider = MemoryImage(base64Decode(widget.imageData));
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Image(
      key: const ValueKey('veltrix-locked-canvas-background'),
      image: _provider,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    ),
  );
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.transformController, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final TransformationController transformController;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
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
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasContent = SizedBox(width: constraints.maxWidth, height: constraints.maxHeight,
         child: Center(child: RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 onMove: (delta) => onMove(layer.id, Offset(delta.dx, delta.dy * side / canvasHeightOnScreen), side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ))));;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF242638), Color(0xFF151A27)],
      )),
      // Keep the object-drag gesture arena completely free during normal
      // editing. InteractiveViewer is mounted only while zoom mode is active.
      child: zoomMode ? InteractiveViewer(
        transformationController: transformController,
        minScale: 1.0, maxScale: 5.0,
        panEnabled: true, scaleEnabled: true,
        boundaryMargin: const EdgeInsets.all(700),
        clipBehavior: Clip.hardEdge,
        child: canvasContent,
      ) : canvasContent,
    );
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
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, blendModeName: layer.shapeBlendMode)));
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
      content = FractionalTranslation(translation: Offset(-.5, -.5), child: Container(padding: const EdgeInsets.all(5),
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
        )));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasHeight,
      child: GestureDetector(
        key: ValueKey('canvas-layer-${layer.id}'),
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
      ..color = const Color(0xFFC9CBAA)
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
      border: Border.all(color: studioDark, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
    ),
    child: Icon(icon, size: 13, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF514D69), Color(0xFFA77E9C), Color(0xFFC9CBAA)];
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
      color: Color(0xFF242638),
      border: Border(top: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: SafeArea(top: false, child: Row(children: List.generate(5, (i) =>
      Expanded(child: InkWell(
        key: ValueKey('bottom-nav-${labels[i].toLowerCase()}'),
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: fw.Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 5),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.rotate(angle: i == 0 ? math.pi / 4 : 0, child: AnimatedContainer(
              duration: const Duration(milliseconds: 180), width: i == 0 ? 27 : 38, height: i == 0 ? 27 : 28,
              decoration: BoxDecoration(
                color: active == i ? studioBlue.withValues(alpha: .16) : const Color(0xFF1C2030),
                border: Border.all(color: active == i ? studioBlue.withValues(alpha: .8) : const Color(0xFF39384D)),
                shape: i == 2 ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: i == 2 ? null : i == 1 ? BorderRadius.circular(6)
                  : i == 3 ? BorderRadius.circular(3)
                  : i == 4 ? const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10), topRight: Radius.circular(3), bottomLeft: Radius.circular(3))
                  : BorderRadius.circular(8),
              ),
              child: Transform.rotate(angle: i == 0 ? -math.pi / 4 : 0, child: Icon(icons[i], size: 18,
                color: active == i ? studioBlue : const Color(0xFF858C9A))),
            )),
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
  Widget build(BuildContext context) => Container(color: const Color(0xFF29283D), child: Column(children: [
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
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF29283D),
    child: Column(children: [
      const ListTile(title: Text('LAYERS')),
      Expanded(child: ListView(children: layers.map((item) => ListTile(
        selected: item.id == selectedId,
        title: Text(item.name),
        onTap: () => onSelect(item.id),
      )).toList())),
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
  const _BezierPainter({required this.points, required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth});
  final List<Offset> points;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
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
    if (autoRefine && points.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = points.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(points[(i - 1 + count) % count]);
        final p1 = scaled(points[i % count]);
        final p2 = scaled(points[(i + 1) % count]);
        final p3 = scaled(points[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < points.length; i++) {
        final previous = scaled(points[i - 1]);
        final current = scaled(points[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == points.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && points.length > 2) path.close();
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
    oldDelegate.points != points || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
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
      fill.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          gradientStart.withValues(alpha: gradientStartOpacity.clamp(0.0, 1.0)),
          gradientEnd.withValues(alpha: gradientEndOpacity.clamp(0.0, 1.0)),
        ],
      ).createShader(rect);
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
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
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
, caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
          .trim();
        if (family.isEmpty || installedFonts.containsKey(family)) {
          skipped++;
          continue;
        }
        await _installFont(family, bytes, userImported: true, silent: true);
        if (installedFonts.containsKey(family)) {
          imported++;
        } else {
          failed++;
        }
        if (mounted) _fontLibraryRefresh?.call();
      }
      if (mounted) {
        _fontLibraryRefresh?.call();
        toast('Font import complete: $imported installed offline, $skipped skipped, $failed failed.');
      }
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> downloadFont(String family, {bool silent = false}) async {
    if (!appFontCatalog.containsKey(family) && !installedFonts.containsKey(family) && !silent) {
      toast('This font is not available in the bundled library.');
    }
  }


  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String? selectedUserFont;

    void applySelectedFont(String family, BuildContext sheetContext) {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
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
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('These fonts are built into VELTRIX STUDIO and ready to use offline.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: ListView.builder(
                    itemCount: appFontCatalog.length,
                    itemBuilder: (context, index) {
                      final family = appFontCatalog.keys.elementAt(index);
                      final installed = installedFonts.containsKey(family);
                      final isSelected = selectedAppFont == family;
                      return ListTile(
                        selected: isSelected,
                        leading: Icon(Icons.text_fields,
                          color: isSelected ? studioAccent : studioMuted),
                        title: Text(family, style: TextStyle(
                          color: Colors.white, fontFamily: installed ? family : null)),
                        subtitle: const Text('Included · Ready offline'),
                        trailing: Icon(isSelected ? Icons.radio_button_checked : Icons.check_circle_outline,
                          color: isSelected ? studioAccent : studioBlue),
                        onTap: () => setSheetState(() => selectedAppFont = family),
                      );
                    },
                  )),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Browse device and import fonts'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Browse your device to import TTF or OTF files.',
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
                        onPressed: () => applySelectedFont(selectedUserFont!, sheetContext),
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

    // Keep the complete visible object inside the artboard, not just its
    // top-left anchor. Text layers use a centred anchor; other layers use
    // their top-left anchor. Rotation and scale are included in the bounds.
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
    final direction = Directionality.of(context);
    var minDx = double.negativeInfinity;
    var maxDx = double.infinity;
    var minDy = double.negativeInfinity;
    var maxDy = double.infinity;

    for (final item in movingLayers) {
      Size contentSize;
      final isText = item.kind == LayerKind.text;
      if (isText) {
        final displayText =
            item.uppercase ? item.text.toUpperCase() : item.text;
        final textPadding =
            10.0 + (item.backgroundEnabled ? item.backgroundPadding * 2 : 0);
        final painter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
              fontSize: item.fontSize,
              height: 1,
              fontWeight: item.bold ? FontWeight.w800 : FontWeight.w400,
              fontStyle: item.italic ? FontStyle.italic : FontStyle.normal,
              fontFamily: item.fontFamily,
              letterSpacing: item.letterSpacing,
            ),
          ),
          textAlign: item.textAlign,
          textDirection: direction,
        )..layout(maxWidth: math.max(1.0, side - textPadding));
        contentSize = Size(
          painter.width + textPadding,
          painter.height + textPadding,
        );
      } else if (item.kind == LayerKind.shape) {
        contentSize = const Size(112, 112);
      } else if (item.kind == LayerKind.bezier) {
        contentSize = const Size(180, 180);
      } else {
        contentSize = item.imageData == null
            ? const Size(120, 90)
            : const Size(160, 160);
      }

      final scaledWidth = contentSize.width * item.scale;
      final scaledHeight = contentSize.height * item.scale;
      final cosine = math.cos(item.rotation).abs();
      final sine = math.sin(item.rotation).abs();
      final rotatedWidth = cosine * scaledWidth + sine * scaledHeight;
      final rotatedHeight = sine * scaledWidth + cosine * scaledHeight;

      // Leave a small inset on every edge so anti-aliased glyphs, image
      // pixels, strokes and selection outlines never appear clipped by the
      // artboard boundary. Bounds are calculated from the transformed visual
      // rectangle (including rotation), not the untransformed layout box.
      const edgeInset = 6.0;
      final horizontalInset = edgeInset / side;
      final verticalInset = edgeInset / canvasHeightOnScreen;
      final leftLimit = isText
          ? (rotatedWidth / 2 + edgeInset) / side
          : math.max(
              horizontalInset,
              (rotatedWidth - scaledWidth) / (2 * side) + horizontalInset);
      final rightLimit = isText
          ? 1 - (rotatedWidth / 2 + edgeInset) / side
          : 1 - (rotatedWidth + scaledWidth) / (2 * side) -
              horizontalInset;
      final topLimit = isText
          ? (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : math.max(
              verticalInset,
              (rotatedHeight - scaledHeight) /
                      (2 * canvasHeightOnScreen) +
                  verticalInset);
      final bottomLimit = isText
          ? 1 - (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : 1 - (rotatedHeight + scaledHeight) /
                  (2 * canvasHeightOnScreen) -
              verticalInset;

      // If an object is larger than the artboard, keep its anchor centred
      // rather than allowing repeated drags to push it farther off-canvas.
      final safeLeft = leftLimit <= rightLimit ? leftLimit : .5;
      final safeRight = leftLimit <= rightLimit ? rightLimit : .5;
      final safeTop = topLimit <= bottomLimit ? topLimit : .5;
      final safeBottom = topLimit <= bottomLimit ? bottomLimit : .5;
      minDx = math.max(minDx, safeLeft - item.x);
      maxDx = math.min(maxDx, safeRight - item.x);
      minDy = math.max(minDy, safeTop - item.y);
      maxDy = math.min(maxDy, safeBottom - item.y);
    }

    final requestedDx = delta.dx / side;
    final requestedDy = delta.dy / side;
    final boundedDx = minDx <= maxDx
        ? requestedDx.clamp(minDx, maxDx).toDouble()
        : 0.0;
    final boundedDy = minDy <= maxDy
        ? requestedDy.clamp(minDy, maxDy).toDouble()
        : 0.0;

    setState(() {
      for (final item in movingLayers) {
        item.x += boundedDx;
        item.y += boundedDy;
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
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
        backgroundColor: const Color(0xFF29283D),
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

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;
      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFINE YOUR SKETCH', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Choose how you want VELTRIX to turn this sketch into editable vector artwork.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'AUTO TRACE', 'Automatically detect the artwork outline and create a clean editable vector path.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep your sketch as a reference and build or adjust the vector path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = base64Encode(file.bytes!);
      if (mode == 'auto') {
        toast('Tracing sketch…');
        final points = await _traceSketch(file.bytes!);
        if (!mounted) return;
        if (points.length < 3) {
          toast('Could not find a clear outline. Try a darker sketch on a plain, high-contrast background, or choose Manual Trace.');
          return;
        }
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          reference.opacity = .32;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, '${file.name} — vector trace', LayerKind.bezier, x: .12, y: .18,
            color: const Color(0xFF151A27));
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierPoints = points;
          vector.bezierClosed = true;
          vector.bezierAutoRefine = true;
          vector.bezierStrokeWidth = 2.4;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Trace ready. Refine the outline if needed, then tap Okay to clean the artwork.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — tracing reference', LayerKind.image, x: .12, y: .18);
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
        toast('Manual trace ready. Your sketch is retained as a reference layer.');
      }
    } catch (error) {
      if (mounted) toast('Could not process sketch: $error');
    }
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
      if (referenceId != null) layers.removeWhere((item) => item.id == referenceId);
      path.bezierReferenceLayerId = null;
      path.bezierNeedsApproval = false;
      path.bezierShowNodes = false;
      path.name = path.name.replaceAll(' — vector trace', '').replaceAll('Manual logo trace', 'Logo');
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

  Future<List<Offset>> _traceSketch(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320, targetHeight: 320);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) { image.dispose(); codec.dispose(); return const []; }
    final w = image.width, h = image.height;
    final rgba = data.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    int pixelIndex(int x, int y) => (y * w + x) * 4;
    final corners = [pixelIndex(0,0), pixelIndex(w-1,0), pixelIndex(0,h-1), pixelIndex(w-1,h-1)];
    final bg = List<double>.generate(3, (c) =>
      corners.map((i) => rgba[i+c].toDouble()).reduce((a,b) => a+b) / corners.length);
    final backgroundAlpha = corners.map((i) => rgba[i+3].toDouble()).reduce((a,b) => a+b) / (corners.length * 255);
    final mask = List<bool>.filled(w*h, false);
    for (var y=0; y<h; y++) {
      for (var x=0; x<w; x++) {
        final i=pixelIndex(x,y);
        final alpha=rgba[i+3]/255;
        final distance=math.sqrt(math.pow(rgba[i]-bg[0],2)+math.pow(rgba[i+1]-bg[1],2)+math.pow(rgba[i+2]-bg[2],2));
        mask[y*w+x] = alpha > .18 && (backgroundAlpha < .2 || distance > 52);
      }
    }
    final start = mask.indexWhere((v) => v);
    if (start < 0) return const [];
    const dirs = <Offset>[Offset(0,-1),Offset(1,-1),Offset(1,0),Offset(1,1),Offset(0,1),Offset(-1,1),Offset(-1,0),Offset(-1,-1)];
    bool inside(int x,int y) => x>=0 && y>=0 && x<w && y<h && mask[y*w+x];
    var current=Offset((start%w).toDouble(),(start~/w).toDouble());
    var back=Offset(current.dx-1,current.dy);
    final first=current;
    final contour=<Offset>[];
    var guard=0;
    do {
      contour.add(current);
      final bx=back.dx.toInt()-current.dx.toInt();
      final by=back.dy.toInt()-current.dy.toInt();
      var backIndex=dirs.indexWhere((d)=>d.dx.toInt()==bx && d.dy.toInt()==by);
      if(backIndex<0) backIndex=6;
      var found=false;
      Offset next=current, nextBack=back;
      for(var step=1;step<=8;step++) {
        final index=(backIndex+step)%8;
        final d=dirs[index];
        final nx=current.dx.toInt()+d.dx.toInt(), ny=current.dy.toInt()+d.dy.toInt();
        if(inside(nx,ny)) {
          final previous=dirs[(index+7)%8];
          next=Offset(nx.toDouble(),ny.toDouble());
          nextBack=Offset(current.dx+previous.dx,current.dy+previous.dy);
          found=true;
          break;
        }
      }
      if(!found) break;
      back=nextBack;
      current=next;
      guard++;
    } while (!(current==first && guard>1) && guard<w*h);
    if(contour.length<8) return const [];
    final sampled=<Offset>[];
    final stride=math.max(1,(contour.length/140).ceil()).toInt();
    for(var i=0;i<contour.length;i+=stride) sampled.add(contour[i]);
    final minX=sampled.map((p)=>p.dx).reduce((a,b)=>math.min(a,b).toDouble()), maxX=sampled.map((p)=>p.dx).reduce((a,b)=>math.max(a,b).toDouble());
    final minY=sampled.map((p)=>p.dy).reduce((a,b)=>math.min(a,b).toDouble()), maxY=sampled.map((p)=>p.dy).reduce((a,b)=>math.max(a,b).toDouble());
    final spanX=math.max(1.0,maxX-minX).toDouble(), spanY=math.max(1.0,maxY-minY).toDouble();
    final scale=math.min(.88/spanX,.88/spanY).toDouble();
    final usedW=spanX*scale, usedH=spanY*scale;
    final offsetX=(1-usedW)/2, offsetY=(1-usedH)/2;
    return sampled.map((p)=>Offset(offsetX+(p.dx-minX)*scale,offsetY+(p.dy-minY)*scale)).toList();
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
      setState(() => canvasBackgroundImageData = base64Encode(bytes));
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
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
      backgroundColor: const Color(0xFF29283D),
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
                style: const TextStyle(color: studioAccent, fontSize: 11)),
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
    var draftGradientEnabled = existing.shapeGradientEnabled;
    var draftGradientStart = existing.gradientStart;
    var draftGradientEnd = existing.gradientEnd;
    var draftStartOpacity = existing.gradientStartOpacity.clamp(0.0, 1.0).toDouble();
    var draftEndOpacity = existing.gradientEndOpacity.clamp(0.0, 1.0).toDouble();
    var draftBlendMode = existing.shapeBlendMode;
    const palette = <Color>[
      Color(0xFFD5F36A), Color(0xFFF4F1E8), Color(0xFF151A27),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFFFFFFF),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
                const Expanded(child: Text('GRADIENT FILL',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Switch(value: draftGradientEnabled,
                  onChanged: (value) => setDraftState(() => draftGradientEnabled = value)),
              ]),
              if (draftGradientEnabled) ...[
                const Text('GRADIENT COLOURS', style: TextStyle(fontSize: 10,
                  letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  const Text('START', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 8),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientStart = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientStart == colour ? studioBlue : Colors.white30,
                            width: draftGradientStart == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  const Text('END', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 18),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientEnd = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientEnd == colour ? studioBlue : Colors.white30,
                            width: draftGradientEnd == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  Expanded(child: Text('START OPACITY  ${(draftStartOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                  Expanded(child: Text('END OPACITY  ${(draftEndOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                ]),
                Row(children: [
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftStartOpacity,
                    onChanged: (v) => setDraftState(() => draftStartOpacity = v))),
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftEndOpacity,
                    onChanged: (v) => setDraftState(() => draftEndOpacity = v))),
                ]),
                const SizedBox(height: 6),
              ],
              const Text('BLEND MODE', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final mode in ['Normal', 'Multiply', 'Screen', 'Overlay', 'Darken', 'Lighten', 'Difference', 'Add'])
                  ChoiceChip(label: Text(mode), selected: draftBlendMode == mode,
                    onSelected: (_) => setDraftState(() => draftBlendMode = mode)),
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
                      existing.shapeGradientEnabled = draftGradientEnabled;
                      existing.gradientStart = draftGradientStart;
                      existing.gradientEnd = draftGradientEnd;
                      existing.gradientStartOpacity = draftStartOpacity;
                      existing.gradientEndOpacity = draftEndOpacity;
                      existing.shapeBlendMode = draftBlendMode;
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
      Color(0xFF151A27), Color(0xFFA77E9C), Color(0xFFC9CBAA),
      Color(0xFFF4F1EA), Color(0xFF29283D), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF39384D), Color(0xFFB9B5C6), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
    _openToolPanel(5);
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF29283D),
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

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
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
                  hintText: 'Type your text', isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF242638),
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
            actionChip('Reset', Icons.restart_alt_rounded, () => _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; })),
            actionChip('Clear image', Icons.hide_image_outlined, () => _updateToolPanel(() => canvasBackgroundImageData = null)),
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


  void _openToolPanel(int index) {
    setState(() {
      activeTab = index;
      inlineEditor = null;
      showContextToolbar = true;
      if (index == 0) {
        draftCanvasWidth = canvasWidth;
        draftCanvasHeight = canvasHeight;
        draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
        canvasWidthController.text = '$canvasWidth';
        canvasHeightController.text = '$canvasHeight';
      }
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 68, minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: studioSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: studioBorder, width: 1),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: studioAccent),
              const SizedBox(height: 4),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Color(0xFFF4F1EA),
                  fontWeight: FontWeight.w700, letterSpacing: .15)),
            ]),
        ),
      ),
    ),
  );

  Widget _buildContextToolbar() {
    final layer = selected;
    if (activeTab == 0) {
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
        height: 82,
        color: const Color(0xFF29283D),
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
                dropdownColor: const Color(0xFF29283D),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Canvas preset',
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
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Canvas resized to $canvasWidth × $canvasHeight px.');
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

    if (inlineEditor == 'text' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: const Color(0xFF29283D),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          const Icon(Icons.edit, color: studioAccent, size: 19),
          const SizedBox(width: 8),
          Expanded(child: TextFormField(
            key: ValueKey('inline-text-${layer.id}'),
            initialValue: layer.text,
            onChanged: (value) {
              _recordHistoryOnceForInlineEdit(layer.id);
              _updateToolPanel(() => layer.text = value);
            },
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Type your text', isDense: true,
              border: UnderlineInputBorder(),
              hintStyle: TextStyle(color: Colors.white38),
            ),
          )),
          closeEditor(),
        ]),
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
                _updateToolPanel(() => currentPath.bezierPoints.add(
                  Offset(.15 + currentPath.bezierPoints.length * .14, .5)));
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() => path.bezierPoints.removeLast());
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
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval)
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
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

    if (inlineEditor == 'colour' && layer != null) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            children: studioSwatches.map((colour) => GestureDetector(
              onTap: () {
                _recordHistory();
                _updateToolPanel(() => layer.color = colour);
              },
              child: Container(
                width: 31, height: 31, margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: colour, shape: BoxShape.circle,
                  border: Border.all(color: layer.color == colour ? studioBlue : Colors.white38,
                    width: layer.color == colour ? 3 : 1),
                ),
              ),
            )).toList(),
          )),
          closeEditor(),
        ]),
      );
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, () => add(LayerKind.text));
        } else {
          addTool('Edit text', Icons.edit, () => setState(() {
            _inlineHistoryLayerId = null;
            inlineEditor = 'text';
          }));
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
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
          addTool('Rotate', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12));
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
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Canvas size', Icons.aspect_ratio, () { _openToolPanel(0); });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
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
    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: Color(0xFF29283D),
        border: Border(top: BorderSide(color: Color(0xFF39384D)), bottom: BorderSide(color: Color(0xFF343A46))),
      ),
      child: Row(children: [
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: actions),
        )),
        closeEditor(),
      ]),
    );
  }

  int? _inlineHistoryLayerId;
  void _recordHistoryOnceForInlineEdit(int layerId) {
    if (_inlineHistoryLayerId == layerId) return;
    _recordHistory();
    _inlineHistoryLayerId = layerId;
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: openTextTool,
        onFonts: showFontLibrary,
        onMore: showMoreTools,
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        zoom: zoom,
        zoomMode: zoomMode,
        onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
        onZoomReset: resetCanvasZoom,
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: openSelectedTools)),
          ])
        : Stack(fit: StackFit.expand, children: [
            _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer),
            if (layersPanelOpen) _buildFloatingLayersPanel(),
          ])),
      if (!desktop && showContextToolbar) _buildContextToolbar(),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onFonts, required this.onMore, required this.onUndo, required this.onDelete,
    required this.zoom, required this.zoomMode, required this.onZoomModeToggle, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onFonts, onMore, onUndo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle;
  final VoidCallback onZoomReset;

  Widget _headerAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool iconOnly = false}) =>
    Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF514D69).withValues(alpha: .72)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: const Color(0xFFC9CBAA)),
            if (!iconOnly) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .15)),
            ],
          ]),
        ),
      ),
    ));

  Widget _toolAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool destructive = false}) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: destructive ? const Color(0xFF3A2734) : const Color(0xFF242638),
            border: Border.all(color: destructive
              ? const Color(0xFF8F526D).withValues(alpha: .65)
              : const Color(0xFF39384D)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: destructive
              ? const Color(0xFFE7A6B8) : const Color(0xFFC9CBAA)),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(color: destructive
              ? const Color(0xFFF0C4D0) : const Color(0xFFF4F1EA),
              fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: .1)),
          ]),
        ),
      ),
    )),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 126,
    decoration: const BoxDecoration(
      color: Color(0xFF151A27),
      border: Border(bottom: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: Column(children: [
      SizedBox(height: 48, child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 13),
          child: Row(children: [
            Container(
              width: 29, height: 29,
              decoration: BoxDecoration(gradient: studioGradient,
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.layers_rounded, color: Color(0xFF151A27), size: 17),
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              const Text('VELTRIX', style: TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.55)),
            ],
            const Spacer(),
            _headerAction('Save project', 'Save', Icons.save_outlined, onSave, iconOnly: compact),
            const SizedBox(width: 7),
            _headerAction('Share / export', 'Export', Icons.ios_share_rounded, onShare, iconOnly: compact),
          ]),
        );
      })),
      Container(height: 1, color: const Color(0xFF39384D).withValues(alpha: .75)),
      SizedBox(height: 48, child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(children: [
          _toolAction('Add', 'Add', Icons.add_rounded, onAdd),
          _toolAction('Add text', 'Text', Icons.title_rounded, onText),
          _toolAction('Font Library', 'Fonts', Icons.font_download_outlined, onFonts),
          _toolAction('More tools', 'Tools', Icons.tune_rounded, onMore),
          _toolAction('Undo', 'Undo', Icons.undo_rounded, onUndo),
          _toolAction('Grid', 'Grid', Icons.grid_4x4_rounded, onGrid),
          _toolAction('Layers panel', 'Layers', Icons.layers_outlined, onLayers),
          if (onDelete != null)
            _toolAction('Delete selected object', 'Delete',
              Icons.delete_outline_rounded, onDelete!, destructive: true),
        ]),
      )),
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const Icon(Icons.zoom_in_map_rounded, size: 15, color: Color(0xFFC9CBAA)),
          const SizedBox(width: 7),
          Text('${(zoom * 100).round()}%', style: const TextStyle(color: Color(0xFFF4F1EA), fontSize: 10, fontWeight: FontWeight.w800)),
          const Spacer(),
          _headerAction(zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
            zoomMode ? 'Zooming' : 'Zoom', zoomMode ? Icons.pan_tool_alt_rounded : Icons.zoom_in_rounded, onZoomModeToggle),
          const SizedBox(width: 7),
          _headerAction('Return canvas to 100%', '100%', Icons.center_focus_strong_rounded, onZoomReset),
        ]),
      )),
    ]),
  );
}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  late MemoryImage _provider;

  @override
  void initState() {
    super.initState();
    _provider = MemoryImage(base64Decode(widget.imageData));
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) {
      _provider = MemoryImage(base64Decode(widget.imageData));
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Image(
      key: const ValueKey('veltrix-locked-canvas-background'),
      image: _provider,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    ),
  );
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.transformController, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final TransformationController transformController;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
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
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasContent = SizedBox(width: constraints.maxWidth, height: constraints.maxHeight,
         child: Center(child: RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 onMove: (delta) => onMove(layer.id, Offset(delta.dx, delta.dy * side / canvasHeightOnScreen), side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ))));;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF242638), Color(0xFF151A27)],
      )),
      // Keep the object-drag gesture arena completely free during normal
      // editing. InteractiveViewer is mounted only while zoom mode is active.
      child: zoomMode ? InteractiveViewer(
        transformationController: transformController,
        minScale: 1.0, maxScale: 5.0,
        panEnabled: true, scaleEnabled: true,
        boundaryMargin: const EdgeInsets.all(700),
        clipBehavior: Clip.hardEdge,
        child: canvasContent,
      ) : canvasContent,
    );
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
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, blendModeName: layer.shapeBlendMode)));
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
      content = FractionalTranslation(translation: Offset(-.5, -.5), child: Container(padding: const EdgeInsets.all(5),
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
        )));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasHeight,
      child: GestureDetector(
        key: ValueKey('canvas-layer-${layer.id}'),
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
      ..color = const Color(0xFFC9CBAA)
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
      border: Border.all(color: studioDark, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
    ),
    child: Icon(icon, size: 13, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF514D69), Color(0xFFA77E9C), Color(0xFFC9CBAA)];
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
      color: Color(0xFF242638),
      border: Border(top: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: SafeArea(top: false, child: Row(children: List.generate(5, (i) =>
      Expanded(child: InkWell(
        key: ValueKey('bottom-nav-${labels[i].toLowerCase()}'),
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: fw.Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 5),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.rotate(angle: i == 0 ? math.pi / 4 : 0, child: AnimatedContainer(
              duration: const Duration(milliseconds: 180), width: i == 0 ? 27 : 38, height: i == 0 ? 27 : 28,
              decoration: BoxDecoration(
                color: active == i ? studioBlue.withValues(alpha: .16) : const Color(0xFF1C2030),
                border: Border.all(color: active == i ? studioBlue.withValues(alpha: .8) : const Color(0xFF39384D)),
                shape: i == 2 ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: i == 2 ? null : i == 1 ? BorderRadius.circular(6)
                  : i == 3 ? BorderRadius.circular(3)
                  : i == 4 ? const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10), topRight: Radius.circular(3), bottomLeft: Radius.circular(3))
                  : BorderRadius.circular(8),
              ),
              child: Transform.rotate(angle: i == 0 ? -math.pi / 4 : 0, child: Icon(icons[i], size: 18,
                color: active == i ? studioBlue : const Color(0xFF858C9A))),
            )),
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
  Widget build(BuildContext context) => Container(color: const Color(0xFF29283D), child: Column(children: [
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
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF29283D),
    child: Column(children: [
      const ListTile(title: Text('LAYERS')),
      Expanded(child: ListView(children: layers.map((item) => ListTile(
        selected: item.id == selectedId,
        title: Text(item.name),
        onTap: () => onSelect(item.id),
      )).toList())),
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
  const _BezierPainter({required this.points, required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth});
  final List<Offset> points;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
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
    if (autoRefine && points.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = points.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(points[(i - 1 + count) % count]);
        final p1 = scaled(points[i % count]);
        final p2 = scaled(points[(i + 1) % count]);
        final p3 = scaled(points[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < points.length; i++) {
        final previous = scaled(points[i - 1]);
        final current = scaled(points[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == points.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && points.length > 2) path.close();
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
    oldDelegate.points != points || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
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
      fill.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          gradientStart.withValues(alpha: gradientStartOpacity.clamp(0.0, 1.0)),
          gradientEnd.withValues(alpha: gradientEndOpacity.clamp(0.0, 1.0)),
        ],
      ).createShader(rect);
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
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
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
, caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
          .trim();
        if (family.isEmpty || installedFonts.containsKey(family)) {
          skipped++;
          continue;
        }
        await _installFont(family, bytes, userImported: true, silent: true);
        if (installedFonts.containsKey(family)) {
          imported++;
        } else {
          failed++;
        }
        if (mounted) _fontLibraryRefresh?.call();
      }
      if (mounted) {
        _fontLibraryRefresh?.call();
        toast('Font import complete: $imported installed offline, $skipped skipped, $failed failed.');
      }
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> downloadFont(String family, {bool silent = false}) async {
    if (!appFontCatalog.containsKey(family) && !installedFonts.containsKey(family) && !silent) {
      toast('This font is not available in the bundled library.');
    }
  }


  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String? selectedUserFont;

    void applySelectedFont(String family, BuildContext sheetContext) {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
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
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('These fonts are built into VELTRIX STUDIO and ready to use offline.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: ListView.builder(
                    itemCount: appFontCatalog.length,
                    itemBuilder: (context, index) {
                      final family = appFontCatalog.keys.elementAt(index);
                      final installed = installedFonts.containsKey(family);
                      final isSelected = selectedAppFont == family;
                      return ListTile(
                        selected: isSelected,
                        leading: Icon(Icons.text_fields,
                          color: isSelected ? studioAccent : studioMuted),
                        title: Text(family, style: TextStyle(
                          color: Colors.white, fontFamily: installed ? family : null)),
                        subtitle: const Text('Included · Ready offline'),
                        trailing: Icon(isSelected ? Icons.radio_button_checked : Icons.check_circle_outline,
                          color: isSelected ? studioAccent : studioBlue),
                        onTap: () => setSheetState(() => selectedAppFont = family),
                      );
                    },
                  )),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Browse device and import fonts'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Browse your device to import TTF or OTF files.',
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
                        onPressed: () => applySelectedFont(selectedUserFont!, sheetContext),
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

    // Keep the complete visible object inside the artboard, not just its
    // top-left anchor. Text layers use a centred anchor; other layers use
    // their top-left anchor. Rotation and scale are included in the bounds.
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
    final direction = Directionality.of(context);
    var minDx = double.negativeInfinity;
    var maxDx = double.infinity;
    var minDy = double.negativeInfinity;
    var maxDy = double.infinity;

    for (final item in movingLayers) {
      Size contentSize;
      final isText = item.kind == LayerKind.text;
      if (isText) {
        final displayText =
            item.uppercase ? item.text.toUpperCase() : item.text;
        final textPadding =
            10.0 + (item.backgroundEnabled ? item.backgroundPadding * 2 : 0);
        final painter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
              fontSize: item.fontSize,
              height: 1,
              fontWeight: item.bold ? FontWeight.w800 : FontWeight.w400,
              fontStyle: item.italic ? FontStyle.italic : FontStyle.normal,
              fontFamily: item.fontFamily,
              letterSpacing: item.letterSpacing,
            ),
          ),
          textAlign: item.textAlign,
          textDirection: direction,
        )..layout(maxWidth: math.max(1.0, side - textPadding));
        contentSize = Size(
          painter.width + textPadding,
          painter.height + textPadding,
        );
      } else if (item.kind == LayerKind.shape) {
        contentSize = const Size(112, 112);
      } else if (item.kind == LayerKind.bezier) {
        contentSize = const Size(180, 180);
      } else {
        contentSize = item.imageData == null
            ? const Size(120, 90)
            : const Size(160, 160);
      }

      final scaledWidth = contentSize.width * item.scale;
      final scaledHeight = contentSize.height * item.scale;
      final cosine = math.cos(item.rotation).abs();
      final sine = math.sin(item.rotation).abs();
      final rotatedWidth = cosine * scaledWidth + sine * scaledHeight;
      final rotatedHeight = sine * scaledWidth + cosine * scaledHeight;

      // Leave a small inset on every edge so anti-aliased glyphs, image
      // pixels, strokes and selection outlines never appear clipped by the
      // artboard boundary. Bounds are calculated from the transformed visual
      // rectangle (including rotation), not the untransformed layout box.
      const edgeInset = 6.0;
      final horizontalInset = edgeInset / side;
      final verticalInset = edgeInset / canvasHeightOnScreen;
      final leftLimit = isText
          ? (rotatedWidth / 2 + edgeInset) / side
          : math.max(
              horizontalInset,
              (rotatedWidth - scaledWidth) / (2 * side) + horizontalInset);
      final rightLimit = isText
          ? 1 - (rotatedWidth / 2 + edgeInset) / side
          : 1 - (rotatedWidth + scaledWidth) / (2 * side) -
              horizontalInset;
      final topLimit = isText
          ? (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : math.max(
              verticalInset,
              (rotatedHeight - scaledHeight) /
                      (2 * canvasHeightOnScreen) +
                  verticalInset);
      final bottomLimit = isText
          ? 1 - (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : 1 - (rotatedHeight + scaledHeight) /
                  (2 * canvasHeightOnScreen) -
              verticalInset;

      // If an object is larger than the artboard, keep its anchor centred
      // rather than allowing repeated drags to push it farther off-canvas.
      final safeLeft = leftLimit <= rightLimit ? leftLimit : .5;
      final safeRight = leftLimit <= rightLimit ? rightLimit : .5;
      final safeTop = topLimit <= bottomLimit ? topLimit : .5;
      final safeBottom = topLimit <= bottomLimit ? bottomLimit : .5;
      minDx = math.max(minDx, safeLeft - item.x);
      maxDx = math.min(maxDx, safeRight - item.x);
      minDy = math.max(minDy, safeTop - item.y);
      maxDy = math.min(maxDy, safeBottom - item.y);
    }

    final requestedDx = delta.dx / side;
    final requestedDy = delta.dy / side;
    final boundedDx = minDx <= maxDx
        ? requestedDx.clamp(minDx, maxDx).toDouble()
        : 0.0;
    final boundedDy = minDy <= maxDy
        ? requestedDy.clamp(minDy, maxDy).toDouble()
        : 0.0;

    setState(() {
      for (final item in movingLayers) {
        item.x += boundedDx;
        item.y += boundedDy;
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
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
        backgroundColor: const Color(0xFF29283D),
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

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;
      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFINE YOUR SKETCH', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Choose how you want VELTRIX to turn this sketch into editable vector artwork.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'AUTO TRACE', 'Automatically detect the artwork outline and create a clean editable vector path.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep your sketch as a reference and build or adjust the vector path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = base64Encode(file.bytes!);
      if (mode == 'auto') {
        toast('Tracing sketch…');
        final points = await _traceSketch(file.bytes!);
        if (!mounted) return;
        if (points.length < 3) {
          toast('Could not find a clear outline. Try a darker sketch on a plain, high-contrast background, or choose Manual Trace.');
          return;
        }
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          reference.opacity = .32;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, '${file.name} — vector trace', LayerKind.bezier, x: .12, y: .18,
            color: const Color(0xFF151A27));
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierPoints = points;
          vector.bezierClosed = true;
          vector.bezierAutoRefine = true;
          vector.bezierStrokeWidth = 2.4;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Trace ready. Refine the outline if needed, then tap Okay to clean the artwork.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — tracing reference', LayerKind.image, x: .12, y: .18);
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
        toast('Manual trace ready. Your sketch is retained as a reference layer.');
      }
    } catch (error) {
      if (mounted) toast('Could not process sketch: $error');
    }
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
      if (referenceId != null) layers.removeWhere((item) => item.id == referenceId);
      path.bezierReferenceLayerId = null;
      path.bezierNeedsApproval = false;
      path.bezierShowNodes = false;
      path.name = path.name.replaceAll(' — vector trace', '').replaceAll('Manual logo trace', 'Logo');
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

  Future<List<Offset>> _traceSketch(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320, targetHeight: 320);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) { image.dispose(); codec.dispose(); return const []; }
    final w = image.width, h = image.height;
    final rgba = data.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    int pixelIndex(int x, int y) => (y * w + x) * 4;
    final corners = [pixelIndex(0,0), pixelIndex(w-1,0), pixelIndex(0,h-1), pixelIndex(w-1,h-1)];
    final bg = List<double>.generate(3, (c) =>
      corners.map((i) => rgba[i+c].toDouble()).reduce((a,b) => a+b) / corners.length);
    final backgroundAlpha = corners.map((i) => rgba[i+3].toDouble()).reduce((a,b) => a+b) / (corners.length * 255);
    final mask = List<bool>.filled(w*h, false);
    for (var y=0; y<h; y++) {
      for (var x=0; x<w; x++) {
        final i=pixelIndex(x,y);
        final alpha=rgba[i+3]/255;
        final distance=math.sqrt(math.pow(rgba[i]-bg[0],2)+math.pow(rgba[i+1]-bg[1],2)+math.pow(rgba[i+2]-bg[2],2));
        mask[y*w+x] = alpha > .18 && (backgroundAlpha < .2 || distance > 52);
      }
    }
    final start = mask.indexWhere((v) => v);
    if (start < 0) return const [];
    const dirs = <Offset>[Offset(0,-1),Offset(1,-1),Offset(1,0),Offset(1,1),Offset(0,1),Offset(-1,1),Offset(-1,0),Offset(-1,-1)];
    bool inside(int x,int y) => x>=0 && y>=0 && x<w && y<h && mask[y*w+x];
    var current=Offset((start%w).toDouble(),(start~/w).toDouble());
    var back=Offset(current.dx-1,current.dy);
    final first=current;
    final contour=<Offset>[];
    var guard=0;
    do {
      contour.add(current);
      final bx=back.dx.toInt()-current.dx.toInt();
      final by=back.dy.toInt()-current.dy.toInt();
      var backIndex=dirs.indexWhere((d)=>d.dx.toInt()==bx && d.dy.toInt()==by);
      if(backIndex<0) backIndex=6;
      var found=false;
      Offset next=current, nextBack=back;
      for(var step=1;step<=8;step++) {
        final index=(backIndex+step)%8;
        final d=dirs[index];
        final nx=current.dx.toInt()+d.dx.toInt(), ny=current.dy.toInt()+d.dy.toInt();
        if(inside(nx,ny)) {
          final previous=dirs[(index+7)%8];
          next=Offset(nx.toDouble(),ny.toDouble());
          nextBack=Offset(current.dx+previous.dx,current.dy+previous.dy);
          found=true;
          break;
        }
      }
      if(!found) break;
      back=nextBack;
      current=next;
      guard++;
    } while (!(current==first && guard>1) && guard<w*h);
    if(contour.length<8) return const [];
    final sampled=<Offset>[];
    final stride=math.max(1,(contour.length/140).ceil()).toInt();
    for(var i=0;i<contour.length;i+=stride) sampled.add(contour[i]);
    final minX=sampled.map((p)=>p.dx).reduce((a,b)=>math.min(a,b).toDouble()), maxX=sampled.map((p)=>p.dx).reduce((a,b)=>math.max(a,b).toDouble());
    final minY=sampled.map((p)=>p.dy).reduce((a,b)=>math.min(a,b).toDouble()), maxY=sampled.map((p)=>p.dy).reduce((a,b)=>math.max(a,b).toDouble());
    final spanX=math.max(1.0,maxX-minX).toDouble(), spanY=math.max(1.0,maxY-minY).toDouble();
    final scale=math.min(.88/spanX,.88/spanY).toDouble();
    final usedW=spanX*scale, usedH=spanY*scale;
    final offsetX=(1-usedW)/2, offsetY=(1-usedH)/2;
    return sampled.map((p)=>Offset(offsetX+(p.dx-minX)*scale,offsetY+(p.dy-minY)*scale)).toList();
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
      setState(() => canvasBackgroundImageData = base64Encode(bytes));
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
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
      backgroundColor: const Color(0xFF29283D),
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
                style: const TextStyle(color: studioAccent, fontSize: 11)),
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
    var draftGradientEnabled = existing.shapeGradientEnabled;
    var draftGradientStart = existing.gradientStart;
    var draftGradientEnd = existing.gradientEnd;
    var draftStartOpacity = existing.gradientStartOpacity.clamp(0.0, 1.0).toDouble();
    var draftEndOpacity = existing.gradientEndOpacity.clamp(0.0, 1.0).toDouble();
    var draftBlendMode = existing.shapeBlendMode;
    const palette = <Color>[
      Color(0xFFD5F36A), Color(0xFFF4F1E8), Color(0xFF151A27),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFFFFFFF),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
                const Expanded(child: Text('GRADIENT FILL',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Switch(value: draftGradientEnabled,
                  onChanged: (value) => setDraftState(() => draftGradientEnabled = value)),
              ]),
              if (draftGradientEnabled) ...[
                const Text('GRADIENT COLOURS', style: TextStyle(fontSize: 10,
                  letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  const Text('START', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 8),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientStart = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientStart == colour ? studioBlue : Colors.white30,
                            width: draftGradientStart == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  const Text('END', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 18),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientEnd = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientEnd == colour ? studioBlue : Colors.white30,
                            width: draftGradientEnd == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  Expanded(child: Text('START OPACITY  ${(draftStartOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                  Expanded(child: Text('END OPACITY  ${(draftEndOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                ]),
                Row(children: [
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftStartOpacity,
                    onChanged: (v) => setDraftState(() => draftStartOpacity = v))),
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftEndOpacity,
                    onChanged: (v) => setDraftState(() => draftEndOpacity = v))),
                ]),
                const SizedBox(height: 6),
              ],
              const Text('BLEND MODE', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final mode in ['Normal', 'Multiply', 'Screen', 'Overlay', 'Darken', 'Lighten', 'Difference', 'Add'])
                  ChoiceChip(label: Text(mode), selected: draftBlendMode == mode,
                    onSelected: (_) => setDraftState(() => draftBlendMode = mode)),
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
                      existing.shapeGradientEnabled = draftGradientEnabled;
                      existing.gradientStart = draftGradientStart;
                      existing.gradientEnd = draftGradientEnd;
                      existing.gradientStartOpacity = draftStartOpacity;
                      existing.gradientEndOpacity = draftEndOpacity;
                      existing.shapeBlendMode = draftBlendMode;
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
      Color(0xFF151A27), Color(0xFFA77E9C), Color(0xFFC9CBAA),
      Color(0xFFF4F1EA), Color(0xFF29283D), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF39384D), Color(0xFFB9B5C6), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
    _openToolPanel(5);
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF29283D),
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

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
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
                  hintText: 'Type your text', isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF242638),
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
            actionChip('Reset', Icons.restart_alt_rounded, () => _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; })),
            actionChip('Clear image', Icons.hide_image_outlined, () => _updateToolPanel(() => canvasBackgroundImageData = null)),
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


  void _openToolPanel(int index) {
    setState(() {
      activeTab = index;
      inlineEditor = null;
      showContextToolbar = true;
      if (index == 0) {
        draftCanvasWidth = canvasWidth;
        draftCanvasHeight = canvasHeight;
        draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
        canvasWidthController.text = '$canvasWidth';
        canvasHeightController.text = '$canvasHeight';
      }
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 68, minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: studioSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: studioBorder, width: 1),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: studioAccent),
              const SizedBox(height: 4),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Color(0xFFF4F1EA),
                  fontWeight: FontWeight.w700, letterSpacing: .15)),
            ]),
        ),
      ),
    ),
  );

  Widget _buildContextToolbar() {
    final layer = selected;
    if (activeTab == 0) {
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
        height: 82,
        color: const Color(0xFF29283D),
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
                dropdownColor: const Color(0xFF29283D),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Canvas preset',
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
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Canvas resized to $canvasWidth × $canvasHeight px.');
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

    if (inlineEditor == 'text' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: const Color(0xFF29283D),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          const Icon(Icons.edit, color: studioAccent, size: 19),
          const SizedBox(width: 8),
          Expanded(child: TextFormField(
            key: ValueKey('inline-text-${layer.id}'),
            initialValue: layer.text,
            onChanged: (value) {
              _recordHistoryOnceForInlineEdit(layer.id);
              _updateToolPanel(() => layer.text = value);
            },
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Type your text', isDense: true,
              border: UnderlineInputBorder(),
              hintStyle: TextStyle(color: Colors.white38),
            ),
          )),
          closeEditor(),
        ]),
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
                _updateToolPanel(() => currentPath.bezierPoints.add(
                  Offset(.15 + currentPath.bezierPoints.length * .14, .5)));
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() => path.bezierPoints.removeLast());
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
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval)
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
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

    if (inlineEditor == 'colour' && layer != null) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            children: studioSwatches.map((colour) => GestureDetector(
              onTap: () {
                _recordHistory();
                _updateToolPanel(() => layer.color = colour);
              },
              child: Container(
                width: 31, height: 31, margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: colour, shape: BoxShape.circle,
                  border: Border.all(color: layer.color == colour ? studioBlue : Colors.white38,
                    width: layer.color == colour ? 3 : 1),
                ),
              ),
            )).toList(),
          )),
          closeEditor(),
        ]),
      );
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, () => add(LayerKind.text));
        } else {
          addTool('Edit text', Icons.edit, () => setState(() {
            _inlineHistoryLayerId = null;
            inlineEditor = 'text';
          }));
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
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
          addTool('Rotate', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12));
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
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Canvas size', Icons.aspect_ratio, () { _openToolPanel(0); });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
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
    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: Color(0xFF29283D),
        border: Border(top: BorderSide(color: Color(0xFF39384D)), bottom: BorderSide(color: Color(0xFF343A46))),
      ),
      child: Row(children: [
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: actions),
        )),
        closeEditor(),
      ]),
    );
  }

  int? _inlineHistoryLayerId;
  void _recordHistoryOnceForInlineEdit(int layerId) {
    if (_inlineHistoryLayerId == layerId) return;
    _recordHistory();
    _inlineHistoryLayerId = layerId;
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: openTextTool,
        onFonts: showFontLibrary,
        onMore: showMoreTools,
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        zoom: zoom,
        zoomMode: zoomMode,
        onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
        onZoomReset: resetCanvasZoom,
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: openSelectedTools)),
          ])
        : Stack(fit: StackFit.expand, children: [
            _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer),
            if (layersPanelOpen) _buildFloatingLayersPanel(),
          ])),
      if (!desktop && showContextToolbar) _buildContextToolbar(),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onFonts, required this.onMore, required this.onUndo, required this.onDelete,
    required this.zoom, required this.zoomMode, required this.onZoomModeToggle, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onFonts, onMore, onUndo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle;
  final VoidCallback onZoomReset;

  Widget _headerAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool iconOnly = false}) =>
    Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF514D69).withValues(alpha: .72)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: const Color(0xFFC9CBAA)),
            if (!iconOnly) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .15)),
            ],
          ]),
        ),
      ),
    ));

  Widget _toolAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool destructive = false}) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: destructive ? const Color(0xFF3A2734) : const Color(0xFF242638),
            border: Border.all(color: destructive
              ? const Color(0xFF8F526D).withValues(alpha: .65)
              : const Color(0xFF39384D)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: destructive
              ? const Color(0xFFE7A6B8) : const Color(0xFFC9CBAA)),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(color: destructive
              ? const Color(0xFFF0C4D0) : const Color(0xFFF4F1EA),
              fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: .1)),
          ]),
        ),
      ),
    )),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 126,
    decoration: const BoxDecoration(
      color: Color(0xFF151A27),
      border: Border(bottom: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: Column(children: [
      SizedBox(height: 48, child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 13),
          child: Row(children: [
            Container(
              width: 29, height: 29,
              decoration: BoxDecoration(gradient: studioGradient,
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.layers_rounded, color: Color(0xFF151A27), size: 17),
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              const Text('VELTRIX', style: TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.55)),
            ],
            const Spacer(),
            _headerAction('Save project', 'Save', Icons.save_outlined, onSave, iconOnly: compact),
            const SizedBox(width: 7),
            _headerAction('Share / export', 'Export', Icons.ios_share_rounded, onShare, iconOnly: compact),
          ]),
        );
      })),
      Container(height: 1, color: const Color(0xFF39384D).withValues(alpha: .75)),
      SizedBox(height: 48, child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(children: [
          _toolAction('Add', 'Add', Icons.add_rounded, onAdd),
          _toolAction('Add text', 'Text', Icons.title_rounded, onText),
          _toolAction('Font Library', 'Fonts', Icons.font_download_outlined, onFonts),
          _toolAction('More tools', 'Tools', Icons.tune_rounded, onMore),
          _toolAction('Undo', 'Undo', Icons.undo_rounded, onUndo),
          _toolAction('Grid', 'Grid', Icons.grid_4x4_rounded, onGrid),
          _toolAction('Layers panel', 'Layers', Icons.layers_outlined, onLayers),
          if (onDelete != null)
            _toolAction('Delete selected object', 'Delete',
              Icons.delete_outline_rounded, onDelete!, destructive: true),
        ]),
      )),
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const Icon(Icons.zoom_in_map_rounded, size: 15, color: Color(0xFFC9CBAA)),
          const SizedBox(width: 7),
          Text('${(zoom * 100).round()}%', style: const TextStyle(color: Color(0xFFF4F1EA), fontSize: 10, fontWeight: FontWeight.w800)),
          const Spacer(),
          _headerAction(zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
            zoomMode ? 'Zooming' : 'Zoom', zoomMode ? Icons.pan_tool_alt_rounded : Icons.zoom_in_rounded, onZoomModeToggle),
          const SizedBox(width: 7),
          _headerAction('Return canvas to 100%', '100%', Icons.center_focus_strong_rounded, onZoomReset),
        ]),
      )),
    ]),
  );
}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  late MemoryImage _provider;

  @override
  void initState() {
    super.initState();
    _provider = MemoryImage(base64Decode(widget.imageData));
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) {
      _provider = MemoryImage(base64Decode(widget.imageData));
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Image(
      key: const ValueKey('veltrix-locked-canvas-background'),
      image: _provider,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    ),
  );
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.transformController, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final TransformationController transformController;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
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
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasContent = SizedBox(width: constraints.maxWidth, height: constraints.maxHeight,
         child: Center(child: RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 onMove: (delta) => onMove(layer.id, Offset(delta.dx, delta.dy * side / canvasHeightOnScreen), side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ))));;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF242638), Color(0xFF151A27)],
      )),
      // Keep the object-drag gesture arena completely free during normal
      // editing. InteractiveViewer is mounted only while zoom mode is active.
      child: zoomMode ? InteractiveViewer(
        transformationController: transformController,
        minScale: 1.0, maxScale: 5.0,
        panEnabled: true, scaleEnabled: true,
        boundaryMargin: const EdgeInsets.all(700),
        clipBehavior: Clip.hardEdge,
        child: canvasContent,
      ) : canvasContent,
    );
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
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, blendModeName: layer.shapeBlendMode)));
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
      content = FractionalTranslation(translation: Offset(-.5, -.5), child: Container(padding: const EdgeInsets.all(5),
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
        )));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasHeight,
      child: GestureDetector(
        key: ValueKey('canvas-layer-${layer.id}'),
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
      ..color = const Color(0xFFC9CBAA)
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
      border: Border.all(color: studioDark, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
    ),
    child: Icon(icon, size: 13, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF514D69), Color(0xFFA77E9C), Color(0xFFC9CBAA)];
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
      color: Color(0xFF242638),
      border: Border(top: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: SafeArea(top: false, child: Row(children: List.generate(5, (i) =>
      Expanded(child: InkWell(
        key: ValueKey('bottom-nav-${labels[i].toLowerCase()}'),
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: fw.Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 5),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.rotate(angle: i == 0 ? math.pi / 4 : 0, child: AnimatedContainer(
              duration: const Duration(milliseconds: 180), width: i == 0 ? 27 : 38, height: i == 0 ? 27 : 28,
              decoration: BoxDecoration(
                color: active == i ? studioBlue.withValues(alpha: .16) : const Color(0xFF1C2030),
                border: Border.all(color: active == i ? studioBlue.withValues(alpha: .8) : const Color(0xFF39384D)),
                shape: i == 2 ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: i == 2 ? null : i == 1 ? BorderRadius.circular(6)
                  : i == 3 ? BorderRadius.circular(3)
                  : i == 4 ? const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10), topRight: Radius.circular(3), bottomLeft: Radius.circular(3))
                  : BorderRadius.circular(8),
              ),
              child: Transform.rotate(angle: i == 0 ? -math.pi / 4 : 0, child: Icon(icons[i], size: 18,
                color: active == i ? studioBlue : const Color(0xFF858C9A))),
            )),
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
  Widget build(BuildContext context) => Container(color: const Color(0xFF29283D), child: Column(children: [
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
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF29283D),
    child: Column(children: [
      const ListTile(title: Text('LAYERS')),
      Expanded(child: ListView(children: layers.map((item) => ListTile(
        selected: item.id == selectedId,
        title: Text(item.name),
        onTap: () => onSelect(item.id),
      )).toList())),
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
  const _BezierPainter({required this.points, required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth});
  final List<Offset> points;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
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
    if (autoRefine && points.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = points.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(points[(i - 1 + count) % count]);
        final p1 = scaled(points[i % count]);
        final p2 = scaled(points[(i + 1) % count]);
        final p3 = scaled(points[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < points.length; i++) {
        final previous = scaled(points[i - 1]);
        final current = scaled(points[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == points.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && points.length > 2) path.close();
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
    oldDelegate.points != points || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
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
      fill.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          gradientStart.withValues(alpha: gradientStartOpacity.clamp(0.0, 1.0)),
          gradientEnd.withValues(alpha: gradientEndOpacity.clamp(0.0, 1.0)),
        ],
      ).createShader(rect);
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
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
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
, caseSensitive: false), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
          .trim();
        if (family.isEmpty || installedFonts.containsKey(family)) {
          skipped++;
          continue;
        }
        await _installFont(family, bytes, userImported: true, silent: true);
        if (installedFonts.containsKey(family)) {
          imported++;
        } else {
          failed++;
        }
        if (mounted) _fontLibraryRefresh?.call();
      }
      if (mounted) {
        _fontLibraryRefresh?.call();
        toast('Font import complete: $imported installed offline, $skipped skipped, $failed failed.');
      }
    } catch (error) {
      toast('Font import failed: $error');
    }
  }

  Future<void> downloadFont(String family, {bool silent = false}) async {
    if (!appFontCatalog.containsKey(family) && !installedFonts.containsKey(family) && !silent) {
      toast('This font is not available in the bundled library.');
    }
  }


  void showFontLibrary({int initialTab = 0}) {
    String? selectedAppFont;
    String? selectedUserFont;

    void applySelectedFont(String family, BuildContext sheetContext) {
      final layer = selected;
      if (layer == null || layer.kind != LayerKind.text) {
        toast('Select a text layer first, then choose Use font.');
        return;
      }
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
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('These fonts are built into VELTRIX STUDIO and ready to use offline.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: ListView.builder(
                    itemCount: appFontCatalog.length,
                    itemBuilder: (context, index) {
                      final family = appFontCatalog.keys.elementAt(index);
                      final installed = installedFonts.containsKey(family);
                      final isSelected = selectedAppFont == family;
                      return ListTile(
                        selected: isSelected,
                        leading: Icon(Icons.text_fields,
                          color: isSelected ? studioAccent : studioMuted),
                        title: Text(family, style: TextStyle(
                          color: Colors.white, fontFamily: installed ? family : null)),
                        subtitle: const Text('Included · Ready offline'),
                        trailing: Icon(isSelected ? Icons.radio_button_checked : Icons.check_circle_outline,
                          color: isSelected ? studioAccent : studioBlue),
                        onTap: () => setSheetState(() => selectedAppFont = family),
                      );
                    },
                  )),
                  if (selectedAppFont != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(width: double.infinity, child: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Use selected font'),
                        onPressed: () async {
                          final family = selectedAppFont!;
                          applySelectedFont(family, sheetContext);
                        },
                      )),
                    ),
                ]),
                Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SizedBox(width: double.infinity, child: OutlinedButton.icon(
                      onPressed: importFont,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Browse device and import fonts'),
                    )),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(alignment: Alignment.centerLeft,
                      child: Text('Select a font below, then choose Use selected font.',
                        style: TextStyle(color: studioMuted, fontSize: 11))),
                  ),
                  Expanded(child: userImportedFonts.isEmpty
                    ? const Center(child: Text('No personal fonts yet. Browse your device to import TTF or OTF files.',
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
                        onPressed: () => applySelectedFont(selectedUserFont!, sheetContext),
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

    // Keep the complete visible object inside the artboard, not just its
    // top-left anchor. Text layers use a centred anchor; other layers use
    // their top-left anchor. Rotation and scale are included in the bounds.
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
    final direction = Directionality.of(context);
    var minDx = double.negativeInfinity;
    var maxDx = double.infinity;
    var minDy = double.negativeInfinity;
    var maxDy = double.infinity;

    for (final item in movingLayers) {
      Size contentSize;
      final isText = item.kind == LayerKind.text;
      if (isText) {
        final displayText =
            item.uppercase ? item.text.toUpperCase() : item.text;
        final textPadding =
            10.0 + (item.backgroundEnabled ? item.backgroundPadding * 2 : 0);
        final painter = TextPainter(
          text: TextSpan(
            text: displayText,
            style: TextStyle(
              fontSize: item.fontSize,
              height: 1,
              fontWeight: item.bold ? FontWeight.w800 : FontWeight.w400,
              fontStyle: item.italic ? FontStyle.italic : FontStyle.normal,
              fontFamily: item.fontFamily,
              letterSpacing: item.letterSpacing,
            ),
          ),
          textAlign: item.textAlign,
          textDirection: direction,
        )..layout(maxWidth: math.max(1.0, side - textPadding));
        contentSize = Size(
          painter.width + textPadding,
          painter.height + textPadding,
        );
      } else if (item.kind == LayerKind.shape) {
        contentSize = const Size(112, 112);
      } else if (item.kind == LayerKind.bezier) {
        contentSize = const Size(180, 180);
      } else {
        contentSize = item.imageData == null
            ? const Size(120, 90)
            : const Size(160, 160);
      }

      final scaledWidth = contentSize.width * item.scale;
      final scaledHeight = contentSize.height * item.scale;
      final cosine = math.cos(item.rotation).abs();
      final sine = math.sin(item.rotation).abs();
      final rotatedWidth = cosine * scaledWidth + sine * scaledHeight;
      final rotatedHeight = sine * scaledWidth + cosine * scaledHeight;

      // Leave a small inset on every edge so anti-aliased glyphs, image
      // pixels, strokes and selection outlines never appear clipped by the
      // artboard boundary. Bounds are calculated from the transformed visual
      // rectangle (including rotation), not the untransformed layout box.
      const edgeInset = 6.0;
      final horizontalInset = edgeInset / side;
      final verticalInset = edgeInset / canvasHeightOnScreen;
      final leftLimit = isText
          ? (rotatedWidth / 2 + edgeInset) / side
          : math.max(
              horizontalInset,
              (rotatedWidth - scaledWidth) / (2 * side) + horizontalInset);
      final rightLimit = isText
          ? 1 - (rotatedWidth / 2 + edgeInset) / side
          : 1 - (rotatedWidth + scaledWidth) / (2 * side) -
              horizontalInset;
      final topLimit = isText
          ? (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : math.max(
              verticalInset,
              (rotatedHeight - scaledHeight) /
                      (2 * canvasHeightOnScreen) +
                  verticalInset);
      final bottomLimit = isText
          ? 1 - (rotatedHeight / 2 + edgeInset) / canvasHeightOnScreen
          : 1 - (rotatedHeight + scaledHeight) /
                  (2 * canvasHeightOnScreen) -
              verticalInset;

      // If an object is larger than the artboard, keep its anchor centred
      // rather than allowing repeated drags to push it farther off-canvas.
      final safeLeft = leftLimit <= rightLimit ? leftLimit : .5;
      final safeRight = leftLimit <= rightLimit ? rightLimit : .5;
      final safeTop = topLimit <= bottomLimit ? topLimit : .5;
      final safeBottom = topLimit <= bottomLimit ? bottomLimit : .5;
      minDx = math.max(minDx, safeLeft - item.x);
      maxDx = math.min(maxDx, safeRight - item.x);
      minDy = math.max(minDy, safeTop - item.y);
      maxDy = math.min(maxDy, safeBottom - item.y);
    }

    final requestedDx = delta.dx / side;
    final requestedDy = delta.dy / side;
    final boundedDx = minDx <= maxDx
        ? requestedDx.clamp(minDx, maxDx).toDouble()
        : 0.0;
    final boundedDy = minDy <= maxDy
        ? requestedDy.clamp(minDy, maxDy).toDouble()
        : 0.0;

    setState(() {
      for (final item in movingLayers) {
        item.x += boundedDx;
        item.y += boundedDy;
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
      'backgroundColors': canvasBackgroundColors.map((color) => color.value).toList(),
      'backgroundImageData': canvasBackgroundImageData},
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
        backgroundColor: const Color(0xFF29283D),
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

  Future<void> importBezierSketch() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
      if (picked == null || picked.files.single.bytes == null) return;
      final file = picked.files.single;
      if (!mounted) return;
      final mode = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: studioPanel,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFINE YOUR SKETCH', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 7),
            const Text('Choose how you want VELTRIX to turn this sketch into editable vector artwork.', style: TextStyle(color: studioMuted)),
            const SizedBox(height: 18),
            _sketchModeTile(sheetContext, 'AUTO TRACE', 'Automatically detect the artwork outline and create a clean editable vector path.', Icons.auto_awesome_rounded, 'auto'),
            const SizedBox(height: 10),
            _sketchModeTile(sheetContext, 'MANUAL TRACE', 'Keep your sketch as a reference and build or adjust the vector path yourself.', Icons.gesture_rounded, 'manual'),
          ]),
        )),
      );
      if (mode == null || !mounted) return;
      final encoded = base64Encode(file.bytes!);
      if (mode == 'auto') {
        toast('Tracing sketch…');
        final points = await _traceSketch(file.bytes!);
        if (!mounted) return;
        if (points.length < 3) {
          toast('Could not find a clear outline. Try a darker sketch on a plain, high-contrast background, or choose Manual Trace.');
          return;
        }
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — reference', LayerKind.image, x: .12, y: .18);
          reference.imageData = encoded;
          reference.opacity = .32;
          layers.insert(0, reference);
          final vector = DesignLayer(nextId++, '${file.name} — vector trace', LayerKind.bezier, x: .12, y: .18,
            color: const Color(0xFF151A27));
          vector.bezierReferenceLayerId = reference.id;
          vector.bezierNeedsApproval = true;
          vector.bezierShowNodes = true;
          vector.bezierPoints = points;
          vector.bezierClosed = true;
          vector.bezierAutoRefine = true;
          vector.bezierStrokeWidth = 2.4;
          layers.insert(0, vector);
          selectedId = vector.id;
          selectedIds..clear()..add(vector.id);
          activeTab = 1;
          inlineEditor = 'bezier';
          showContextToolbar = true;
        });
        _toolPanelSetState?.call(() {});
        toast('Trace ready. Refine the outline if needed, then tap Okay to clean the artwork.');
      } else {
        _recordHistory();
        setState(() {
          final reference = DesignLayer(nextId++, '${file.name} — tracing reference', LayerKind.image, x: .12, y: .18);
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
        toast('Manual trace ready. Your sketch is retained as a reference layer.');
      }
    } catch (error) {
      if (mounted) toast('Could not process sketch: $error');
    }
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
      if (referenceId != null) layers.removeWhere((item) => item.id == referenceId);
      path.bezierReferenceLayerId = null;
      path.bezierNeedsApproval = false;
      path.bezierShowNodes = false;
      path.name = path.name.replaceAll(' — vector trace', '').replaceAll('Manual logo trace', 'Logo');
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

  Future<List<Offset>> _traceSketch(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320, targetHeight: 320);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) { image.dispose(); codec.dispose(); return const []; }
    final w = image.width, h = image.height;
    final rgba = data.buffer.asUint8List();
    image.dispose();
    codec.dispose();
    int pixelIndex(int x, int y) => (y * w + x) * 4;
    final corners = [pixelIndex(0,0), pixelIndex(w-1,0), pixelIndex(0,h-1), pixelIndex(w-1,h-1)];
    final bg = List<double>.generate(3, (c) =>
      corners.map((i) => rgba[i+c].toDouble()).reduce((a,b) => a+b) / corners.length);
    final backgroundAlpha = corners.map((i) => rgba[i+3].toDouble()).reduce((a,b) => a+b) / (corners.length * 255);
    final mask = List<bool>.filled(w*h, false);
    for (var y=0; y<h; y++) {
      for (var x=0; x<w; x++) {
        final i=pixelIndex(x,y);
        final alpha=rgba[i+3]/255;
        final distance=math.sqrt(math.pow(rgba[i]-bg[0],2)+math.pow(rgba[i+1]-bg[1],2)+math.pow(rgba[i+2]-bg[2],2));
        mask[y*w+x] = alpha > .18 && (backgroundAlpha < .2 || distance > 52);
      }
    }
    final start = mask.indexWhere((v) => v);
    if (start < 0) return const [];
    const dirs = <Offset>[Offset(0,-1),Offset(1,-1),Offset(1,0),Offset(1,1),Offset(0,1),Offset(-1,1),Offset(-1,0),Offset(-1,-1)];
    bool inside(int x,int y) => x>=0 && y>=0 && x<w && y<h && mask[y*w+x];
    var current=Offset((start%w).toDouble(),(start~/w).toDouble());
    var back=Offset(current.dx-1,current.dy);
    final first=current;
    final contour=<Offset>[];
    var guard=0;
    do {
      contour.add(current);
      final bx=back.dx.toInt()-current.dx.toInt();
      final by=back.dy.toInt()-current.dy.toInt();
      var backIndex=dirs.indexWhere((d)=>d.dx.toInt()==bx && d.dy.toInt()==by);
      if(backIndex<0) backIndex=6;
      var found=false;
      Offset next=current, nextBack=back;
      for(var step=1;step<=8;step++) {
        final index=(backIndex+step)%8;
        final d=dirs[index];
        final nx=current.dx.toInt()+d.dx.toInt(), ny=current.dy.toInt()+d.dy.toInt();
        if(inside(nx,ny)) {
          final previous=dirs[(index+7)%8];
          next=Offset(nx.toDouble(),ny.toDouble());
          nextBack=Offset(current.dx+previous.dx,current.dy+previous.dy);
          found=true;
          break;
        }
      }
      if(!found) break;
      back=nextBack;
      current=next;
      guard++;
    } while (!(current==first && guard>1) && guard<w*h);
    if(contour.length<8) return const [];
    final sampled=<Offset>[];
    final stride=math.max(1,(contour.length/140).ceil()).toInt();
    for(var i=0;i<contour.length;i+=stride) sampled.add(contour[i]);
    final minX=sampled.map((p)=>p.dx).reduce((a,b)=>math.min(a,b).toDouble()), maxX=sampled.map((p)=>p.dx).reduce((a,b)=>math.max(a,b).toDouble());
    final minY=sampled.map((p)=>p.dy).reduce((a,b)=>math.min(a,b).toDouble()), maxY=sampled.map((p)=>p.dy).reduce((a,b)=>math.max(a,b).toDouble());
    final spanX=math.max(1.0,maxX-minX).toDouble(), spanY=math.max(1.0,maxY-minY).toDouble();
    final scale=math.min(.88/spanX,.88/spanY).toDouble();
    final usedW=spanX*scale, usedH=spanY*scale;
    final offsetX=(1-usedW)/2, offsetY=(1-usedH)/2;
    return sampled.map((p)=>Offset(offsetX+(p.dx-minX)*scale,offsetY+(p.dy-minY)*scale)).toList();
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
      setState(() => canvasBackgroundImageData = base64Encode(bytes));
      toast('Canvas background uploaded.');
    } catch (error) {
      toast('Could not upload background: $error');
    }
  }

  void removeCanvasBackground() {
    if (canvasBackgroundImageData == null) return;
    setState(() => canvasBackgroundImageData = null);
    toast('Canvas background removed.');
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
      backgroundColor: const Color(0xFF29283D),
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
                style: const TextStyle(color: studioAccent, fontSize: 11)),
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
    var draftGradientEnabled = existing.shapeGradientEnabled;
    var draftGradientStart = existing.gradientStart;
    var draftGradientEnd = existing.gradientEnd;
    var draftStartOpacity = existing.gradientStartOpacity.clamp(0.0, 1.0).toDouble();
    var draftEndOpacity = existing.gradientEndOpacity.clamp(0.0, 1.0).toDouble();
    var draftBlendMode = existing.shapeBlendMode;
    const palette = <Color>[
      Color(0xFFD5F36A), Color(0xFFF4F1E8), Color(0xFF151A27),
      Color(0xFF8B7CFF), Color(0xFFFF8066), Color(0xFF57C9B5),
      Color(0xFF6AA8FF), Color(0xFFFFC857), Color(0xFFFFFFFF),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
                const Expanded(child: Text('GRADIENT FILL',
                  style: TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60))),
                Switch(value: draftGradientEnabled,
                  onChanged: (value) => setDraftState(() => draftGradientEnabled = value)),
              ]),
              if (draftGradientEnabled) ...[
                const Text('GRADIENT COLOURS', style: TextStyle(fontSize: 10,
                  letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  const Text('START', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 8),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientStart = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientStart == colour ? studioBlue : Colors.white30,
                            width: draftGradientStart == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  const Text('END', style: TextStyle(fontSize: 9, color: Colors.white54)),
                  const SizedBox(width: 18),
                  Expanded(child: Wrap(spacing: 8, children: [
                    for (final colour in palette.take(6))
                      GestureDetector(onTap: () => setDraftState(() => draftGradientEnd = colour),
                        child: Container(width: 23, height: 23, decoration: BoxDecoration(
                          color: colour, shape: BoxShape.circle,
                          border: Border.all(color: draftGradientEnd == colour ? studioBlue : Colors.white30,
                            width: draftGradientEnd == colour ? 3 : 1)))),
                  ])),
                ]),
                Row(children: [
                  Expanded(child: Text('START OPACITY  ${(draftStartOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                  Expanded(child: Text('END OPACITY  ${(draftEndOpacity * 100).round()}%',
                    style: const TextStyle(fontSize: 9, color: Colors.white60))),
                ]),
                Row(children: [
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftStartOpacity,
                    onChanged: (v) => setDraftState(() => draftStartOpacity = v))),
                  Expanded(child: Slider(min: 0, max: 1, divisions: 20, value: draftEndOpacity,
                    onChanged: (v) => setDraftState(() => draftEndOpacity = v))),
                ]),
                const SizedBox(height: 6),
              ],
              const Text('BLEND MODE', style: TextStyle(fontSize: 10,
                letterSpacing: 1, color: Colors.white60, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final mode in ['Normal', 'Multiply', 'Screen', 'Overlay', 'Darken', 'Lighten', 'Difference', 'Add'])
                  ChoiceChip(label: Text(mode), selected: draftBlendMode == mode,
                    onSelected: (_) => setDraftState(() => draftBlendMode = mode)),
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
                      existing.shapeGradientEnabled = draftGradientEnabled;
                      existing.gradientStart = draftGradientStart;
                      existing.gradientEnd = draftGradientEnd;
                      existing.gradientStartOpacity = draftStartOpacity;
                      existing.gradientEndOpacity = draftEndOpacity;
                      existing.shapeBlendMode = draftBlendMode;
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
      Color(0xFF151A27), Color(0xFFA77E9C), Color(0xFFC9CBAA),
      Color(0xFFF4F1EA), Color(0xFF29283D), Color(0xFF8F829F),
      Color(0xFFB8B99C), Color(0xFFFFFFFF), Color(0xFF000000),
      Color(0xFF39384D), Color(0xFFB9B5C6), Color(0xFF81718E),
    ];
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
      backgroundColor: const Color(0xFF29283D),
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
    _openToolPanel(5);
  }

  void showMoreTools() {
    _openToolPanel(5);
  }

  void showOptions(String title, List<String> options) {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF29283D),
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

  // Retained for the desktop advanced inspector.
  // ignore: unused_element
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
        decoration: BoxDecoration(color: studioSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: studioBorder), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 2))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: studioAccent), const SizedBox(width: 7),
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
                  hintText: 'Type your text', isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                  decoration: InputDecoration(isDense: true, filled: true, fillColor: const Color(0xFF242638),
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
                      decoration: BoxDecoration(color: selectedIds.contains(item.id) ? const Color(0xFF383347) : const Color(0xFF242638),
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
            actionChip('Reset', Icons.restart_alt_rounded, () => _updateToolPanel(() { canvasBackgroundColors = [const Color(0xFFF8F7F3), const Color(0xFFF8F7F3)]; canvasBackgroundImageData = null; })),
            actionChip('Clear image', Icons.hide_image_outlined, () => _updateToolPanel(() => canvasBackgroundImageData = null)),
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


  void _openToolPanel(int index) {
    setState(() {
      activeTab = index;
      inlineEditor = null;
      showContextToolbar = true;
      if (index == 0) {
        draftCanvasWidth = canvasWidth;
        draftCanvasHeight = canvasHeight;
        draftCanvasRatio = canvasHeight == 0 ? 1 : canvasWidth / canvasHeight;
        canvasWidthController.text = '$canvasWidth';
        canvasHeightController.text = '$canvasHeight';
      }
    });
  }

  Widget _contextTool(String label, IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 68, minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: studioSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: studioBorder, width: 1),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: studioAccent),
              const SizedBox(height: 4),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9, color: Color(0xFFF4F1EA),
                  fontWeight: FontWeight.w700, letterSpacing: .15)),
            ]),
        ),
      ),
    ),
  );

  Widget _buildContextToolbar() {
    final layer = selected;
    if (activeTab == 0) {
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
        height: 82,
        color: const Color(0xFF29283D),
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
                dropdownColor: const Color(0xFF29283D),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: const InputDecoration(labelText: 'Canvas preset',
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
              setState(() {
                canvasWidth = draftCanvasWidth;
                canvasHeight = draftCanvasHeight;
                preset = 'Custom';
              });
              toast('Canvas resized to $canvasWidth × $canvasHeight px.');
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

    if (inlineEditor == 'text' && layer != null && layer.kind == LayerKind.text) {
      return Container(
        height: 66, color: const Color(0xFF29283D),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          const Icon(Icons.edit, color: studioAccent, size: 19),
          const SizedBox(width: 8),
          Expanded(child: TextFormField(
            key: ValueKey('inline-text-${layer.id}'),
            initialValue: layer.text,
            onChanged: (value) {
              _recordHistoryOnceForInlineEdit(layer.id);
              _updateToolPanel(() => layer.text = value);
            },
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Type your text', isDense: true,
              border: UnderlineInputBorder(),
              hintStyle: TextStyle(color: Colors.white38),
            ),
          )),
          closeEditor(),
        ]),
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
                _updateToolPanel(() => currentPath.bezierPoints.add(
                  Offset(.15 + currentPath.bezierPoints.length * .14, .5)));
              }
            }),
            _contextTool('Undo node', Icons.undo, () {
              final path = selected;
              if (path != null && path.kind == LayerKind.bezier && path.bezierPoints.isNotEmpty) {
                _recordHistory(); _updateToolPanel(() => path.bezierPoints.removeLast());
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
            _contextTool('Import sketch', Icons.image_search_rounded, importBezierSketch),
            _contextTool('Colour', Icons.palette_outlined, () {
              setState(() => inlineEditor = 'colour');
              _toolPanelSetState?.call(() {});
            }),
            if (selected != null && selected!.kind == LayerKind.bezier && selected!.bezierNeedsApproval)
              _contextTool('Okay', Icons.check_circle_outline_rounded, finalizeBezierArtwork),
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

    if (inlineEditor == 'colour' && layer != null) {
      return Container(
        height: 66, color: studioPanel,
        child: Row(children: [
          Expanded(child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            children: studioSwatches.map((colour) => GestureDetector(
              onTap: () {
                _recordHistory();
                _updateToolPanel(() => layer.color = colour);
              },
              child: Container(
                width: 31, height: 31, margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: colour, shape: BoxShape.circle,
                  border: Border.all(color: layer.color == colour ? studioBlue : Colors.white38,
                    width: layer.color == colour ? 3 : 1),
                ),
              ),
            )).toList(),
          )),
          closeEditor(),
        ]),
      );
    }

    final actions = <Widget>[];
    void addTool(String label, IconData icon, VoidCallback onTap) {
      actions.add(_contextTool(label, icon, onTap));
    }
    switch (activeTab) {
      case 1:
        if (layer == null || layer.kind != LayerKind.text) {
          addTool('Add text', Icons.add, () => add(LayerKind.text));
        } else {
          addTool('Edit text', Icons.edit, () => setState(() {
            _inlineHistoryLayerId = null;
            inlineEditor = 'text';
          }));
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
          addTool('Colour', Icons.palette_outlined, () => setState(() => inlineEditor = 'colour'));
          addTool('Outline', Icons.border_outer, () {
            _recordHistory(); _updateToolPanel(() => layer.shapeStrokeWidth = layer.shapeStrokeWidth > 0 ? 0 : 3);
          });
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 3:
        addTool('Import image', Icons.add_photo_alternate_outlined, importImage);
        if (layer != null && layer.kind == LayerKind.image) {
          addTool('Replace', Icons.swap_horiz, replaceSelectedImage);
          addTool('Duplicate', Icons.copy, () => duplicateLayer(layer.id));
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
          addTool('Rotate', Icons.rotate_right, () => transformSelected(rotationDelta: math.pi / 12));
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
          addTool('Delete', Icons.delete_outline, () => deleteLayer(layer.id));
        }
        break;
      case 5:
        addTool('Font Studio', Icons.folder_open_rounded, () {
          showFontLibrary();
        });
        addTool('Bezier', Icons.gesture_rounded, () => setState(() {
          activeTab = 1; inlineEditor = 'bezier'; showContextToolbar = true;
        }));
        addTool('Text', Icons.title, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Shapes', Icons.category_outlined, () { addShape('Rectangle'); _openToolPanel(2); });
        addTool('Import', Icons.add_photo_alternate_outlined, () { _openToolPanel(3); importImage(); });
        addTool('Stickers', Icons.stars_outlined, () { add(LayerKind.text); _openToolPanel(1); });
        addTool('Delete selected object', Icons.delete_outline, () {
          if (selected != null) deleteLayer(selectedId);
        });
        addTool('Canvas size', Icons.aspect_ratio, () { _openToolPanel(0); });
        addTool('Layers', Icons.layers_outlined, () { _openToolPanel(4); });
        addTool('Undo', Icons.undo_rounded, undo);
        addTool('Redo', Icons.redo_rounded, redo);
        addTool('Save', Icons.save_outlined, saveProject);
        addTool('Export PNG', Icons.image_outlined, exportPng);
        addTool('Export SVG', Icons.code_rounded, exportSvg);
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
    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: Color(0xFF29283D),
        border: Border(top: BorderSide(color: Color(0xFF39384D)), bottom: BorderSide(color: Color(0xFF343A46))),
      ),
      child: Row(children: [
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: actions),
        )),
        closeEditor(),
      ]),
    );
  }

  int? _inlineHistoryLayerId;
  void _recordHistoryOnceForInlineEdit(int layerId) {
    if (_inlineHistoryLayerId == layerId) return;
    _recordHistory();
    _inlineHistoryLayerId = layerId;
  }

  // Mobile editor intentionally uses only the top tool shelf and bottom navigation.
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final desktop = size.maxWidth >= 850;
    return Scaffold(backgroundColor: studioDark, body: SafeArea(child: Column(children: [
      _TopToolbar(
        onAdd: showAddMenu,
        onSave: saveProject,
        onShare: exportPng,
        onText: openTextTool,
        onFonts: showFontLibrary,
        onMore: showMoreTools,
        onUndo: undo,
        onDelete: selected == null ? null : () => deleteLayer(selectedId),
        zoom: zoom,
        zoomMode: zoomMode,
        onZoomModeToggle: () => setState(() => zoomMode = !zoomMode),
        onZoomReset: resetCanvasZoom,
        onGrid: () => setState(() => grid = !grid),
        onLayers: showLayers,
      ),
      Expanded(child: desktop
        ? Row(children: [
            SizedBox(width: 68, child: _DesktopTools(onText: openTextTool, onShape: openShapeTool, onImage: openImageTool)),
            Expanded(child: _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer, verticalGuideX: exportingCanvas ? null : verticalGuideX, horizontalGuideY: exportingCanvas ? null : horizontalGuideY)),
            SizedBox(width: 245, child: _DesktopLayers(layers: layers, selectedId: selectedId, onSelect: openSelectedTools)),
          ])
        : Stack(fit: StackFit.expand, children: [
            _CanvasArea(repaintKey: canvasKey, layers: layers, selectedId: exportingCanvas ? -1 : selectedId, zoom: zoom, zoomMode: zoomMode, transformController: canvasTransformController, grid: grid && !exportingCanvas, backgroundColors: canvasBackgroundColors, backgroundImageData: canvasBackgroundImageData, canvasWidth: canvasWidth, canvasHeight: canvasHeight, onSelect: openSelectedTools, onDragSelect: selectLayer, onMove: moveLayer, onMoveStart: _recordHistory, onMoveEnd: endLayerMove, onResize: resizeLayer, onRotate: rotateLayer),
            if (layersPanelOpen) _buildFloatingLayersPanel(),
          ])),
      if (!desktop && showContextToolbar) _buildContextToolbar(),
      if (!desktop) _BottomBar(active: activeTab, onTap: _openToolPanel),
    ])));
  });
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({required this.onAdd, required this.onSave, required this.onShare,
    required this.onText, required this.onFonts, required this.onMore, required this.onUndo, required this.onDelete,
    required this.zoom, required this.zoomMode, required this.onZoomModeToggle, required this.onZoomReset, required this.onGrid, required this.onLayers});
  final VoidCallback onAdd, onSave, onShare, onText, onFonts, onMore, onUndo, onGrid, onLayers;
  final VoidCallback? onDelete;
  final double zoom;
  final bool zoomMode;
  final VoidCallback onZoomModeToggle;
  final VoidCallback onZoomReset;

  Widget _headerAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool iconOnly = false}) =>
    Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF514D69).withValues(alpha: .72)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: const Color(0xFFC9CBAA)),
            if (!iconOnly) ...[
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .15)),
            ],
          ]),
        ),
      ),
    ));

  Widget _toolAction(String tooltip, String label, IconData icon, VoidCallback action,
      {bool destructive = false}) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: Tooltip(message: tooltip, child: Material(
      color: const Color(0xFF242638),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: destructive ? const Color(0xFF3A2734) : const Color(0xFF242638),
            border: Border.all(color: destructive
              ? const Color(0xFF8F526D).withValues(alpha: .65)
              : const Color(0xFF39384D)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: destructive
              ? const Color(0xFFE7A6B8) : const Color(0xFFC9CBAA)),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(color: destructive
              ? const Color(0xFFF0C4D0) : const Color(0xFFF4F1EA),
              fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: .1)),
          ]),
        ),
      ),
    )),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 126,
    decoration: const BoxDecoration(
      color: Color(0xFF151A27),
      border: Border(bottom: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: Column(children: [
      SizedBox(height: 48, child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 13),
          child: Row(children: [
            Container(
              width: 29, height: 29,
              decoration: BoxDecoration(gradient: studioGradient,
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.layers_rounded, color: Color(0xFF151A27), size: 17),
            ),
            if (!compact) ...[
              const SizedBox(width: 9),
              const Text('VELTRIX', style: TextStyle(color: Color(0xFFF4F1EA),
                fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.55)),
            ],
            const Spacer(),
            _headerAction('Save project', 'Save', Icons.save_outlined, onSave, iconOnly: compact),
            const SizedBox(width: 7),
            _headerAction('Share / export', 'Export', Icons.ios_share_rounded, onShare, iconOnly: compact),
          ]),
        );
      })),
      Container(height: 1, color: const Color(0xFF39384D).withValues(alpha: .75)),
      SizedBox(height: 48, child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(children: [
          _toolAction('Add', 'Add', Icons.add_rounded, onAdd),
          _toolAction('Add text', 'Text', Icons.title_rounded, onText),
          _toolAction('Font Library', 'Fonts', Icons.font_download_outlined, onFonts),
          _toolAction('More tools', 'Tools', Icons.tune_rounded, onMore),
          _toolAction('Undo', 'Undo', Icons.undo_rounded, onUndo),
          _toolAction('Grid', 'Grid', Icons.grid_4x4_rounded, onGrid),
          _toolAction('Layers panel', 'Layers', Icons.layers_outlined, onLayers),
          if (onDelete != null)
            _toolAction('Delete selected object', 'Delete',
              Icons.delete_outline_rounded, onDelete!, destructive: true),
        ]),
      )),
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          const Icon(Icons.zoom_in_map_rounded, size: 15, color: Color(0xFFC9CBAA)),
          const SizedBox(width: 7),
          Text('${(zoom * 100).round()}%', style: const TextStyle(color: Color(0xFFF4F1EA), fontSize: 10, fontWeight: FontWeight.w800)),
          const Spacer(),
          _headerAction(zoomMode ? 'Exit canvas zoom mode' : 'Drag or pinch canvas to zoom',
            zoomMode ? 'Zooming' : 'Zoom', zoomMode ? Icons.pan_tool_alt_rounded : Icons.zoom_in_rounded, onZoomModeToggle),
          const SizedBox(width: 7),
          _headerAction('Return canvas to 100%', '100%', Icons.center_focus_strong_rounded, onZoomReset),
        ]),
      )),
    ]),
  );
}

class _CanvasBackgroundImage extends StatefulWidget {
  const _CanvasBackgroundImage({required this.imageData});

  final String imageData;

  @override
  State<_CanvasBackgroundImage> createState() => _CanvasBackgroundImageState();
}

class _CanvasBackgroundImageState extends State<_CanvasBackgroundImage> {
  late MemoryImage _provider;

  @override
  void initState() {
    super.initState();
    _provider = MemoryImage(base64Decode(widget.imageData));
  }

  @override
  void didUpdateWidget(covariant _CanvasBackgroundImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageData != widget.imageData) {
      _provider = MemoryImage(base64Decode(widget.imageData));
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Image(
      key: const ValueKey('veltrix-locked-canvas-background'),
      image: _provider,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    ),
  );
}

class _CanvasArea extends StatelessWidget {
  const _CanvasArea({required this.repaintKey, required this.layers, required this.selectedId, required this.zoom, required this.zoomMode, required this.transformController, required this.grid, required this.backgroundColors, required this.backgroundImageData, required this.canvasWidth, required this.canvasHeight, required this.onSelect, required this.onDragSelect, required this.onMove, required this.onMoveStart, required this.onMoveEnd, required this.onResize, required this.onRotate, this.verticalGuideX, this.horizontalGuideY});
  final GlobalKey repaintKey;
  final List<DesignLayer> layers;
  final int selectedId;
  final double zoom;
  final bool zoomMode;
  final TransformationController transformController;
  final bool grid;
  final List<Color> backgroundColors;
  final String? backgroundImageData;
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
    final availableWidth = (constraints.maxWidth - 2).clamp(120.0, 100000.0).toDouble();
    final availableHeight = (constraints.maxHeight - 4).clamp(120.0, 100000.0).toDouble();
    final side = math.min(availableWidth, availableHeight * aspect).toDouble();
    final canvasHeightOnScreen = side / aspect;
    final visible = layers.where((item) => item.visible).toList();
    final canvasContent = SizedBox(width: constraints.maxWidth, height: constraints.maxHeight,
         child: Center(child: RepaintBoundary(key: repaintKey, child: Container(
           width: side, height: canvasHeightOnScreen, key: const ValueKey('veltrix-design-canvas'),
           clipBehavior: Clip.hardEdge,
           decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: backgroundColors), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24, spreadRadius: 2)]),
           child: Stack(children: [
             if (backgroundImageData != null) Positioned.fill(
               child: _CanvasBackgroundImage(imageData: backgroundImageData!),
             ),
             if (grid) Positioned.fill(child: CustomPaint(painter: _GridPainter())),
             IgnorePointer(ignoring: zoomMode, child: Stack(children: visible.reversed.map((layer) =>
               DesignCanvasLayer(layer: layer, selected: layer.id == selectedId, canvasSide: side, canvasHeight: canvasHeightOnScreen,
                 onTap: () => onSelect(layer.id), onDragSelect: () => onDragSelect(layer.id),
                 onMove: (delta) => onMove(layer.id, Offset(delta.dx, delta.dy * side / canvasHeightOnScreen), side),
                 onMoveStart: onMoveStart, onMoveEnd: onMoveEnd, onResize: (delta) => onResize(layer.id, delta),
                 onRotate: (delta) => onRotate(layer.id, delta))).toList())),
             if (verticalGuideX != null || horizontalGuideY != null)
               Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _SnapGuidePainter(vertical: verticalGuideX, horizontal: horizontalGuideY)))),
           ]),
         ))));;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF242638), Color(0xFF151A27)],
      )),
      // Keep the object-drag gesture arena completely free during normal
      // editing. InteractiveViewer is mounted only while zoom mode is active.
      child: zoomMode ? InteractiveViewer(
        transformationController: transformController,
        minScale: 1.0, maxScale: 5.0,
        panEnabled: true, scaleEnabled: true,
        boundaryMargin: const EdgeInsets.all(700),
        clipBehavior: Clip.hardEdge,
        child: canvasContent,
      ) : canvasContent,
    );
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
    if (layer.kind == LayerKind.bezier) {
      content = SizedBox(width: 180, height: 180, child: CustomPaint(
        painter: _BezierPainter(points: layer.bezierPoints, color: layer.color,
          closed: layer.bezierClosed, autoRefine: layer.bezierAutoRefine,
          showNodes: layer.bezierShowNodes,
          strokeWidth: layer.bezierStrokeWidth)));
    } else if (layer.kind == LayerKind.shape) {
      content = SizedBox(width: 112, height: 112, child: CustomPaint(
        painter: _ShapePainter(type: layer.shapeType, color: layer.color, selected: selected,
          strokeWidth: layer.shapeStrokeWidth, strokeColor: layer.shapeStrokeColor,
          gradientEnabled: layer.shapeGradientEnabled, gradientStart: layer.gradientStart,
          gradientEnd: layer.gradientEnd, gradientStartOpacity: layer.gradientStartOpacity,
          gradientEndOpacity: layer.gradientEndOpacity, blendModeName: layer.shapeBlendMode)));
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
      content = FractionalTranslation(translation: Offset(-.5, -.5), child: Container(padding: const EdgeInsets.all(5),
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
        )));
    }
    return Positioned(left: layer.x * canvasSide, top: layer.y * canvasHeight,
      child: GestureDetector(
        key: ValueKey('canvas-layer-${layer.id}'),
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
      ..color = const Color(0xFFC9CBAA)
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
      border: Border.all(color: studioDark, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)],
    ),
    child: Icon(icon, size: 13, color: studioDark),
  );
}

List<Color> _colors(String name) {
  if (name == 'Default') return const [Color(0xFF514D69), Color(0xFFA77E9C), Color(0xFFC9CBAA)];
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
      color: Color(0xFF242638),
      border: Border(top: BorderSide(color: Color(0xFF39384D), width: 1)),
    ),
    child: SafeArea(top: false, child: Row(children: List.generate(5, (i) =>
      Expanded(child: InkWell(
        key: ValueKey('bottom-nav-${labels[i].toLowerCase()}'),
        onTap: () => onTap(i),
        borderRadius: BorderRadius.circular(12),
        child: fw.Padding(
          padding: const EdgeInsets.only(top: 7, bottom: 5),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Transform.rotate(angle: i == 0 ? math.pi / 4 : 0, child: AnimatedContainer(
              duration: const Duration(milliseconds: 180), width: i == 0 ? 27 : 38, height: i == 0 ? 27 : 28,
              decoration: BoxDecoration(
                color: active == i ? studioBlue.withValues(alpha: .16) : const Color(0xFF1C2030),
                border: Border.all(color: active == i ? studioBlue.withValues(alpha: .8) : const Color(0xFF39384D)),
                shape: i == 2 ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: i == 2 ? null : i == 1 ? BorderRadius.circular(6)
                  : i == 3 ? BorderRadius.circular(3)
                  : i == 4 ? const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10), topRight: Radius.circular(3), bottomLeft: Radius.circular(3))
                  : BorderRadius.circular(8),
              ),
              child: Transform.rotate(angle: i == 0 ? -math.pi / 4 : 0, child: Icon(icons[i], size: 18,
                color: active == i ? studioBlue : const Color(0xFF858C9A))),
            )),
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
  Widget build(BuildContext context) => Container(color: const Color(0xFF29283D), child: Column(children: [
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
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF29283D),
    child: Column(children: [
      const ListTile(title: Text('LAYERS')),
      Expanded(child: ListView(children: layers.map((item) => ListTile(
        selected: item.id == selectedId,
        title: Text(item.name),
        onTap: () => onSelect(item.id),
      )).toList())),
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
  const _BezierPainter({required this.points, required this.color,
    required this.closed, required this.autoRefine, required this.showNodes, required this.strokeWidth});
  final List<Offset> points;
  final Color color;
  final bool closed;
  final bool autoRefine;
  final bool showNodes;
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
    if (autoRefine && points.length > 2) {
      // Catmull-Rom to cubic Bezier conversion smooths hand-placed anchors.
      final count = points.length;
      final segments = closed ? count : count - 1;
      for (var i = 0; i < segments; i++) {
        final p0 = scaled(points[(i - 1 + count) % count]);
        final p1 = scaled(points[i % count]);
        final p2 = scaled(points[(i + 1) % count]);
        final p3 = scaled(points[(i + 2) % count]);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    } else {
      for (var i = 1; i < points.length; i++) {
        final previous = scaled(points[i - 1]);
        final current = scaled(points[i]);
        final midpoint = Offset((previous.dx + current.dx) / 2, (previous.dy + current.dy) / 2);
        path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
        if (i == points.length - 1) path.quadraticBezierTo(midpoint.dx, midpoint.dy, current.dx, current.dy);
      }
    }
    if (closed && points.length > 2) path.close();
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
    oldDelegate.points != points || oldDelegate.color != color ||
    oldDelegate.closed != closed || oldDelegate.autoRefine != autoRefine ||
    oldDelegate.showNodes != showNodes || oldDelegate.strokeWidth != strokeWidth;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({
    required this.type,
    required this.color,
    required this.selected,
    this.strokeWidth = 0,
    this.strokeColor = Colors.black,
    this.gradientEnabled = false,
    this.gradientStart = const Color(0xFFFFB347),
    this.gradientEnd = const Color(0xFFFF4D8D),
    this.gradientStartOpacity = 1,
    this.gradientEndOpacity = 0,
    this.blendModeName = 'Normal',
  });
  final String type;
  final Color color;
  final bool selected;
  final double strokeWidth;
  final Color strokeColor;
  final bool gradientEnabled;
  final Color gradientStart;
  final Color gradientEnd;
  final double gradientStartOpacity;
  final double gradientEndOpacity;
  final String blendModeName;

  Path _shapePath(Size size) {
    final rect = Offset.zero & size;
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
      fill.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          gradientStart.withValues(alpha: gradientStartOpacity.clamp(0.0, 1.0)),
          gradientEnd.withValues(alpha: gradientEndOpacity.clamp(0.0, 1.0)),
        ],
      ).createShader(rect);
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
    oldDelegate.strokeColor != strokeColor || oldDelegate.gradientEnabled != gradientEnabled ||
    oldDelegate.gradientStart != gradientStart || oldDelegate.gradientEnd != gradientEnd ||
    oldDelegate.gradientStartOpacity != gradientStartOpacity ||
    oldDelegate.gradientEndOpacity != gradientEndOpacity ||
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
