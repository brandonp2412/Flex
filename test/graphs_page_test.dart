import 'package:flex/graph/graph_data.dart';
import 'package:flex/graph/flex_line_chart.dart';
import 'package:drift/drift.dart';
import 'package:flex/app_search.dart';
import 'package:flex/bottom_nav.dart';
import 'package:flex/database/database.dart';
import 'package:flex/database/exercise_catalog.dart';
import 'package:flex/database/body_weight_repository.dart';
import 'package:flex/graph/graph_tile.dart';
import 'package:flex/graph/graphs_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/mock_tab_controller.dart';
import '../integration_test/support/fixtures.dart';
import 'support/test_app.dart';

Future<void> pumpGraphsPage(
  WidgetTester tester,
  FlexTestHarness harness, {
  bool withTabController = false,
  Size? surfaceSize,
}) async {
  final page = GraphsPage(tabController: MockTabController());
  await harness.pump(
    tester,
    withTabController ? DefaultTabController(length: 1, child: page) : page,
    surfaceSize: surfaceSize,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('new exercise appears immediately without a recorded set', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      const SettingsCompanion(
        showGlobalProgress: Value(false),
        peekGraph: Value(true),
      ),
    );
    await pumpGraphsPage(tester, harness, withTabController: true);
    await tester.tap(find.text('Add exercise').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.bySemanticsLabel('Name'), 'New exercise');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('New exercise'), findsOneWidget);
    expect(find.text('No data yet'), findsOneWidget);
    expect(find.byKey(const Key('graphs-peek-preview')), findsNothing);
    await tester.tap(find.text('New exercise'));
    await tester.pumpAndSettle();
    expect(find.text('No data yet'), findsOneWidget);
    expect(tester.takeException(), null);
  });

  testWidgets('unrecorded cardio exercise is listed', (tester) async {
    final harness = await FlexTestHarness.create();
    await createExerciseDefinition(
      harness.database,
      name: 'Fresh run',
      cardio: true,
      displayUnit: 'km',
    );
    await pumpGraphsPage(tester, harness, withTabController: true);
    expect(find.text('Fresh run'), findsOneWidget);
    expect(find.text('No data yet'), findsOneWidget);
    await tester.tap(find.text('Fresh run'));
    await tester.pumpAndSettle();
    expect(find.text('No data yet for Fresh run'), findsOneWidget);
    expect(tester.takeException(), null);
  });

  testWidgets('GraphsPage lists items', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: true),
    );
    await pumpGraphsPage(tester, harness);

    expect(find.text('Search graphs...'), findsOne);
    expect(find.text('Global progress'), findsOne);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SliverPadding &&
            widget.padding.resolve(TextDirection.ltr).bottom == fabListPadding,
      ),
      findsOneWidget,
    );
  });

  testWidgets('GraphsPage shows empty state when global progress is disabled', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: false),
    );

    await pumpGraphsPage(tester, harness);

    expect(find.text('Global progress'), findsNothing);
    expect(find.text('No graphs found'), findsOneWidget);
  });

  testWidgets('GraphsPage keeps global progress instead of the empty state', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: true),
    );

    await pumpGraphsPage(tester, harness);

    expect(find.text('Global progress'), findsOneWidget);
    expect(find.text('No graphs found'), findsNothing);
  });

  testWidgets('GraphsPage taps barbell bench press', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Barbell bench press',
      reps: 10,
      weight: 100,
      created: DateTime.now().toLocal(),
      category: 'Chest',
    );

    await pumpGraphsPage(tester, harness, withTabController: true);
    await tester.tap(find.text('Barbell bench press'));
    await tester.pumpAndSettle();

    expect(find.text('Best weight'), findsOne);
  });

  testWidgets('GraphsPage taps global progress', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: true),
    );
    await pumpGraphsPage(tester, harness, withTabController: true);

    await tester.tap(find.text('Global progress'));
    await tester.pumpAndSettle();

    expect(find.text('Best weight'), findsOne);
  });

  testWidgets('Global progress exposes options inline on desktop', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: true),
    );
    await pumpGraphsPage(
      tester,
      harness,
      withTabController: true,
      surfaceSize: const Size(1200, 800),
    );

    await tester.tap(find.text('Global progress'));
    await tester.pumpAndSettle();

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

  testWidgets('GraphsPage uses a desktop grid for exercise summaries', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: false),
    );
    for (final name in ['Bench', 'Squat', 'Deadlift']) {
      await insertExerciseSetFixture(
        harness.database,
        name,
        reps: 5,
        weight: 100,
        created: DateTime.now().toLocal(),
      );
    }

    await pumpGraphsPage(tester, harness, surfaceSize: const Size(1400, 900));

    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(GraphTile), findsWidgets);
  });

  for (final size in [const Size(390, 800), const Size(1400, 900)]) {
    testWidgets('Graphs preview reserves height only when enabled at $size', (
      WidgetTester tester,
    ) async {
      final harness = await FlexTestHarness.create();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await harness.database.settings.update().write(
        const SettingsCompanion(
          showGlobalProgress: Value(false),
          peekGraph: Value(true),
        ),
      );
      await insertExerciseSetFixture(
        harness.database,
        'Preview press',
        reps: 8,
        weight: 50,
        created: DateTime(2026, 10, 15),
      );
      await pumpGraphsPage(tester, harness, surfaceSize: size);

      const preview = Key('graphs-peek-preview');
      expect(find.byKey(preview), findsNothing);
      await insertExerciseSetFixture(
        harness.database,
        'Preview press',
        reps: 9,
        weight: 55,
        created: DateTime(2026, 10, 15, 12),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(preview), findsNothing);
      await insertExerciseSetFixture(
        harness.database,
        'Preview press',
        reps: 9,
        weight: 60,
        created: DateTime(2026, 10, 16),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(preview), findsOneWidget);
      expect(
        tester.getSize(find.byKey(preview)).height,
        closeTo(size.height * 0.15, 0.1),
      );
      expect(find.byType(GraphTile), findsWidgets);

      await harness.database.settings.update().write(
        const SettingsCompanion(peekGraph: Value(false)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(preview), findsNothing);
      expect(find.byType(GraphTile), findsWidgets);
    });
  }

  for (final size in [const Size(390, 800), const Size(1400, 900)]) {
    testWidgets('Graph rows do not move when preview loads at $size', (
      tester,
    ) async {
      final harness = await FlexTestHarness.create();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await harness.database.settings.update().write(
        const SettingsCompanion(
          showGlobalProgress: Value(false),
          peekGraph: Value(true),
          showImages: Value(false),
        ),
      );
      for (final day in [15, 16]) {
        await insertExerciseSetFixture(
          harness.database,
          'Preview press',
          weight: day.toDouble(),
          created: DateTime(2026, 10, day),
        );
      }
      await harness.pump(
        tester,
        GraphsPage(tabController: MockTabController()),
        surfaceSize: size,
      );
      for (var frame = 0; frame < 20; frame++) {
        if (find.byType(GraphTile).evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byType(GraphTile), findsOneWidget);
      expect(find.byType(FlexLineChart), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('graphs-peek-preview'))).height,
        closeTo(size.height * 0.15, 0.1),
      );
      final before = tester.getRect(find.byType(GraphTile));
      await tester.pumpAndSettle();
      expect(find.byType(FlexLineChart), findsOneWidget);
      expect(tester.getRect(find.byType(GraphTile)), before);
    });
  }

  testWidgets('Desktop preview retains its query across search rebuilds', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await harness.database.settings.update().write(
      const SettingsCompanion(
        showGlobalProgress: Value(false),
        peekGraph: Value(true),
      ),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Bench',
      reps: 5,
      weight: 100,
      created: DateTime(2026, 9, 2),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Squat',
      reps: 5,
      weight: 120,
      created: DateTime(2026, 9, 1),
    );
    for (final name in ['Bench', 'Squat']) {
      await insertExerciseSetFixture(
        harness.database,
        name,
        reps: 5,
        weight: 90,
        created: DateTime(2026, 8, 31),
      );
    }
    await pumpGraphsPage(tester, harness, surfaceSize: const Size(1400, 900));

    Stream<List<GraphData>> peekStream() => tester
        .widget<StreamBuilder<List<GraphData>>>(
          find.byType(StreamBuilder<List<GraphData>>),
        )
        .stream!;

    final initial = peekStream();
    await tester.enterText(find.byType(TextField).first, 'Ben');
    await tester.pumpAndSettle();
    expect(identical(initial, peekStream()), isTrue);

    await tester.enterText(find.byType(TextField).first, 'Squat');
    await tester.pumpAndSettle();
    expect(identical(initial, peekStream()), isFalse);

    await tester.enterText(find.byType(TextField).first, 'Bench');
    await tester.pumpAndSettle();
    final benchBeforeUpdate = peekStream();
    await insertExerciseSetFixture(
      harness.database,
      'Bench',
      reps: 6,
      weight: 105,
      created: DateTime(2026, 9, 3),
    );
    await tester.pumpAndSettle();
    expect(identical(benchBeforeUpdate, peekStream()), isTrue);
    final preview = find.descendant(
      of: find.byKey(const Key('graphs-peek-preview')),
      matching: find.byType(FlexLineChart),
    );
    expect(tester.widget<FlexLineChart>(preview).points.last.y, 105);
  });

  testWidgets('GraphsPage settings', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpGraphsPage(tester, harness);

    await tester.tap(find.byTooltip('Show menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOne);
  });

  testWidgets('GraphsPage selects', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Barbell bent-over row',
      reps: 8,
      weight: 80,
      created: DateTime.now().toLocal(),
      category: 'Back',
    );

    await pumpGraphsPage(tester, harness);
    await tester.longPress(find.text('Barbell bent-over row'));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOne);
  });

  testWidgets('GraphsPage deletes', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Back extension',
      reps: 12,
      weight: 50,
      created: DateTime.now().toLocal(),
      category: 'Back',
    );

    await pumpGraphsPage(tester, harness);
    await tester.longPress(find.text('Back extension'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm delete'), findsOne);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Back extension'), findsNothing);
  });

  testWidgets('GraphsPage delete also removes plan exercises', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Zz unique test exercise',
      reps: 12,
      weight: 30,
      created: DateTime.now().toLocal().add(const Duration(seconds: 5)),
      category: 'Chest',
    );

    final planId = await harness.database.plans.insertOne(planFixture());
    final planExercise = await insertPlanExerciseFixture(
      harness.database,
      planId: planId,
      exercise: 'Zz unique test exercise',
    );

    await pumpGraphsPage(tester, harness);
    await tester.longPress(find.text('Zz unique test exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    final planExercises =
        await (harness.database.planExercises.select()
              ..where((pe) => pe.id.equals(planExercise.id)))
            .get();
    expect(planExercises, isEmpty);
  });

  testWidgets('multi-selection offers Merge and can choose a new name', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Machine row',
      reps: 10,
      weight: 50,
      created: DateTime.now().toLocal(),
      category: 'Back',
    );
    await insertExerciseSetFixture(
      harness.database,
      'Cable row',
      reps: 9,
      weight: 55,
      created: DateTime.now().toLocal().subtract(const Duration(days: 1)),
      category: 'Back',
    );

    await pumpGraphsPage(tester, harness);
    await tester.longPress(find.text('Machine row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cable row'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text('Merge'), findsOneWidget);
    expect(find.text('Select all'), findsNothing);
    await tester.tap(find.text('Merge'));
    await tester.pumpAndSettle();

    expect(find.text('Merge graphs'), findsOneWidget);
    expect(
      find.textContaining('No completed sets are deleted'),
      findsOneWidget,
    );
    final slider = tester.widget<Slider>(
      find.byKey(const Key('merge-name-slider')),
    );
    slider.onChanged!(2);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('merge-custom-name')),
      'Seated row',
    );
    await tester.tap(find.byKey(const Key('confirm-merge-graphs')));
    await tester.pumpAndSettle();

    expect(find.text('Seated row'), findsOneWidget);
    expect(find.text('Machine row'), findsNothing);
    expect(find.text('Cable row'), findsNothing);
    expect(await harness.database.exerciseSets.select().get(), hasLength(2));
    final exercises = await harness.database.exercises.select().get();
    expect(exercises.where((row) => row.name == 'Seated row'), hasLength(1));
    expect(
      exercises.where(
        (row) => row.name == 'Machine row' || row.name == 'Cable row',
      ),
      isEmpty,
    );
  });

  testWidgets('desktop multi-selection replaces Select all with Merge', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      const SettingsCompanion(
        showGlobalProgress: Value(false),
        peekGraph: Value(false),
      ),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Lat pull',
      reps: 8,
      weight: 60,
      created: DateTime.now().toLocal(),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Lat pulldown',
      reps: 9,
      weight: 55,
      created: DateTime.now().toLocal().subtract(const Duration(days: 1)),
    );

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await pumpGraphsPage(tester, harness, surfaceSize: const Size(1400, 900));
    final graphTiles = tester
        .widgetList<GraphTile>(find.byType(GraphTile))
        .toList();
    expect(graphTiles, hasLength(2));
    await graphTiles.first.onSelect(graphTiles.first.exerciseSet.selectionKey);
    await tester.pumpAndSettle();
    await graphTiles.last.onSelect(graphTiles.last.exerciseSet.selectionKey);
    await tester.pumpAndSettle();

    expect(
      tester.widget<AppSearch>(find.byType(AppSearch)).controller.length,
      2,
    );
    expect(find.byKey(const Key('desktop-merge-graphs')), findsOneWidget);
    expect(find.byKey(const Key('desktop-select-all')), findsNothing);
  });
  testWidgets('select all counts body-weight records before confirmation', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showGlobalProgress: false),
    );
    await recordBodyWeight(harness.database, timestamp: testNow, weightKg: 80);
    await pumpGraphsPage(tester, harness);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();

    expect(find.textContaining('1 record'), findsOneWidget);
    expect(find.textContaining('0 records'), findsNothing);
  });
}
