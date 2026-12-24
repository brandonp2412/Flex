import 'package:flex/graph/exercise_graph_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/graph_fixtures.dart';
import 'support/test_app.dart';

Future<void> pumpCardioPage(
  WidgetTester tester,
  FlexTestHarness harness, {
  Size? surfaceSize,
}) async {
  for (final element in graphData) {
    await insertGraphSet(
      harness.database,
      'Run',
      0,
      date: element.dateTime,
      cardio: true,
      unit: 'km',
      duration: element.reps,
      distance: element.weight,
    );
  }

  await harness.pump(
    tester,
    DefaultTabController(
      length: 1,
      child: ExerciseGraphPage(
        cardio: true,
        initialName: 'Run',
        initialUnit: 'km',
      ),
    ),
    surfaceSize: surfaceSize,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('CardioPage displays', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpCardioPage(tester, harness);

    expect(find.text('Run'), findsOne);
    expect(find.text('Pace (distance / time)'), findsOne);
    expect(find.byTooltip('Edit'), findsOne);

    await tester.tap(find.byKey(const Key('graph-options-button')));
    await tester.pumpAndSettle();
    expect(find.text('Start date'), findsOne);
    expect(find.text('Stop date'), findsOne);
  });

  testWidgets('CardioPage opens options from below the graph on desktop', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await pumpCardioPage(tester, harness, surfaceSize: const Size(1200, 800));

    final optionsButton = find.byKey(const Key('graph-options-button'));
    expect(optionsButton, findsOneWidget);
    expect(tester.widget<TextButton>(optionsButton), isA<TextButton>());
    expect(find.text('Start date'), findsNothing);

    await tester.tap(optionsButton);
    await tester.pumpAndSettle();

    expect(find.text('Start date'), findsOne);
    expect(find.text('Stop date'), findsOne);
    expect(find.text('Data points'), findsOne);
    expect(find.text('Space points by date'), findsOne);
    expect(find.text('Curve lines'), findsOne);
    expect(tester.takeException(), null);
  });

  testWidgets('CardioPage edits', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpCardioPage(tester, harness);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Update all run'), findsOne);
  });

  testWidgets('CardioPage selects metrics', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpCardioPage(tester, harness);

    var currentMetric = 'Pace (distance / time)';
    for (final metric in ['Duration', 'Distance']) {
      await tester.tap(find.text(currentMetric));
      await tester.pumpAndSettle();
      await tester.tap(find.text(metric));
      await tester.pumpAndSettle();
      expect(find.text(metric), findsOne);
      currentMetric = metric;
    }
  });
}
