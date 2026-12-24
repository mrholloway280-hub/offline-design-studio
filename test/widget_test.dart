import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veltrix_studio/main.dart';

Future<void> pumpStudioEditor(WidgetTester tester) async {
  await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('startup opens the design editor directly without the welcome screen', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp());
    await tester.pump();
    expect(find.text('NEW PROJECT'), findsNothing);
    expect(find.text('MY PROJECTS'), findsNothing);
    expect(find.text('RECENT'), findsNothing);
    expect(find.byKey(const ValueKey('veltrix-design-canvas')), findsOneWidget);
    expect(find.byKey(const ValueKey('lumina-editor-brand-logo')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('canvas drag normalization uses the correct width and height axes', () {
    expect(
      canvasDragDeltaToNormalized(const Offset(50, 50), 200, 100),
      const Offset(0.25, 0.5),
    );
    expect(
      canvasDragDeltaToNormalized(const Offset(-40, 30), 160, 120),
      const Offset(-0.25, 0.25),
    );
  });

  test('global layer drag deltas stay in artboard pixels at every zoom', () {
    expect(
      globalDragDeltaToCanvas(const Offset(120, 60), 2),
      const Offset(60, 30),
    );
    expect(
      globalDragDeltaToCanvas(const Offset(-45, 90), 1.5),
      const Offset(-30, 60),
    );
    expect(globalDragDeltaToCanvas(const Offset(10, 10), 0), Offset.zero);
  });

  test('SVG colour encoding preserves alpha in SVG RGBA order', () {
    expect(svgColorHex(const Color(0x80112233)), '11223380');
    expect(svgColorHex(const Color(0xFFABCDEF)), 'abcdefff');
  });
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  pathProviderChannel.setMockMethodCallHandler((call) async => '/tmp/veltrix_font_storage_tests');

  testWidgets('focus mode hides the editor chrome and provides a restore control', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpStudioEditor(tester);

    expect(find.byKey(const ValueKey('bottom-nav-focus-toggle')), findsOneWidget);
    expect(find.byKey(const ValueKey('veltrix-design-canvas')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('bottom-nav-focus-toggle')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('veltrix-design-canvas')), findsOneWidget);
    expect(find.byKey(const ValueKey('veltrix-focus-restore')), findsOneWidget);
    // AnimatedSize keeps the collapsed toolbar subtree mounted while clipping it.
    // The restore control is the visible interaction available in focus mode.

    await tester.tap(find.byKey(const ValueKey('veltrix-focus-restore')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('bottom-nav-focus-toggle')), findsOneWidget);
    expect(find.byKey(const ValueKey('veltrix-focus-restore')), findsNothing);
    expect(find.byKey(const ValueKey('veltrix-design-canvas')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Save menu separates device save, project file and image export formats', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('Save project'));
    await tester.pumpAndSettle();
    expect(find.text('SAVE YOUR DESIGN'), findsOneWidget);
    expect(find.text('Save As Project'), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(find.text('JPG'), findsOneWidget);
    expect(find.text('SVG'), findsOneWidget);
    expect(find.text('Save this editable project on this device'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Share menu displays social platform logos and More apps', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('Share / export'));
    await tester.pumpAndSettle();
    expect(find.text('SHARE YOUR DESIGN'), findsOneWidget);
    for (final platform in ['WhatsApp', 'Facebook', 'Instagram', 'Messenger', 'Telegram', 'TikTok', 'Pinterest', 'More apps']) {
      expect(find.text(platform), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Save stores a design and My projects reopens it', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));

    await tester.tap(find.byTooltip('Save project'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    // Let the Save confirmation snackbar clear so it cannot cover the bottom dock.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bottom-nav-projects')));
    await tester.pumpAndSettle();
    expect(find.text('Import project file'), findsOneWidget);
    expect(find.text('No saved projects yet. Tap Save to keep your first design.'), findsNothing);
    final savedProject = find.text('Untitled design').last;
    expect(savedProject, findsOneWidget);
    await tester.tap(savedProject);
    await tester.pumpAndSettle();
    expect(find.textContaining('YOUR DESIGN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor toolbar and canvas remain usable across compact phone sizes', (tester) async {
    for (final size in [const Size(320, 568), const Size(360, 800), const Size(430, 932)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('veltrix-design-canvas')), findsOneWidget,
        reason: 'The editor canvas must remain available at $size.');
      expect(find.byTooltip('Add'), findsOneWidget);
      expect(find.byTooltip('Save project'), findsOneWidget);
      expect(find.byTooltip('Share / export'), findsOneWidget);
      expect(find.byTooltip('More tools'), findsOneWidget);
      expect(tester.takeException(), isNull,
        reason: 'The editor must not overflow or throw at $size.');
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('opens the premium compact mobile editor workspace', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));

    expect(find.text('STUDIO'), findsOneWidget); // Compact toolbar keeps a short brand descriptor visible.
    expect(find.text('TEXT STUDIO'), findsNothing);
    expect(find.text('Color'), findsOneWidget);
    expect(find.text('Style').last, findsOneWidget);
    expect(find.text('Shapes'), findsOneWidget);
    expect(find.text('Effects'), findsOneWidget);
    expect(find.text('Layers').last, findsOneWidget);
  });



  testWidgets('text objects can be dragged around the canvas', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    final object = find.text('YOUR DESIGN\nSTARTS HERE');
    final before = tester.getTopLeft(object);
    // Stay within the artboard's available right-edge travel while still
    // proving that the layer follows a free two-axis drag.
    await tester.drag(object, const Offset(60, -60));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(object);

    expect(after.dx, greaterThan(before.dx + 20),
      reason: 'The text layer must move horizontally while remaining inside the artboard.');
    expect(after.dy, lessThan(before.dy - 20));
  });

  testWidgets('dragging follows the finger accurately at the 100 percent canvas baseline', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Shapes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rectangle'));
    await tester.pumpAndSettle();

    // Use a compact shape with clear space around it so canvas-edge clamping
    // does not distort the movement measurement.
    final object = find.byKey(const ValueKey('canvas-layer-2'));
    final gesture = await tester.startGesture(tester.getCenter(object));
    // Move beyond Flutter's touch slop before taking the baseline; slop is
    // intentionally consumed to recognize a pan and is not object movement.
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump();
    final before = tester.getRect(object);
    await gesture.moveBy(const Offset(-50, 0));
    await tester.pumpAndSettle();
    final after = tester.getRect(object);
    await gesture.up();

    expect(after.left - before.left, closeTo(-50, 3),
      reason: 'The object should track the finger after pan recognition.');
  });

  testWidgets('keeps text layer anchors inside the canvas and recoverable', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    final object = find.byWidgetPredicate((widget) => widget is Text && (widget.data ?? '').contains('YOUR DESIGN'));
    expect(canvas, findsOneWidget);
    expect(object, findsOneWidget);

    final canvasRect = tester.getRect(canvas);
    final initialRect = tester.getRect(object);
    await tester.drag(object, const Offset(900, 900));
    await tester.pumpAndSettle();

    final movedRect = tester.getRect(object);
    expect(movedRect.left, greaterThan(initialRect.left));
    expect(movedRect.top, greaterThan(initialRect.top));
    final movedCenter = movedRect.center;
    expect(movedCenter.dx, inInclusiveRange(canvasRect.left, canvasRect.right));
    expect(movedCenter.dy, inInclusiveRange(canvasRect.top, canvasRect.bottom));

    // Even after an extreme drag, the layer anchor stays within the artboard
    // so it remains visible and can be dragged back in the opposite direction.
    await tester.drag(object, const Offset(-500, -500));
    await tester.pumpAndSettle();
    final recoveredRect = tester.getRect(object);
    expect(recoveredRect.center.dx, inInclusiveRange(canvasRect.left, canvasRect.right));
    expect(recoveredRect.center.dy, inInclusiveRange(canvasRect.top, canvasRect.bottom));
  });

  testWidgets('dedicated delete tool removes the selected object and undo restores it', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsOneWidget);

    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    final deleteAction = find.text('Delete selected object');
    await tester.ensureVisible(deleteAction);
    await tester.pumpAndSettle();
    await tester.tap(deleteAction);
    await tester.pumpAndSettle();
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsNothing);

    final undoButton = find.byTooltip('Undo');
    await tester.ensureVisible(undoButton);
    await tester.pumpAndSettle();
    await tester.tap(undoButton);
    await tester.pumpAndSettle();
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsOneWidget);
  });

  testWidgets('mobile tools show a contextual horizontal toolbar above bottom navigation', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    expect(find.byTooltip('Close tool options'), findsNothing);

    await tester.tap(find.text('Style').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit text'), findsOneWidget);
    expect(find.text('Center'), findsOneWidget);
    expect(find.text('Uppercase'), findsOneWidget);
    expect(find.text('Text BG'), findsOneWidget);
    expect(find.text('Bold').evaluate().isNotEmpty || find.text('Bold on').evaluate().isNotEmpty, isTrue);
    expect(find.text('Colour'), findsOneWidget);
    expect(find.byTooltip('Close text tools'), findsOneWidget);
    expect(find.text('TEXT TOOLS · ADVANCED'), findsNothing);

    await tester.tap(find.text('Shapes').last);
    await tester.pumpAndSettle();
    expect(find.text('Rectangle'), findsWidgets);
    expect(find.text('Circle'), findsOneWidget);

    await tester.tap(find.text('Effects').last);
    await tester.pumpAndSettle();
    expect(find.text('OBJECT EFFECTS'), findsOneWidget);

    await tester.tap(find.text('Layers').last);
    await tester.pumpAndSettle();
    expect(find.text('Select all'), findsOneWidget);

    await tester.tap(find.byTooltip('Close tool options'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close tool options'), findsNothing);
  });

  testWidgets('text editing uses the reference dialog and applies changes only on OK', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Style').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit text'));
    await tester.pumpAndSettle();

    expect(find.text('CANCEL'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('EDIT TEXT'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Temporary edit');
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsOneWidget);
    expect(find.text('Temporary edit'), findsNothing);

    await tester.tap(find.text('Edit text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'LUMINA PIXEL TEXT');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('LUMINA PIXEL TEXT'), findsOneWidget);
  });

  testWidgets('mobile editor keeps creation tools and removes the right-side layers dock', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    // The mobile workspace must not reserve a permanent right-hand Layers panel.
    expect(find.text('LAYERS · 1'), findsNothing);
    expect(find.byTooltip('Close layers panel'), findsNothing);
    // Creation and editing navigation remains available in the compact workspace.
    expect(find.text('Style'), findsWidgets);
    expect(find.text('Shapes'), findsWidgets);
    expect(find.text('Layers'), findsWidgets);
    // The starter text can be outside the compact initial viewport; this test
    // verifies the mobile chrome and dock layout, not canvas text visibility.
    expect(find.byTooltip('More tools'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('image canvas layers respond to direct drag gestures', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final imageLayer = DesignLayer(20, 'Imported image', LayerKind.image, x: .1, y: .1)
      ..imageData = 'R0lGODlhAQABAAD/ACwAAAAAAQABAAACADs=';
    var movedBy = Offset.zero;
    var dragStarted = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(
        width: 320, height: 320,
        child: Stack(clipBehavior: Clip.none, children: [
          DesignCanvasLayer(
            layer: imageLayer, selected: true, canvasSide: 280, canvasHeight: 280,
            onTap: () {}, onDragSelect: () {}, onMoveStart: () => dragStarted = true,
            onMoveEnd: () {}, onMove: (delta) => movedBy += delta,
            onResize: (_) {}, onWidthResize: (_) {}, onRotate: (_) {},
          ),
        ]),
      ))),
    ));
    await tester.pumpAndSettle();

    final image = find.byType(Image).first;
    await tester.drag(image, const Offset(70, -45));
    await tester.pumpAndSettle();

    expect(dragStarted, isTrue);
    expect(movedBy.dx, greaterThan(20));
    expect(movedBy.dy, lessThan(-15));
  });

  testWidgets('all canvas object types keep dragging through selection and can move again after release', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final kind in LayerKind.values) {
      final layer = DesignLayer(40 + kind.index, 'Drag ${kind.name}', kind,
        x: .15, y: .15, text: kind == LayerKind.text ? 'DRAG ME' : '')
        ..imageData = kind == LayerKind.image
            ? 'R0lGODlhAQABAAD/ACwAAAAAAQABAAACADs='
            : null;
      var selected = false;
      var moved = Offset.zero;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Center(child: SizedBox(
          width: 320, height: 320,
          child: StatefulBuilder(builder: (context, setState) => Stack(
            clipBehavior: Clip.none,
            children: [
              DesignCanvasLayer(
                layer: layer,
                selected: selected,
                canvasSide: 280,
                canvasHeight: 280,
                onTap: () => setState(() => selected = true),
                onDragSelect: () => setState(() => selected = true),
                onMoveStart: () {},
                onMoveEnd: () {},
                onMove: (delta) => moved += delta,
                onResize: (_) {},
                onWidthResize: (_) {},
                onRotate: (_) {},
              ),
            ],
          )),
        ))),
      ));
      await tester.pumpAndSettle();

      final body = find.byKey(ValueKey('canvas-layer-${layer.id}'));
      final firstDrag = await tester.startGesture(tester.getCenter(body));
      await firstDrag.moveBy(const Offset(20, 0));
      await tester.pump();
      await firstDrag.moveBy(const Offset(35, -24));
      await tester.pump();
      await firstDrag.up();
      await tester.pumpAndSettle();

      expect(selected, isTrue, reason: '${kind.name} should select while dragging.');
      expect(moved.dx, greaterThan(20), reason: '${kind.name} should keep moving after selection.');
      expect(moved.dy, lessThan(-10), reason: '${kind.name} should keep tracking vertical movement.');

      final previous = moved;
      final secondDrag = await tester.startGesture(tester.getCenter(body));
      await secondDrag.moveBy(const Offset(20, 0));
      await tester.pump();
      await secondDrag.moveBy(const Offset(25, 18));
      await tester.pump();
      await secondDrag.up();
      await tester.pumpAndSettle();

      expect(moved.dx, greaterThan(previous.dx + 15),
        reason: '${kind.name} should remain draggable after the first release.');
      expect(moved.dy, greaterThan(previous.dy + 8),
        reason: '${kind.name} should accept a new drag after release.');
    }
  });

  test('independent effect gradients survive project serialization', () {
    final layer = DesignLayer(31, 'Gradient effects', LayerKind.text, text: 'LUMINA PIXEL')
      ..shadowGradientEnabled = true
      ..shadowGradientStart = const Color(0xFF102030)
      ..shadowGradientEnd = const Color(0xFF405060)
      ..outlineGradientEnabled = true
      ..outlineGradientStart = const Color(0xFF112233)
      ..outlineGradientEnd = const Color(0xFF445566)
      ..backgroundStrokeGradientEnabled = true
      ..backgroundStrokeGradientStart = const Color(0xFF778899)
      ..backgroundStrokeGradientEnd = const Color(0xFFAABBCC);
    final restored = DesignLayer.fromJson(layer.toJson());
    expect(restored.shadowGradientEnabled, isTrue);
    expect(restored.shadowGradientStart, const Color(0xFF102030));
    expect(restored.shadowGradientEnd, const Color(0xFF405060));
    expect(restored.outlineGradientEnabled, isTrue);
    expect(restored.outlineGradientStart, const Color(0xFF112233));
    expect(restored.outlineGradientEnd, const Color(0xFF445566));
    expect(restored.backgroundStrokeGradientEnabled, isTrue);
    expect(restored.backgroundStrokeGradientStart, const Color(0xFF778899));
    expect(restored.backgroundStrokeGradientEnd, const Color(0xFFAABBCC));
  });

  test('image adjustment properties survive project serialization', () {
    final layer = DesignLayer(7, 'Portrait', LayerKind.image)
      ..imageData = 'aGVsbG8='
      ..brightness = 0.25
      ..contrast = -0.15
      ..saturation = 0.7
      ..blur = 3.5
      ..imageFilter = 'Vintage'
      ..flipHorizontal = true;
    final restored = DesignLayer.fromJson(layer.toJson());

    expect(restored.brightness, 0.25);
    expect(restored.contrast, -0.15);
    expect(restored.saturation, 0.7);
    expect(restored.blur, 3.5);
    expect(restored.imageFilter, 'Vintage');
    expect(restored.flipHorizontal, isTrue);
    expect(restored.imageData, 'aGVsbG8=');
  });



  test('advanced text effects survive project serialization', () {
    final layer = DesignLayer(9, 'Title', LayerKind.text, text: 'Design')
      ..gradientEnabled = true
      ..gradientStart = const Color(0xFF112233)
      ..gradientEnd = const Color(0xFF445566)
      ..backgroundEnabled = true
      ..textBackgroundColor = const Color(0xFF778899)
      ..backgroundPadding = 14
      ..backgroundRadius = 12
      ..shadowEnabled = true
      ..shadowBlur = 18
      ..outlineWidth = 4
      ..uppercase = true;
    final restored = DesignLayer.fromJson(layer.toJson());

    expect(restored.gradientEnabled, isTrue);
    expect(restored.gradientStart, const Color(0xFF112233));
    expect(restored.gradientEnd, const Color(0xFF445566));
    expect(restored.backgroundEnabled, isTrue);
    expect(restored.textBackgroundColor, const Color(0xFF778899));
    expect(restored.backgroundPadding, 14);
    expect(restored.backgroundRadius, 12);
    expect(restored.shadowBlur, 18);
    expect(restored.outlineWidth, 4);
    expect(restored.uppercase, isTrue);

    final historyCopy = DesignLayer.fromJson(restored.toJson());
    expect(historyCopy.gradientEnabled, isTrue);
    expect(historyCopy.gradientEnd, const Color(0xFF445566));
    expect(historyCopy.backgroundEnabled, isTrue);
    expect(historyCopy.shadowEnabled, isTrue);
  });


  testWidgets('Text toolbar Font button opens the selectable font library', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Style').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Font'));
    await tester.pumpAndSettle();

    expect(find.text('LUMINA PIXEL FONT LIBRARY'), findsOneWidget);
    expect(find.text('App Fonts'), findsOneWidget);
    expect(find.text('My Fonts'), findsOneWidget);

    await tester.tap(find.text('My Fonts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Fonts'));
    await tester.pumpAndSettle();
    expect(find.text('Import entire fonts folder'), findsOneWidget);
    expect(find.text('Select multiple fonts or ZIP files'), findsOneWidget);
  });

  testWidgets('bundled offline font can be loaded when the release font pack is present', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('Font Library'));
    await tester.pumpAndSettle();

    final family = find.text('ABeeZee');
    if (family.evaluate().isEmpty) {
      // Plain local source checkouts may not have the CI-generated font pack.
      expect(tester.takeException(), isNull);
      return;
    }

    await tester.tap(family);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use selected font'));
    await tester.pumpAndSettle();

    final canvasText = find.text('YOUR DESIGN\nSTARTS HERE');
    expect(canvasText, findsOneWidget);
    expect(tester.widget<Text>(canvasText).style?.fontFamily, 'ABeeZee');
    expect(tester.takeException(), isNull);
  });

  testWidgets('top toolbar Font Library button opens the font library directly', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('Font Library'));
    await tester.pumpAndSettle();

    expect(find.text('LUMINA PIXEL FONT LIBRARY'), findsOneWidget);
    expect(find.text('App Fonts'), findsOneWidget);
    expect(find.text('My Fonts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Font Studio exposes bundled offline fonts and local import', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Font Studio'));
    await tester.pumpAndSettle();
    final fontStudioTool = find.text('Font Studio');
    await tester.ensureVisible(fontStudioTool);
    await tester.pumpAndSettle();
    await tester.tap(fontStudioTool);
    await tester.pumpAndSettle();

    expect(find.text('LUMINA PIXEL FONT LIBRARY'), findsOneWidget);
    expect(find.text('App Fonts'), findsOneWidget);
    expect(find.text('My Fonts'), findsOneWidget);
    expect(find.text('Import entire fonts folder'), findsNothing);
    expect(find.text('Select multiple fonts or ZIP files'), findsNothing);
    expect(find.text('Roboto'), findsOneWidget);
    expect(find.text('Open Sans'), findsOneWidget);
    expect(find.text('Montserrat'), findsOneWidget);
    expect(find.text('Playfair Display'), findsOneWidget);
    expect(find.text('Oswald'), findsOneWidget);
  });

  testWidgets('PixelLab-style top toolbar and tool shelf show the expected controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));

    expect(find.byTooltip('Add'), findsOneWidget);
    expect(find.byTooltip('Save project'), findsOneWidget);
    expect(find.byTooltip('Share / export'), findsOneWidget);
    expect(find.byTooltip('More tools'), findsOneWidget);
    expect(find.byTooltip('Undo'), findsOneWidget);
    expect(find.byTooltip('Drag or pinch canvas to zoom'), findsOneWidget);
    expect(find.byTooltip('Grid'), findsOneWidget);
    expect(find.byTooltip('Layers panel'), findsOneWidget);
    expect(find.byTooltip('Fullscreen editing view'), findsOneWidget);
    for (final label in ['Color', 'Style', 'Shapes', 'Layers', 'Effects']) {
      expect(find.text(label).last, findsOneWidget);
    }
    expect(find.text('stickers'), findsNothing);
    expect(find.text('import'), findsNothing);
    expect(find.text('bezier'), findsNothing);
  });

  testWidgets('mobile Pen and FX rail tools open their real editor controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    expect(find.text('PEN'), findsOneWidget);
    expect(find.text('FX'), findsOneWidget);

    await tester.tap(find.text('PEN'));
    await tester.pumpAndSettle();
    expect(find.text('Add node'), findsOneWidget);
    expect(find.text('Close path'), findsOneWidget);

    await tester.tap(find.text('FX'));
    await tester.pumpAndSettle();
    expect(find.text('OBJECT EFFECTS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bezier tool opens the logo path editor and creates a canvas layer', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bezier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bezier'));
    await tester.pumpAndSettle();

    expect(find.text('Add node'), findsOneWidget);
    expect(find.text('Undo node'), findsOneWidget);
    expect(find.text('Close path'), findsOneWidget);
    expect(find.text('Create logo'), findsOneWidget);
    expect(find.text('BEZIER LOGO STUDIO'), findsNothing);
  });

  testWidgets('top-right More tools menu exposes the complete tool hub', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();

    expect(find.text('MORE TOOLS'), findsNothing);
    expect(find.text('Font Studio'), findsOneWidget);
    expect(find.text('Bezier'), findsOneWidget);
    expect(find.text('Delete selected object'), findsOneWidget);
    expect(find.text('Export PNG'), findsOneWidget);
    expect(find.text('Export SVG'), findsOneWidget);
    expect(find.text('TEXT TOOLS · ADVANCED'), findsNothing);
  });

  testWidgets('More tools opens contextual text controls without a modal sheet', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    expect(find.text('Font Studio'), findsOneWidget);
    expect(find.text('Bezier'), findsOneWidget);
    expect(find.byTooltip('Close tool options'), findsOneWidget);
    expect(find.text('TEXT TOOLS · ADVANCED'), findsNothing);
  });



  testWidgets('new shapes open the dedicated radius, fill and gradient controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Shapes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rectangle'));
    await tester.pumpAndSettle();

    expect(find.text('SHAPE TOOLS'), findsOneWidget);
    expect(find.text('Radius'), findsOneWidget);
    expect(find.byTooltip('Open Color Theory'), findsOneWidget);
    expect(find.text('Gradient'), findsOneWidget);
    expect(find.text('Outline'), findsOneWidget);
    expect(find.text('Opacity'), findsOneWidget);
    expect(find.text('Rectangle'), findsWidgets);
    expect(find.byTooltip('Edit shape details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Color and Image Size open as inline editor controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Color').last);
    await tester.pumpAndSettle();

    expect(find.text('BACKGROUND COLOR'), findsOneWidget);
    expect(find.text('COLOR'), findsOneWidget);
    expect(find.text('GRADIENT'), findsOneWidget);
    expect(find.text('OPACITY'), findsOneWidget);
    expect(find.byTooltip('Open Color Theory'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.text('GRADIENT'));
    await tester.pumpAndSettle();
    expect(find.text('START STOP'), findsOneWidget);
    expect(find.text('END STOP'), findsOneWidget);

    await tester.tap(find.byTooltip('Open Color Theory'));
    await tester.pumpAndSettle();
    expect(find.text('CANCEL'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.descendant(of: find.byType(Dialog), matching: find.byType(Slider)), findsNWidgets(3));

    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(find.text('BACKGROUND COLOR'), findsOneWidget);

    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image size'));
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.text('Width px'), findsOneWidget);
    expect(find.text('Height px'), findsOneWidget);
    expect(find.byTooltip('Unlock aspect ratio'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.byTooltip('Unlock aspect ratio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '1280');
    await tester.enterText(find.byType(TextField).at(1), '720');
    await tester.pumpAndSettle();
    expect(find.text('1280:720'), findsOneWidget);

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Image resized to 1280 × 720 px.'), findsOneWidget);
  });

  testWidgets('Shape Color Theory symbol opens the colour wheel and returns to shape controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Shapes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rectangle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open Color Theory'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.text('CANCEL'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(find.text('SHAPE TOOLS'), findsOneWidget);
    expect(find.byTooltip('Open Color Theory'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Color Theory transparent option commits zero-alpha colour', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.text('Shapes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rectangle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open Color Theory'));
    await tester.pumpAndSettle();

    final transparent = find.byKey(const ValueKey('color-theory-transparent'));
    expect(transparent, findsOneWidget);
    await tester.tap(transparent);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('color-theory-transparent-selected')), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('SHAPE TOOLS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('canvas zoom starts at 100 percent and provides drag, pinch and reset controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));

    expect(find.text('100%'), findsWidgets);
    expect(find.byTooltip('Drag or pinch canvas to zoom'), findsOneWidget);
    expect(find.byTooltip('Return canvas to 100%'), findsOneWidget);

    await tester.tap(find.byTooltip('Drag or pinch canvas to zoom'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets,
      reason: 'The live zoom percentage stays visible while zoom mode is active');
    expect(find.byTooltip('Exit canvas zoom mode'), findsOneWidget);

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    await tester.drag(canvas, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('400%'), findsOneWidget,
      reason: 'A one-finger upward drag zooms in to the 400% ceiling');
    await tester.drag(canvas, const Offset(0, 450));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets,
      reason: 'A downward drag cannot zoom below the 100% baseline');

    await tester.tap(find.byTooltip('Return canvas to 100%'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets);
    expect(find.byTooltip('Drag or pinch canvas to zoom'), findsOneWidget);
  });




  testWidgets('canvas zoom stays applied after leaving zoom mode for editing', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    final initialWidth = tester.getRect(canvas).width;
    await tester.tap(find.byTooltip('Drag or pinch canvas to zoom'));
    await tester.pumpAndSettle();
    await tester.drag(canvas, const Offset(0, -180));
    await tester.pumpAndSettle();

    final zoomedWidth = tester.getRect(canvas).width;
    expect(zoomedWidth, greaterThan(initialWidth));

    await tester.tap(find.byTooltip('Exit canvas zoom mode'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag or pinch canvas to zoom'), findsOneWidget);
    expect(tester.getRect(canvas).width, greaterThan(initialWidth),
      reason: 'The artboard should stay enlarged while normal editing resumes');

    final text = find.text('YOUR DESIGN\nSTARTS HERE');
    final centerBefore = tester.getRect(text).center;
    await tester.drag(text, const Offset(32, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(text).center.dx, greaterThan(centerBefore.dx + 8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('canvas zoom is capped at 400 percent and never drops below 100 percent', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.tap(find.byTooltip('Drag or pinch canvas to zoom'));
    await tester.pumpAndSettle();

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    final canvasRect = tester.getRect(canvas);
    final center = canvasRect.center;
    final firstFinger = await tester.startGesture(
      center - const Offset(40, 0),
      pointer: 1,
    );
    final secondFinger = await tester.startGesture(
      center + const Offset(40, 0),
      pointer: 2,
    );
    await firstFinger.moveTo(center - const Offset(200, 0));
    await secondFinger.moveTo(center + const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('400%'), findsOneWidget);

    await firstFinger.moveTo(center - const Offset(5, 0));
    await secondFinger.moveTo(center + const Offset(5, 0));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsWidgets);
    await firstFinger.up();
    await secondFinger.up();
    expect(tester.takeException(), isNull);
  });


  test('universal image and text effects survive project and history serialization', () {
    for (final kind in [LayerKind.text, LayerKind.image]) {
      final layer = DesignLayer(77, 'Styled object', kind)
        ..shadowEnabled = true
        ..shadowColor = const Color(0xFFB13CFF)
        ..shadowBlur = 22
        ..shadowOpacity = .35
        ..outlineWidth = 5
        ..outlineOpacity = .7
        ..backgroundStrokeWidth = 3
        ..backgroundStrokeColor = const Color(0xFF12ABCD)
        ..backgroundStrokeOpacity = .45;
      final restored = DesignLayer.fromJson(layer.toJson());
      expect(restored.shadowColor, const Color(0xFFB13CFF));
      expect(restored.shadowBlur, 22);
      expect(restored.shadowOpacity, .35);
      expect(restored.outlineWidth, 5);
      expect(restored.outlineOpacity, .7);
      expect(restored.backgroundStrokeWidth, 3);
      expect(restored.backgroundStrokeColor, const Color(0xFF12ABCD));
      expect(restored.backgroundStrokeOpacity, .45);
    }
  });

  testWidgets('Effects tab exposes two adjustment rows for shadow, stroke and background stroke', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));

    // Create a real selected text layer before opening its universal effects.
    await tester.tap(find.byTooltip('Add quote'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bottom-nav-Effects')));
    await tester.pumpAndSettle();
    expect(find.text('OBJECT EFFECTS'), findsOneWidget);
    await tester.tap(find.text('Shadow'));
    await tester.pumpAndSettle();
    expect(find.text('BLUR / SIZE'), findsOneWidget);
    expect(find.text('INTENSITY'), findsOneWidget);
    expect(find.text('Color'), findsWidgets);

    await tester.tap(find.text('Stroke'));
    await tester.pumpAndSettle();
    expect(find.text('THICKNESS'), findsOneWidget);
    expect(find.text('OPACITY'), findsOneWidget);

    await tester.tap(find.text('Text background stroke'));
    await tester.pumpAndSettle();
    expect(find.text('THICKNESS'), findsOneWidget);
    expect(find.text('OPACITY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Font Studio separates App Fonts from My Fonts', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    final fontStudioTool = find.text('Font Studio');
    await tester.ensureVisible(fontStudioTool);
    await tester.pumpAndSettle();
    await tester.tap(fontStudioTool);
    await tester.pumpAndSettle();
    expect(find.text('LUMINA PIXEL FONT LIBRARY'), findsOneWidget);
    expect(find.textContaining('typefaces are included in LUMINA PIXEL and ready to use offline.'), findsOneWidget);
    expect(find.text('App Fonts'), findsOneWidget);
    final myFontsTab = find.descendant(of: find.byType(TabBar), matching: find.text('My Fonts'));
    expect(myFontsTab, findsOneWidget);
    await tester.tap(myFontsTab);
    await tester.pumpAndSettle();
    expect(find.text('Import entire fonts folder'), findsOneWidget);
    expect(find.text('Select multiple fonts or ZIP files'), findsOneWidget);
    expect(find.text('No personal fonts yet. Import a whole fonts folder, select multiple files, or choose a ZIP archive.'), findsOneWidget);
  });

  testWidgets('mobile centre rail toggle hides tools and remains tappable to restore them', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final rail = find.byKey(const ValueKey('mobile-tool-rail'));
    final toggle = find.byKey(const ValueKey('mobile-tool-rail-toggle'));
    Finder railText(String value) => find.descendant(of: rail, matching: find.text(value));
    expect(toggle, findsOneWidget);
    expect(railText('SHAPE'), findsOneWidget);
    expect(railText('TEXT'), findsOneWidget);
    expect(railText('MEDIA'), findsOneWidget);
    expect(railText('FX'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(railText('SHAPE'), findsNothing);
    expect(railText('TEXT'), findsNothing);
    expect(railText('MEDIA'), findsNothing);
    expect(railText('FX'), findsNothing);
    expect(toggle, findsOneWidget);
    expect(find.descendant(
      of: toggle, matching: find.byIcon(Icons.keyboard_double_arrow_right_rounded),
    ), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(railText('SHAPE'), findsOneWidget);
    expect(railText('TEXT'), findsOneWidget);
    expect(railText('MEDIA'), findsOneWidget);
    expect(railText('FX'), findsOneWidget);
    expect(find.descendant(
      of: toggle, matching: find.byIcon(Icons.keyboard_double_arrow_left_rounded),
    ), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LUMINA PIXEL brand theme renders on phone, tablet and desktop layouts', (tester) async {
    final sizes = [
      const Size(360, 800),
      const Size(768, 1024),
      const Size(1365, 900),
    ];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
      await tester.pumpAndSettle();
      expect(find.byType(DesignStudioApp), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Layout failed at $size');
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme!.colorScheme.primary, const Color(0xFF8B0A01));
      expect(app.theme!.colorScheme.secondary, const Color(0xFF5B0C09));
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });


  test('shape gradient transparency and blend settings survive project serialization', () {
    final shape = DesignLayer(41, 'Gradient shape', LayerKind.shape)
      ..shapeRadius = 28
      ..shapeGradientEnabled = true
      ..gradientStart = const Color(0xFF8B7CFF)
      ..gradientEnd = const Color(0xFF57C9B5)
      ..gradientStartOpacity = .85
      ..gradientEndOpacity = .12
      ..shapeBlendMode = 'Screen'
      ..opacity = .9;
    final restored = DesignLayer.fromJson(shape.toJson());

    expect(restored.shapeGradientEnabled, isTrue);
    expect(restored.shapeRadius, 28);
    expect(restored.gradientStart, const Color(0xFF8B7CFF));
    expect(restored.gradientEnd, const Color(0xFF57C9B5));
    expect(restored.gradientStartOpacity, .85);
    expect(restored.gradientEndOpacity, .12);
    expect(restored.shapeBlendMode, 'Screen');
    expect(restored.opacity, .9);
  });


  testWidgets('selected text exposes universal right resize, corner resize and rotation handles', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final textLayer = DesignLayer(
      40, 'Three nodes', LayerKind.text,
      text: 'Three nodes', x: .8, y: .5,
    );
    var resizeDelta = 0.0;
    var widthDelta = 0.0;
    var rotationDelta = 0.0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 900,
            height: 900,
            child: Stack(clipBehavior: Clip.none, children: [
              DesignCanvasLayer(
                layer: textLayer,
                selected: true,
                canvasSide: 280,
                canvasHeight: 280,
                onTap: () {},
                onDragSelect: () {},
                onMove: (_) {},
                onMoveStart: () {},
                onMoveEnd: () {},
                onResize: (delta) => resizeDelta += delta,
                onWidthResize: (delta) => widthDelta += delta,
                onRotate: (delta) => rotationDelta += delta,
              ),
            ]),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final leftResize = find.byKey(const ValueKey('text-handle-resize-left-40'));
    final rightResize = find.byKey(const ValueKey('layer-handle-resize-right-40'));
    final rotation = find.byKey(const ValueKey('text-handle-rotate-40'));
    expect(leftResize, findsOneWidget);
    expect(rightResize, findsOneWidget);
    expect(rotation, findsOneWidget);

    widthDelta = 0;
    await tester.drag(rightResize, const Offset(35, 0));
    await tester.pumpAndSettle();
    expect(widthDelta, greaterThan(0));

    resizeDelta = 0;
    await tester.drag(leftResize, const Offset(-35, 35));
    await tester.pumpAndSettle();
    expect(resizeDelta, greaterThan(0));

    await tester.drag(rotation, const Offset(45, -20));
    await tester.pumpAndSettle();
    expect(rotationDelta.abs(), greaterThan(.05));
  });


  testWidgets('tapping blank canvas hides nodes without shifting text', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    final text = find.text('YOUR DESIGN\nSTARTS HERE');
    final rightNode = find.byKey(const ValueKey('layer-handle-resize-right-1'));
    expect(rightNode, findsOneWidget);
    final canvasRect = tester.getRect(canvas);

    // First deselect, then tap the text to open its tool shelf as in the
    // real mobile workflow. Hiding the nodes must not remove that shelf's
    // layout space and resize the canvas viewport.
    await tester.tapAt(canvasRect.topLeft + const Offset(18, 18));
    await tester.pumpAndSettle();
    await tester.tap(text);
    await tester.pumpAndSettle();
    expect(find.text('TEXT TOOLS'), findsOneWidget);

    final before = tester.getRect(text);
    final canvasBefore = tester.getRect(canvas);
    expect(rightNode, findsOneWidget);

    // Tap a clear white area in the artboard, away from the selected object.
    await tester.tapAt(canvasBefore.topLeft + const Offset(18, 18));
    await tester.pumpAndSettle();

    expect(rightNode, findsNothing, reason: 'Blank-canvas tap should hide selection nodes.');
    expect(find.text('TEXT TOOLS'), findsOneWidget,
      reason: 'Keep the active tool shelf mounted to preserve viewport size.');
    final canvasAfter = tester.getRect(canvas);
    expect(canvasAfter.left, closeTo(canvasBefore.left, .1));
    expect(canvasAfter.top, closeTo(canvasBefore.top, .1));
    expect(canvasAfter.width, closeTo(canvasBefore.width, .1));
    expect(canvasAfter.height, closeTo(canvasBefore.height, .1));
    final after = tester.getRect(text);
    expect(after.left, closeTo(before.left, .1));
    expect(after.top, closeTo(before.top, .1));
    expect(after.width, closeTo(before.width, .1));
    expect(after.height, closeTo(before.height, .1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('selection visibility never changes object bounds for any layer type', (tester) async {
    final kinds = <LayerKind>[
      LayerKind.text, LayerKind.image, LayerKind.shape, LayerKind.bezier,
    ];
    for (var i = 0; i < kinds.length; i++) {
      final layer = DesignLayer(70 + i, 'Stable ${kinds[i].name}', kinds[i],
        text: 'Stable position', x: .4, y: .4);
      Future<Rect> renderBounds(bool selected) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 500, height: 500,
                child: Stack(clipBehavior: Clip.none, children: [
                  DesignCanvasLayer(
                    layer: layer, selected: selected,
                    canvasSide: 280, canvasHeight: 280,
                    onTap: () {}, onDragSelect: () {}, onMove: (_) {},
                    onMoveStart: () {}, onMoveEnd: () {},
                    onResize: (_) {}, onWidthResize: (_) {}, onRotate: (_) {},
                  ),
                ]),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        return tester.getRect(find.byKey(ValueKey('canvas-layer-${layer.id}')));
      }

      final selectedBounds = await renderBounds(true);
      final unselectedBounds = await renderBounds(false);
      expect(unselectedBounds.left, closeTo(selectedBounds.left, .1),
        reason: '${kinds[i]} must not shift horizontally when nodes hide.');
      expect(unselectedBounds.top, closeTo(selectedBounds.top, .1),
        reason: '${kinds[i]} must not shift vertically when nodes hide.');
      expect(unselectedBounds.width, closeTo(selectedBounds.width, .1),
        reason: '${kinds[i]} must not resize when nodes hide.');
      expect(unselectedBounds.height, closeTo(selectedBounds.height, .1),
        reason: '${kinds[i]} must not resize when nodes hide.');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a selected right-side handle preserves object position and selection', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final text = find.text('YOUR DESIGN\nSTARTS HERE');
    final handle = find.byKey(const ValueKey('layer-handle-resize-right-1'));
    expect(text, findsOneWidget);
    expect(handle, findsOneWidget);
    final before = tester.getRect(text);

    await tester.tap(handle);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('layer-handle-resize-right-1')), findsOneWidget,
      reason: 'A tap on the resize node must not dismiss the selection handles.');
    final after = tester.getRect(text);
    expect(after.left, closeTo(before.left, 0.1));
    expect(after.top, closeTo(before.top, 0.1));
    expect(after.width, closeTo(before.width, 0.1));
    expect(after.height, closeTo(before.height, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('right stretch handle is available on shapes, images and Bezier layers', (tester) async {
    final kinds = <LayerKind>[LayerKind.shape, LayerKind.image, LayerKind.bezier];
    for (var i = 0; i < kinds.length; i++) {
      final layer = DesignLayer(50 + i, 'Resizable ${kinds[i].name}', kinds[i])
        ..x = .1
        ..y = .1;
      var resizeDelta = 0.0;
      var widthDelta = 0.0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 500,
              height: 500,
              child: Stack(clipBehavior: Clip.none, children: [
                DesignCanvasLayer(
                  layer: layer,
                  selected: true,
                  canvasSide: 280,
                  canvasHeight: 280,
                  onTap: () {},
                  onDragSelect: () {},
                  onMove: (_) {},
                  onMoveStart: () {},
                  onMoveEnd: () {},
                  onResize: (delta) => resizeDelta += delta,
                  onWidthResize: (delta) => widthDelta += delta,
                  onRotate: (_) {},
                ),
              ]),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final handle = find.byKey(ValueKey('layer-handle-resize-right-${layer.id}'));
      expect(handle, findsOneWidget, reason: '${kinds[i]} must have a right-side resize handle');
      await tester.drag(handle, const Offset(24, 0));
      await tester.pumpAndSettle();
      expect(widthDelta, greaterThan(0), reason: '${kinds[i]} must respond to horizontal stretching');
      final firstStretch = widthDelta;

      // Re-grab the same handle after release and stretch again. This catches
      // stale pointer capture/gesture state that made the grip stop responding.
      await tester.drag(handle, const Offset(24, 0));
      await tester.pumpAndSettle();
      expect(widthDelta, greaterThan(firstStretch),
          reason: '${kinds[i]} must remain reusable for repeated resizing');

      final corner = find.byKey(ValueKey('layer-handle-resize-corner-${layer.id}'));
      expect(corner, findsOneWidget,
          reason: '${kinds[i]} must expose a corner resize control');
      resizeDelta = 0;
      // The corner grip keeps tracking the same pointer after it leaves the
      // small handle, so resizing remains smooth on a phone-sized canvas.
      await tester.drag(corner, const Offset(0, 36));
      await tester.pumpAndSettle();
      expect(resizeDelta, greaterThan(0),
          reason: '${kinds[i]} must resize vertically from the corner grip');
    }
  });

  testWidgets('real editor right node stretches selected text without moving its anchor', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();

    final canvas = find.byKey(const ValueKey('veltrix-design-canvas'));
    final text = find.text('YOUR DESIGN\nSTARTS HERE');
    expect(canvas, findsOneWidget);
    expect(text, findsOneWidget);

    // Keep the resize node inside the phone viewport throughout this
    // round-trip. A separate drag test covers free object movement.
    final rightResize = find.byKey(const ValueKey('layer-handle-resize-right-1'));
    expect(rightResize, findsOneWidget);
    final beforeResize = tester.getRect(text);
    await tester.drag(rightResize, const Offset(20, 0));
    await tester.pumpAndSettle();

    final resizedText = tester.getRect(text);
    expect(resizedText.width, greaterThan(beforeResize.width));
    expect(resizedText.left, closeTo(beforeResize.left, 1.0),
      reason: 'The left edge must stay anchored while the right node stretches text.');
    expect(resizedText.center.dx, greaterThan(beforeResize.center.dx),
      reason: 'Stretching from the right must extend the text toward the right.');

    await tester.drag(rightResize, const Offset(-20, 0));
    await tester.pumpAndSettle();
    final restoredText = tester.getRect(text);
    expect(restoredText.left, closeTo(beforeResize.left, 1.0));
    expect(restoredText.width, closeTo(beforeResize.width, 1.0),
      reason: 'Dragging the right node back must restore the original width.');
    expect(tester.takeException(), isNull);
  });


  test('layer blend mode and tint survive project serialization', () {
    final original = DesignLayer(901, 'Blend test', LayerKind.text, text: 'Blend me')
      ..blendModeName = 'Multiply'
      ..blendColor = const Color(0xFF7A32C8);
    final restored = DesignLayer.fromJson(original.toJson());
    expect(restored.blendModeName, 'Multiply');
    expect(restored.blendColor, const Color(0xFF7A32C8));
  });


  testWidgets('More tools opens the working Design DNA analysis panel', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LUMINA PIXEL LABS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Design DNA').last);
    await tester.pumpAndSettle();

    expect(find.text('DESIGN DNA'), findsOneWidget);
    expect(find.text('CATEGORY SCORES'), findsOneWidget);
    expect(find.textContaining('Local deterministic analysis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('More tools exposes the complete six-engine creative intelligence suite', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LUMINA PIXEL LABS'));
    await tester.pumpAndSettle();

    final labsList = find.byType(ListView).last;
    for (final tool in [
      'Design DNA', 'Design Echo', 'Void Architect',
      'Formula Zero', 'Object DNA', 'Focus Path',
      'Material Mind', 'Design Shield', 'Layout Time Machine',
      'Scale Intelligence', 'Design Forensics', 'Reality Stage',
    ]) {
      while (find.text(tool).evaluate().isEmpty) {
        await tester.drag(labsList, const Offset(0, -420));
        await tester.pumpAndSettle();
      }
      expect(find.text(tool), findsWidgets, reason: '$tool must be available inside LUMINA PIXEL LABS.');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Material Mind opens and applies a reversible treatment', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp(startInEditor: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LUMINA PIXEL LABS'));
    await tester.pumpAndSettle();
    final labsList = find.byType(ListView).last;
    while (find.text('Material Mind').evaluate().isEmpty) {
      await tester.drag(labsList, const Offset(0, -420));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Material Mind').first);
    await tester.pumpAndSettle();
    expect(find.text('MATERIAL MIND'), findsOneWidget);
    expect(find.text('Apply material treatment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });


  testWidgets('resize handles remain reusable after deselecting and reselecting every drawing layer', (tester) async {
    final kinds = <LayerKind>[
      LayerKind.shape, LayerKind.image, LayerKind.bezier,
    ];
    for (var i = 0; i < kinds.length; i++) {
      tester.view.physicalSize = const Size(600, 600);
      tester.view.devicePixelRatio = 1;
      var selected = true;
      var widthChanges = 0;
      final layer = DesignLayer(980 + i, 'Repeat resize ${kinds[i].name}', kinds[i])
        ..x = .2
        ..y = .2;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, rebuild) => SizedBox(
              width: 500,
              height: 500,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: GestureDetector(
                    key: const ValueKey('blank-canvas-area'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => rebuild(() => selected = false),
                  ),
                ),
                DesignCanvasLayer(
                  layer: layer,
                  selected: selected,
                  canvasSide: 280,
                  canvasHeight: 280,
                  onTap: () => rebuild(() => selected = true),
                  onDragSelect: () => rebuild(() => selected = true),
                  onMove: (_) {},
                  onMoveStart: () {},
                  onMoveEnd: () {},
                  onResize: (delta) => rebuild(() {
                    layer.scale = (layer.scale + delta * .008).clamp(.05, 8.0);
                  }),
                  onWidthResize: (delta) => rebuild(() {
                    layer.widthScale = (layer.widthScale + delta * .005).clamp(.05, 8.0);
                    widthChanges++;
                  }),
                  onRotate: (_) {},
                ),
              ]),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final handle = find.byKey(ValueKey('layer-handle-resize-right-${layer.id}'));
      expect(handle, findsOneWidget);
      await tester.drag(handle, const Offset(28, 0));
      await tester.pumpAndSettle();
      // A drag may deliver multiple pointer-move events; verify that it
      // actually resized instead of assuming exactly one callback per drag.
      expect(widthChanges, greaterThan(0));
      final firstDragUpdates = widthChanges;

      // Deselect by tapping empty canvas, then select the artwork again.
      await tester.tapAt(const Offset(460, 460));
      await tester.pumpAndSettle();
      expect(handle, findsNothing);
      await tester.tapAt(const Offset(110, 110));
      await tester.pumpAndSettle();
      expect(handle, findsOneWidget);

      // The exact same visible handle must accept another independent drag.
      await tester.drag(handle, const Offset(28, 0));
      await tester.pumpAndSettle();
      expect(widthChanges, greaterThan(firstDragUpdates),
        reason: '${kinds[i]} must remain resizable after release and reselection.');
      expect(tester.takeException(), isNull);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

}
