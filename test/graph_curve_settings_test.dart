import 'package:flex/graph/graph_curve_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('curve controls persist graph line settings', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();

    await harness.pump(tester, const Scaffold(body: GraphCurveSettings()));
    await tester.pumpAndSettle();

    expect(find.text('Curve lines'), findsOne);
    expect(find.text('Smoothness'), findsOne);

    final initial = await harness.database
        .select(harness.database.settings)
        .getSingle();
    expect(initial.curveLines, isTrue);

    await tester.tap(find.byKey(const Key('curve-lines-toggle')));
    await tester.pumpAndSettle();

    final updated = await harness.database
        .select(harness.database.settings)
        .getSingle();
    expect(updated.curveLines, isFalse);
  });
}
