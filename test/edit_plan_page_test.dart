import 'package:drift/drift.dart';
import 'package:flex/database/database.dart';
import 'package:flex/plan/edit_plan_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/fixtures.dart';
import 'support/test_app.dart';

Future<void> scrollTo(WidgetTester tester, FinderBase<Element> finder) {
  return tester.scrollUntilVisible(
    finder,
    400,
    scrollable: find.byType(Scrollable).first,
  );
}

void main() {
  testWidgets('Add exercise icon aligns with exercise settings icons', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await ensureExerciseFixture(harness.database, 'Alignment bench press');
    await harness.pump(
      tester,
      const EditPlanPage(plan: PlansCompanion(days: Value(''))),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar), 'Alignment bench press');
    await tester.pumpAndSettle();

    final addX = tester.getCenter(find.byIcon(Icons.add_rounded).first).dx;
    final settingsX = tester.getCenter(find.byIcon(Icons.settings).first).dx;
    expect(addX, moreOrLessEquals(settingsX));
  });

  testWidgets('EditPlanPage creates a plan using existing exercises', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    final bench = await ensureExerciseFixture(
      database,
      'Regression bench press',
    );

    await harness.pump(
      tester,
      const EditPlanPage(plan: PlansCompanion(days: Value(''))),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar), 'Regression bench press');
    await tester.pumpAndSettle();

    expect(find.text('Regression bench press'), findsNWidgets(2));
    expect(find.text('No exercises found'), findsNothing);

    await tester.tap(find.text('Mon'));
    await scrollTo(tester, find.text('Regression bench press').last);
    await tester.tap(find.text('Regression bench press').last);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final plan = await database.plans.select().getSingle();
    expect(plan.days, 'Monday');
    final selected = await database.planExercises.select().getSingle();
    expect(selected.planId, plan.id);
    expect(selected.exerciseId, bench.id);
    expect(selected.enabled, isTrue);
  });

  testWidgets('EditPlanPage updates', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final plan = planFixture(
      id: 1,
      days: 'Monday,Tuesday,Wednesday',
      title: 'Test title',
      sequence: 1,
    );

    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    await database.plans.insertOne(plan);
    for (final exercise in const [
      'Arnold press',
      'Back extension',
      'Barbell bench press',
    ]) {
      await insertPlanExerciseFixture(database, planId: 1, exercise: exercise);
    }

    await harness.pump(tester, EditPlanPage(plan: plan));

    expect(find.text('Test title'), findsOne);
    expect(find.text('Mon'), findsOne);
    expect(find.text('Tue'), findsOne);
    expect(find.text('Wed'), findsOne);
    expect(find.text('Save'), findsOne);

    await tester.tap(find.text('Mon'));
    await tester.tap(find.text('Thu'));
    await scrollTo(tester, find.text('Arnold press'));
    await tester.tap(find.text('Arnold press'));
    await tester.tap(find.text('Barbell biceps curl'));

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Title'), findsNothing);
  });

  testWidgets('EditPlanPage preserves active workout progress', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final plan = planFixture(
      id: 1,
      days: 'Monday',
      title: 'In progress',
      sequence: 1,
    );

    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    await database.plans.insertOne(plan);
    final planExercise = await insertPlanExerciseFixture(
      database,
      planId: 1,
      exercise: 'Arnold press',
    );
    final workout = await database.workouts.insertReturning(
      WorkoutsCompanion.insert(
        planId: const Value(1),
        startedAt: DateTime(2026, 10, 5, 8),
      ),
    );
    await database.exerciseSets.insertOne(
      ExerciseSetsCompanion.insert(
        exerciseId: planExercise.exerciseId,
        workoutId: Value(workout.id),
        timestamp: DateTime(2026, 10, 5, 8, 30),
        reps: const Value(8),
        loadKg: const Value(20),
      ),
    );

    await harness.pump(tester, EditPlanPage(plan: plan));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final preservedWorkout =
        await (database.workouts.select()
              ..where((row) => row.id.equals(workout.id)))
            .getSingle();
    expect(preservedWorkout.planId, 1);

    final preservedSet = await database.exerciseSets.select().getSingle();
    expect(preservedSet.workoutId, workout.id);

    final preservedPlanExercise =
        await (database.planExercises.select()
              ..where((row) => row.exerciseId.equals(planExercise.exerciseId)))
            .getSingle();
    expect(preservedPlanExercise.id, planExercise.id);
  });

  testWidgets('EditPlanPage searches', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final plan = planFixture(
      id: 1,
      days: 'Monday,Tuesday,Wednesday',
      title: 'Test title',
      sequence: 1,
    );

    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    await database.plans.insertOne(plan);
    for (final exercise in const [
      'Arnold press',
      'Back extension',
      'Barbell bench press',
    ]) {
      await insertPlanExerciseFixture(database, planId: 1, exercise: exercise);
    }

    await harness.pump(tester, EditPlanPage(plan: plan));

    await scrollTo(tester, find.text('Arnold press'));
    await tester.enterText(find.byType(SearchBar), 'Back extension');
    await tester.pumpAndSettle();

    expect(find.text('Back extension'), findsNWidgets(2));
    expect(find.text('Arnold press'), findsNothing);
  });

  testWidgets('EditPlanPage confirms before discarding changes', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final plan = planFixture(
      id: 1,
      days: 'Monday',
      title: 'Test title',
      sequence: 1,
    );
    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    await database.plans.insertOne(plan);
    await insertPlanExerciseFixture(
      database,
      planId: 1,
      exercise: 'Arnold press',
    );

    await harness.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => EditPlanPage(plan: plan))),
            child: const Text('Open editor'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Changed title');
    await tester.pump();
    expect(find.text('Changed title'), findsOneWidget);
    await Navigator.of(tester.element(find.byType(EditPlanPage))).maybePop();
    await tester.pumpAndSettle();

    expect(find.text('Unsaved changes'), findsOneWidget);
    expect(find.text('Discard your unsaved changes?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Changed title'), findsOneWidget);

    await Navigator.of(tester.element(find.byType(EditPlanPage))).maybePop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Open editor'), findsOneWidget);
  });

  testWidgets('EditPlanPage reorders exercises with a long press', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final plan = planFixture(
      id: 1,
      days: 'Thursday',
      title: 'Order',
      sequence: 1,
    );

    await database.planExercises.deleteAll();
    await database.plans.deleteAll();
    await database.plans.insertOne(plan);
    for (final exercise in const [
      'Arnold press',
      'Back extension',
      'Barbell bench press',
    ]) {
      await insertPlanExerciseFixture(database, planId: 1, exercise: exercise);
    }

    await harness.pump(tester, EditPlanPage(plan: plan));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Barbell bench press'));

    final start = tester.getCenter(find.text('Arnold press'));
    final end = tester.getCenter(find.text('Barbell bench press'));
    final gesture = await tester.startGesture(start);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await gesture.moveBy(Offset(0, end.dy - start.dy + 10));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final query =
        database.select(database.planExercises).join([
            innerJoin(
              database.exercises,
              database.exercises.id.equalsExp(
                database.planExercises.exerciseId,
              ),
            ),
          ])
          ..where(database.planExercises.enabled.equals(true))
          ..orderBy([OrderingTerm.asc(database.planExercises.sequence)]);
    final names = (await query.get())
        .map((row) => row.readTable(database.exercises).name)
        .toList();
    expect(names, ['Back extension', 'Barbell bench press', 'Arnold press']);
  });
}
