import 'package:flutter_test/flutter_test.dart';
import 'package:offline_design_studio/main.dart';

void main() {
  testWidgets('workspace opens with starter layers', (tester) async {
    await tester.pumpWidget(const DesignStudioApp());

    expect(find.text('DESIGN STUDIO'), findsOneWidget);
    expect(find.text('Headline'), findsOneWidget);
    expect(find.text('Background shape'), findsOneWidget);
  });

  testWidgets('adding text creates and selects a layer', (tester) async {
    await tester.pumpWidget(const DesignStudioApp());

    await tester.tap(find.byTooltip('Add text'));
    await tester.pump();

    expect(find.text('New text'), findsOneWidget);
    expect(find.text('Selected: New text'), findsOneWidget);
  });
}
