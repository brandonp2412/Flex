import 'package:drift/drift.dart';
import 'package:flex/graph/exercise_graph_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/graph_fixtures.dart';
import 'support/test_app.dart';

Future<void> pumpStrengthPage(
  WidgetTester tester,
  FlexTestHarness harness, {
  Size? surfaceSize,
  bool bodyWeight = false,
}) async {
  await harness.database.planExercises.deleteAll();
  await harness.database.plans.deleteAll();
  await seedGraphFixtures(harness.database);
  await harness.database.plans.insertAll(screenshotPlans);

  await harness.pump(
    tester,
    DefaultTabController(
      length: 1,
      child: ExerciseGraphPage(
        initialName: screenshotExercise,
        initialUnit: 'kg',
        bodyWeight: bodyWeight,
      ),
    ),
    surfaceSize: surfaceSize,
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('StrengthPage displays', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpStrengthPage(tester, harness);

    expect(find.text(screenshotExercise), findsOne);
    expect(find.text('Best weight'), findsOne);
    expect(find.byTooltip('Edit'), findsOne);
  });

  testWidgets('StrengthPage opens options from below the graph on desktop', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await pumpStrengthPage(tester, harness, surfaceSize: const Size(900, 800));

    final optionsButton = find.byKey(const Key('graph-options-button'));
    expect(optionsButton, findsOneWidget);
    expect(find.text('Start date'), findsNothing);

    await tester.tap(optionsButton);
    await tester.pumpAndSettle();

    expect(find.text('Start date'), findsOne);
    expect(find.text('Stop date'), findsOne);
    expect(find.text('Data points'), findsOne);
    expect(find.text('Curve lines'), findsOne);
    expect(tester.takeException(), null);
  });

  testWidgets('Weight graph uses the shared text options button', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await pumpStrengthPage(tester, harness, bodyWeight: true);

    final optionsButton = find.byKey(const Key('graph-options-button'));
    expect(optionsButton, findsOneWidget);
    expect(tester.widget<TextButton>(optionsButton), isA<TextButton>());
    expect(
      find.descendant(of: optionsButton, matching: find.text('Options')),
      findsOneWidget,
    );
    expect(find.text('Best weight'), findsNothing);

    await tester.tap(optionsButton);
    await tester.pumpAndSettle();

    expect(find.text('Start date'), findsOneWidget);
    expect(find.text('Stop date'), findsOneWidget);
  });

  testWidgets('StrengthPage edits', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpStrengthPage(tester, harness);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Update all dumbbell shoulder press'), findsOne);
  });

  testWidgets('StrengthPage selects metrics', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpStrengthPage(tester, harness);

    var currentMetric = 'Best weight';
    for (final metric in ['Best reps', 'One rep max', 'Volume']) {
      await tester.tap(find.text(currentMetric));
      await tester.pumpAndSettle();
      await tester.tap(find.text(metric));
      await tester.pumpAndSettle();
      expect(find.text(metric), findsOne);
      currentMetric = metric;
    }
  });
}
