import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_design_studio/main.dart';

void main() {
  testWidgets('opens the compact mobile editor workspace', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());

    expect(find.text('DESIGN STUDIO'), findsOneWidget);
    expect(find.text('my projects'), findsOneWidget);
    expect(find.text('Design'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Effects'), findsOneWidget);
  });

  testWidgets('opens text insertion and applies edited text', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignStudioApp());
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.title));
    await tester.pumpAndSettle();

    expect(find.text('Text editor'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Made with imagination');
    await tester.tap(find.text('Apply text'));
    await tester.pumpAndSettle();

    expect(find.text('Made with imagination'), findsOneWidget);
  });
}
