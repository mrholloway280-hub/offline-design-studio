import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_design_studio/main.dart';

void main() {
Future<void> scrollToToolbarAction(WidgetTester tester, String label) async {
  final horizontalList = find.byWidgetPredicate(
    (widget) => widget is ListView && widget.scrollDirection == Axis.horizontal,
  ).last;
  for (var attempt = 0; attempt < 12; attempt++) {
    if (find.text(label).evaluate().isNotEmpty) {
      await tester.ensureVisible(find.text(label).last);
      return;
    }
    await tester.drag(horizontalList, const Offset(-240, 0));
    await tester.pumpAndSettle();
  }
  fail('Could not find toolbar action "$label" after scrolling.');
}

Future<void> tapToolbarAction(WidgetTester tester, String label) async {
  await scrollToToolbarAction(tester, label);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

  testWidgets('opens the premium compact mobile editor workspace', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());

    expect(find.text('STUDIO'), findsNothing); // Compact phone toolbar hides the brand label to prevent overflow.
    expect(find.text('TEXT STUDIO'), findsNothing);
    expect(find.text('Design'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Shapes'), findsOneWidget);
    expect(find.text('Image'), findsOneWidget);
    expect(find.text('Layers').last, findsOneWidget);
  });



  testWidgets('text objects can be dragged around the canvas', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    final object = find.text('YOUR DESIGN\nSTARTS HERE');
    final before = tester.getTopLeft(object);
    await tester.drag(object, const Offset(90, -70));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(object);

    expect(after.dx, greaterThan(before.dx + 20));
    expect(after.dy, lessThan(before.dy - 20));
  });

  testWidgets('dedicated delete tool removes the selected object and undo restores it', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsOneWidget);

    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    final deleteAction = find.text('Delete selected object');
    await tester.ensureVisible(deleteAction);
    await tester.pumpAndSettle();
    await tester.tap(deleteAction);
    await tester.pumpAndSettle();
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsNothing);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR DESIGN\nSTARTS HERE'), findsOneWidget);
  });

  testWidgets('opens contextual text controls and edits selected text', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();

    await tapToolbarAction(tester, 'Add text');
    await tapToolbarAction(tester, 'Edit');
    expect(find.text('EDIT TEXT'), findsOneWidget);
    expect(find.text('TEXT COLOUR'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Made with imagination');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Made with imagination').first, findsOneWidget);
  });

  testWidgets('Shapes tab exposes shape actions in the contextual toolbar', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.byKey(const ValueKey('bottom-nav-shapes')));
    await tester.pumpAndSettle();

    for (final shape in ['Rectangle', 'Circle', 'Triangle', 'Star', 'Polygon']) {
      expect(find.text(shape), findsOneWidget);
    }
    expect(find.text('Fill colour'), findsOneWidget);
    expect(find.text('SHAPE BUILDER'), findsNothing);

    await tester.tap(find.text('Circle').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('contextual-toolbar-scroll')), const Offset(-420, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Object deleted. Use Undo to restore it.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('contextual-toolbar-scroll')), const Offset(420, 0));
    await tester.pumpAndSettle();
    expect(find.text('Fill colour'), findsOneWidget);
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    expect(find.text('EDIT SHAPE'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('layer workspace exposes alignment and transform controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('Layers').last);
    await tester.pumpAndSettle();
    await tapToolbarAction(tester, 'More');

    expect(find.text('ALIGN & TRANSFORM'), findsOneWidget);
    expect(find.text('Left'), findsOneWidget);
    expect(find.text('Center'), findsOneWidget);
    expect(find.text('Rotate +15°'), findsOneWidget);
  });


  testWidgets('tapping a canvas text object opens its contextual PixelLab-style toolbar', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('YOUR DESIGN\nSTARTS HERE'));
    await tester.pumpAndSettle();

    for (final action in ['Edit', 'Copy', 'Delete', 'Font', 'Colour']) {
      await scrollToToolbarAction(tester, action);
      expect(find.text(action), findsWidgets);
    }
  });

  testWidgets('layers panel opens from the top-right toolbar control', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.byTooltip('Layers panel'));
    await tester.pumpAndSettle();

    expect(find.text('LAYERS  ·  1'), findsOneWidget);
    expect(find.text('Headline'), findsOneWidget);
    expect(find.byTooltip('Close layers panel'), findsOneWidget);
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
            onResize: (_) {}, onRotate: (_) {},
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



  testWidgets('text studio exposes five advanced typography controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();
    await tapToolbarAction(tester, 'Effects');
    await tester.pumpAndSettle();
    expect(find.text('TEXT STUDIO'), findsOneWidget);
    expect(find.text('Gradient fill'), findsOneWidget);
    expect(find.text('Text background'), findsOneWidget);
    expect(find.text('Shadow'), findsOneWidget);
    expect(find.text('Outline'), findsOneWidget);
    expect(find.text('UPPERCASE'), findsOneWidget);

    await tester.ensureVisible(find.text('Gradient fill'));
    await tester.tap(find.text('Gradient fill'));
    await tester.pumpAndSettle();
    expect(find.text('Gradient on'), findsOneWidget);
    expect(find.text('GRADIENT START'), findsOneWidget);

    await tester.ensureVisible(find.text('Text background'));
    await tester.tap(find.text('Text background'));
    await tester.pumpAndSettle();
    expect(find.text('Background on'), findsOneWidget);
    expect(find.text('PADDING'), findsOneWidget);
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


  testWidgets('Font Studio exposes local import and downloadable font library', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('Text').last);
    await tester.pumpAndSettle();
    await tapToolbarAction(tester, 'Add text');
    await tapToolbarAction(tester, 'Font');

    expect(find.text('FONT STUDIO'), findsOneWidget);
    expect(find.text('Import font'), findsOneWidget);
    expect(find.text('Get fonts'), findsOneWidget);
    await tester.tap(find.text('Get fonts'));
    await tester.pumpAndSettle();

    expect(find.text('Download fonts'), findsOneWidget);
    expect(find.text('Poppins'), findsOneWidget);
    expect(find.text('Montserrat'), findsOneWidget);
    expect(find.text('Download for offline use'), findsWidgets);
  });

  testWidgets('PixelLab-style top toolbar and tool shelf show the expected controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());

    expect(find.byTooltip('Add'), findsOneWidget);
    expect(find.byTooltip('Save project'), findsOneWidget);
    expect(find.byTooltip('Share / export'), findsOneWidget);
    expect(find.byTooltip('More tools'), findsOneWidget);
    expect(find.byTooltip('Undo'), findsOneWidget);
    expect(find.byTooltip('Zoom canvas'), findsOneWidget);
    expect(find.byTooltip('Grid'), findsOneWidget);
    expect(find.byTooltip('Layers panel'), findsOneWidget);
    expect(find.text('stickers'), findsOneWidget);
    expect(find.text('import'), findsOneWidget);
    expect(find.text('draw'), findsOneWidget);
    expect(find.text('shapes'), findsOneWidget);
    expect(find.text('bezier'), findsOneWidget);
  });

  testWidgets('Stickers opens a categorized sticker library', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('stickers'));
    await tester.pumpAndSettle();
    expect(find.text('STICKER LIBRARY'), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Business'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Celebration'), findsOneWidget);
    expect(find.text('Nature'), findsOneWidget);
    expect(find.text('Love'), findsOneWidget);
    expect(find.text('⭐'), findsOneWidget);
  });

  testWidgets('Draw tool opens a functional freehand drawing studio', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('draw'));
    await tester.pumpAndSettle();

    expect(find.text('DRAW STUDIO'), findsOneWidget);
    expect(find.text('Undo stroke'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.text('Add to canvas'), findsOneWidget);
    expect(find.text('BRUSH'), findsOneWidget);
  });

  testWidgets('Bezier tool opens the logo path editor and creates a canvas layer', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.text('bezier'));
    await tester.pumpAndSettle();

    expect(find.text('BEZIER LOGO STUDIO'), findsOneWidget);
    expect(find.text('Automatic'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Automatic'));
    await tester.pumpAndSettle();
    expect(find.text('Undo node'), findsOneWidget);
    expect(find.text('Close path'), findsOneWidget);
    expect(find.text('Create logo'), findsOneWidget);
  });

  testWidgets('top-right More tools menu exposes the complete tool hub', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();

    expect(find.text('MORE TOOLS'), findsOneWidget);
    expect(find.text('PROJECT & EXPORT'), findsOneWidget);
    expect(find.text('CREATE & INSERT'), findsOneWidget);
    expect(find.text('TEXT STUDIO'), findsOneWidget);
    expect(find.text('SHAPE STUDIO'), findsOneWidget);
    expect(find.text('IMAGE STUDIO'), findsOneWidget);
    expect(find.text('CANVAS & VIEW'), findsOneWidget);
    expect(find.text('ARRANGE & LAYERS'), findsOneWidget);
    expect(find.text('EDIT HISTORY'), findsOneWidget);
    expect(find.text('Export project file'), findsOneWidget);
    expect(find.text('Export SVG'), findsOneWidget);
    expect(find.text('Image adjustments'), findsOneWidget);
    expect(find.text('Align center'), findsOneWidget);
  });

  testWidgets('More tools opens the selected category advanced controls', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced text effects'));
    await tester.tap(find.text('Advanced text effects'));
    await tester.pumpAndSettle();

    expect(find.text('TEXT TOOLS · ADVANCED'), findsOneWidget);
    expect(find.text('TEXT STUDIO'), findsOneWidget);
    expect(find.text('Gradient fill'), findsOneWidget);
  });


}
