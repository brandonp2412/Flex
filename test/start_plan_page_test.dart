import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flex/bottom_nav.dart';
import 'package:flex/constants.dart';
import 'package:flex/custom_set_indicator.dart';
import 'package:flex/database/exercise_set_repository.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:flex/l10n/locale_preferences.dart';
import 'package:flex/plan/set_chip.dart';
import 'package:flex/plan/start_plan_page.dart';
import 'package:flex/plan/start_list.dart';
import 'package:flex/plan/workout_sessions.dart';
import 'package:flex/sets/edit_set_page.dart';
import 'package:flex/sets/workout_number_field.dart';
import 'package:flex/timer/timer_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/fixtures.dart';
import 'support/test_app.dart';

Finder textFieldWithLabel(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is WorkoutNumberField && widget.decoration.labelText == label,
  ),
  matching: find.byType(EditableText),
);

Finder editableWithSemanticsLabel(String label) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byType(EditableText),
);

class RecordingTimerState extends TimerState {
  String? lastTitle;

  @override
  Future<void> startTimer(
    String title,
    Duration rest,
    String alarmSound,
    bool vibrate,
    bool enableSound, [
    String target = 'timer',
    bool keepRinging = false,
  ]) async {
    lastTitle = title;
  }
}

void main() {
  testWidgets('planned workout always shows encouragement for a rep record', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Preacher curl',
    );
    await insertExerciseSetFixture(
      database,
      'Preacher curl',
      reps: 3,
      weight: 35,
      created: DateTime(2025, 1, 1),
    );
    await insertExerciseSetFixture(
      database,
      'Preacher curl',
      reps: 5,
      weight: 30,
      created: DateTime(2025, 1, 2),
    );
    await database.settings.update().write(
      const SettingsCompanion(
        notifications: Value(true),
        notificationPermissionRequested: Value(true),
        explainedPermissions: Value(true),
        restTimers: Value(false),
      ),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(390, 844),
    );
    await tester.pumpAndSettle();
    tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text =
        '6';
    tester
            .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
            .controller
            .text =
        '30';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    final context = tester.element(find.byType(StartPlanPage));
    final messages = positiveReinforcementMessages(
      AppLocalizations.of(context),
    );
    expect(
      messages.any((message) => find.text(message).evaluate().isNotEmpty),
      isTrue,
    );
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(
      (await database.settings.select().getSingle()).notifications,
      isFalse,
    );
    tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text =
        '7';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(
      (await ExerciseSetQuery(
        database,
        exerciseName: 'Preacher curl',
      ).get()).first.reps,
      7,
    );
  });

  testWidgets('planned workout suppresses repeats after reopening', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Preacher curl',
    );
    await insertExerciseSetFixture(
      database,
      'Preacher curl',
      reps: 3,
      weight: 35,
      created: DateTime(2025, 1, 1),
    );
    await insertExerciseSetFixture(
      database,
      'Preacher curl',
      reps: 5,
      weight: 30,
      created: DateTime(2025, 1, 2),
    );
    await database.settings.update().write(
      const SettingsCompanion(
        notifications: Value(true),
        notificationPermissionRequested: Value(true),
        explainedPermissions: Value(true),
        restTimers: Value(false),
      ),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(390, 844),
    );
    await tester.pumpAndSettle();
    tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text =
        '6';
    tester
            .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
            .controller
            .text =
        '30';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    final context = tester.element(find.byType(StartPlanPage));
    final messages = positiveReinforcementMessages(
      AppLocalizations.of(context),
    );
    expect(
      messages.any((message) => find.text(message).evaluate().isNotEmpty),
      isTrue,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await harness.pump(tester, const Scaffold());
    await tester.pumpAndSettle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();
    expect(
      (await database.settings.select().getSingle()).notifications,
      isTrue,
    );
    tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text =
        '7';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(
      (await ExerciseSetQuery(
        database,
        exerciseName: 'Preacher curl',
      ).get()).first.reps,
      7,
    );
  });

  testWidgets(
    'exercise selection applies saved values without zeroing fields',
    (WidgetTester tester) async {
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final planId = await database.plans.insertOne(planFixture());
      for (final name in ['Bench press', 'Squat', 'New exercise']) {
        await insertPlanExerciseFixture(
          database,
          planId: planId,
          exercise: name,
        );
      }
      final squat = await ensureExerciseFixture(database, 'Squat');
      await insertExerciseSet(
        database,
        exerciseSet: exerciseSetFixture(
          'Squat',
          planId: planId,
          reps: 8,
          weight: 80,
        ),
        exerciseId: squat.id,
      );
      final plan =
          await (database.plans.select()..where((row) => row.id.equals(planId)))
              .getSingle();
      await harness.pump(tester, StartPlanPage(plan: plan));
      await tester.pumpAndSettle();
      final controller = tester
          .widget<EditableText>(textFieldWithLabel('Reps'))
          .controller;
      controller.text = '5';
      final values = <String>[];
      void record() => values.add(controller.text);
      controller.addListener(record);
      var list = tester.widget<StartList>(find.byType(StartList));
      await tester.runAsync(
        () => list.onSelect(
          list.exercises.indexWhere((entry) => entry.exercise.name == 'Squat'),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.text, '8');
      expect(values, isNot(contains('0')));
      list = tester.widget<StartList>(find.byType(StartList));
      await tester.runAsync(
        () => list.onSelect(
          list.exercises.indexWhere(
            (entry) => entry.exercise.name == 'New exercise',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.text, '0');
      controller.removeListener(record);
    },
  );

  testWidgets('selected pounds stay pounds after saving a strength set', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
      unit: 'kg',
    );
    await insertExerciseSetFixture(
      database,
      'Bench press',
      reps: 5,
      weight: 100,
    );
    await database.settings.update().write(
      const SettingsCompanion(
        strengthUnit: Value('lb'),
        explainedPermissions: Value(true),
        notificationPermissionRequested: Value(true),
        notifications: Value(false),
        restTimers: Value(false),
      ),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    final weight = textFieldWithLabel('Weight (lb)');
    expect(weight, findsOneWidget);
    expect(
      double.parse(tester.widget<EditableText>(weight).controller.text),
      closeTo(220.46, 0.01),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      double.parse(tester.widget<EditableText>(weight).controller.text),
      closeTo(220.46, 0.01),
    );
    final sets = await ExerciseSetQuery(database, cardio: false).get();
    expect(sets.first.unit, 'lb');
    expect(sets.first.weight, closeTo(220.46, 0.01));
  });

  testWidgets('StartPlanPage shows its page chrome on the first frame', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(
      planFixture(title: 'Immediate plan'),
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await harness.pump(tester, StartPlanPage(plan: plan));

    expect(find.text('Immediate plan'), findsOneWidget);
    expect(find.byType(AppBar), findsOneWidget);
  });

  testWidgets('cached plan exercises render on the first frame', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(
      planFixture(title: 'Cached plan'),
    );
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Instant bench press',
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();
    final planExercise =
        await (database.planExercises.select()
              ..where((entry) => entry.planId.equals(id))
              ..limit(1))
            .getSingle();
    final exercise =
        await (database.exercises.select()
              ..where((entry) => entry.id.equals(planExercise.exerciseId))
              ..limit(1))
            .getSingle();
    final exercises = [
      PlanExerciseEntry(planExercise: planExercise, exercise: exercise),
    ];

    await harness.pump(
      tester,
      StartPlanPage(plan: plan, initial: exercises),
      surfaceSize: const Size(1200, 800),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Instant bench press'), findsWidgets);
    expect(find.text('Cached plan'), findsOneWidget);
    expect(
      tester
          .widget<Scaffold>(find.byType(Scaffold))
          .floatingActionButtonAnimator,
      FloatingActionButtonAnimator.noAnimation,
    );
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
  });

  testWidgets('desktop plan opens with populated fields and previews', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final id = await database.plans.insertOne(planFixture(title: 'Monday'));
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Leg press',
    );
    await insertExerciseSetFixture(
      database,
      'Leg press',
      reps: 10,
      weight: 60,
      created: DateTime.now().subtract(const Duration(days: 1)),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(id)))
            .getSingle();
    await database.settings.update().write(
      const SettingsCompanion(planTrailing: Value('PlanTrailing.ratio')),
    );
    final initial = (await getAllPlanExerciseEntries(
      database,
    )).where((entry) => entry.planExercise.planId == id).toList();
    await harness.pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              openStartPlan(Navigator.of(context), plan, initial: initial),
          child: const Text('Open Monday'),
        ),
      ),
      surfaceSize: const Size(1400, 800),
    );
    await tester.tap(find.text('Open Monday'));
    for (
      var i = 0;
      i < 50 && find.byType(StartPlanPage).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(find.byType(StartPlanPage), findsOneWidget);
    expect(
      tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
      '10',
    );
    expect(
      tester
          .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
          .controller
          .text,
      '60',
    );
    expect(find.byKey(const Key('previous-set-scroll')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(StartList),
        matching: find.byType(ShrinkWrappingViewport),
      ),
      findsNothing,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('resizing preserves draft workout fields', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    final reps = textFieldWithLabel('Reps');
    final weight = textFieldWithLabel('Weight (kg)');
    await tester.enterText(reps, '7');
    await tester.enterText(weight, '42');
    await tester.pumpAndSettle();

    for (final wide in [true, false]) {
      tester.view.physicalSize = Size(wide ? 1400 : 800, 800);
      await tester.pumpAndSettle();

      expect(tester.widget<EditableText>(reps).controller.text, '7');
      expect(tester.widget<EditableText>(weight).controller.text, '42');
      expect(
        find.byKey(const Key('desktop-editor-save')),
        wide ? findsOneWidget : findsNothing,
      );
    }
  });

  for (final trailing in ['reorder', 'none']) {
    testWidgets('single desktop exercise has no outer spacing ($trailing)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1400, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final id = await database.plans.insertOne(planFixture());
      await insertPlanExerciseFixture(
        database,
        planId: id,
        exercise: 'Stairmaster',
        cardio: true,
      );
      await database.settings.update().write(
        SettingsCompanion(planTrailing: Value(trailing)),
      );
      final plan =
          await (database.plans.select()..where((row) => row.id.equals(id)))
              .getSingle();
      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        surfaceSize: const Size(1400, 800),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StartList), findsOneWidget);
      expect(find.byKey(const Key('Stairmaster')), findsOneWidget);
      final card = find
          .descendant(
            of: find.byKey(const Key('Stairmaster')),
            matching: find.byType(Material),
          )
          .first;
      expect(tester.getRect(card), tester.getRect(find.byType(StartList)));
    });
  }

  for (final trailing in ['reorder', 'none']) {
    testWidgets('desktop exercise list has no outer spacing ($trailing)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1400, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final id = await database.plans.insertOne(planFixture());
      for (final (index, exercise) in [
        'Bench press',
        'Squat',
        'Rows',
      ].indexed) {
        await insertPlanExerciseFixture(
          database,
          planId: id,
          exercise: exercise,
          sequence: index,
        );
      }
      await database.settings.update().write(
        SettingsCompanion(planTrailing: Value(trailing)),
      );
      final plan =
          await (database.plans.select()..where((row) => row.id.equals(id)))
              .getSingle();
      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        surfaceSize: const Size(1400, 800),
      );
      await tester.pumpAndSettle();

      Rect card(String name) => tester.getRect(
        find
            .descendant(
              of: find.byKey(Key(name)),
              matching: find.byType(Material),
            )
            .first,
      );
      final list = tester.getRect(find.byType(StartList));
      expect(card('Bench press').top, list.top);
      expect(card('Rows').bottom, list.bottom);
      expect(card('Squat').top - card('Bench press').bottom, 8);
      expect(card('Rows').top - card('Squat').bottom, 8);
    });
  }

  for (final cardio in [false, true]) {
    testWidgets(
      'desktop set preview stays in place after save and undo ($cardio)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1400, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final harness = await FlexTestHarness.create();
        final database = harness.database;
        final exercise = cardio ? 'Recumbent bike' : 'Bench press';
        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        await insertExerciseSetFixture(
          database,
          exercise,
          cardio: cardio,
          created: yesterday,
          reps: 8,
          weight: 90,
        );
        final id = await database.plans.insertOne(planFixture());
        await insertPlanExerciseFixture(
          database,
          planId: id,
          exercise: exercise,
          cardio: cardio,
        );
        await database.settings.update().write(
          testSettings(
            explainedPermissions: true,
            notificationPermissionRequested: true,
          ),
        );
        final plan =
            await (database.plans.select()..where((row) => row.id.equals(id)))
                .getSingle();
        await harness.pump(
          tester,
          StartPlanPage(plan: plan),
          surfaceSize: const Size(1400, 800),
        );
        await tester.pumpAndSettle();

        Rect previewRect(String key) => tester.getRect(
          find
              .descendant(of: find.byKey(Key(key)), matching: find.byType(Card))
              .first,
        );
        final before = previewRect('previous-set-scroll');
        await tester.tap(find.byKey(const Key('desktop-editor-save')));
        await tester.pumpAndSettle();
        final after = previewRect('session-set-scroll');
        expect(after.top, before.top);
        expect(after.bottom, before.bottom);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        final undone = previewRect('previous-set-scroll');
        expect(undone.top, before.top);
        expect(undone.bottom, before.bottom);
      },
    );
  }

  testWidgets('desktop StartPlan hydrates previous sets without a spinner', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await insertExerciseSetFixture(
      database,
      'Bench press',
      created: DateTime(yesterday.year, yesterday.month, yesterday.day, 9),
      reps: 8,
      weight: 90,
    );
    final id = await database.plans.insertOne(planFixture(title: 'Push day'));
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(id)))
            .getSingle();

    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(1200, 800),
    );

    await tester.pumpAndSettle();
    expect(find.text('8 × 90 kg'), findsOneWidget);
    expect(find.byKey(const Key('previous-set-scroll')), findsOneWidget);
    expect(
      tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
      '8',
    );
    expect(
      tester
          .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
          .controller
          .text,
      '90',
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('opening a plan navigates before workout data is loaded', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final id = await database.plans.insertOne(planFixture(title: 'Ready plan'));
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(id)))
            .getSingle();
    await harness.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => openStartPlan(Navigator.of(context), plan),
            child: const Text('Open ready plan'),
          ),
        ),
      ),
      surfaceSize: const Size(1200, 800),
    );

    await tester.runAsync(() async {
      final navigator = Navigator.of(
        tester.element(find.text('Open ready plan')),
      );
      final stopwatch = Stopwatch()..start();
      await tester.tap(find.text('Open ready plan'));
      stopwatch.stop();
      print('START_PLAN_OPEN_NAV_US=${stopwatch.elapsedMicroseconds}');
      expect(navigator.canPop(), isTrue);
    });
    await tester.pumpAndSettle();
    expect(find.byType(StartPlanPage), findsOneWidget);
    expect(find.text('Ready plan'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('strength reps remain unchanged when the app resumes', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final id = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Bench press',
    );
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(id)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    final reps = textFieldWithLabel('Reps');
    await tester.enterText(reps, '5');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.enterText(reps, '37');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(reps).controller.text, '37');
  });

  for (final enabled in [false, true]) {
    testWidgets('cardio duration estimation on resume, enabled=$enabled', (
      WidgetTester tester,
    ) async {
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final id = await database.plans.insertOne(planFixture());
      await insertPlanExerciseFixture(
        database,
        planId: id,
        exercise: 'Sled push',
        cardio: true,
      );
      await database.settings.update().write(
        SettingsCompanion(
          durationEstimation: Value(enabled),
          explainedPermissions: const Value(true),
          notificationPermissionRequested: const Value(true),
        ),
      );
      final plan =
          await (database.plans.select()..where((row) => row.id.equals(id)))
              .getSingle();
      await harness.pump(tester, StartPlanPage(plan: plan));
      await tester.pumpAndSettle();

      final minutes = editableWithSemanticsLabel('Minutes');
      final seconds = editableWithSemanticsLabel('Seconds');
      await tester.enterText(minutes, '1');
      await tester.enterText(seconds, '20');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.enterText(minutes, '99');
      await tester.enterText(seconds, '45');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(
        tester.widget<EditableText>(minutes).controller.text,
        enabled ? '0' : '99',
      );
      expect(
        tester.widget<EditableText>(seconds).controller.text,
        enabled ? '0' : '45',
      );
    });
  }

  testWidgets('StartPlanPage with no exercises does not crash on save', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    await database.settings.update().write(
      testSettings(explainedPermissions: true),
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    expect(find.text('Save'), findsNothing);
  });

  testWidgets('StartPlanPage renders', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    await insertExerciseSetFixture(
      database,
      'Bench press',
      reps: 2,
      weight: 90,
      category: 'Chest',
    );
    await insertExerciseSetFixture(
      database,
      'Barbell row',
      reps: 5,
      weight: 60,
      category: 'Shoulders',
    );
    await insertExerciseSetFixture(
      database,
      'Squat',
      reps: 7,
      weight: 100,
      category: 'Legs',
    );

    final id = await database.plans.insertOne(
      planFixture(days: 'Monday,Tuesday,Wednesday'),
    );
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Bench press',
      sequence: 0,
    );
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Barbell row',
      sequence: 1,
    );
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Squat',
      sequence: 2,
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(800, 1200),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Bench press'), findsOne);
    expect(find.textContaining('Barbell row'), findsOne);
    expect(find.textContaining('Squat'), findsOne);

    final floatingRow = find.byKey(const Key('start-plan-floating-row'));
    expect(floatingRow, findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.floatingActionButton, isNotNull);
    expect(scaffold.bottomNavigationBar, isNull);
    final dockLocation = scaffold.floatingActionButtonLocation;
    expect(dockLocation, isNot(FloatingActionButtonLocation.centerFloat));
    expect(
      (tester.widget<Padding>(floatingRow).padding as EdgeInsets).bottom,
      0,
    );
    expect(
      tester.getRect(find.byType(Scaffold).first).bottom -
          bottomNavHeight -
          tester.getBottomRight(find.byType(FloatingActionButton)).dy,
      closeTo(16, 1),
    );

    final preview = find.byKey(const Key('start-plan-set-preview'));
    expect(
      tester.getTopLeft(find.byType(FloatingActionButton)).dx -
          tester.getTopRight(preview).dx,
      closeTo(8, 1),
    );
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 40 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    expect(
      (tester.widget<Padding>(floatingRow).padding as EdgeInsets).bottom,
      0,
    );
    expect(
      tester.getRect(find.byType(Scaffold).first).bottom -
          bottomNavHeight -
          tester.getBottomRight(find.byType(FloatingActionButton)).dy,
      closeTo(16, 1),
      reason: 'Before the keyboard rises past the nav dock, Save must stay put',
    );
    expect(
      tester
          .widget<Scaffold>(find.byType(Scaffold))
          .floatingActionButtonLocation,
      dockLocation,
    );
    expect(
      tester.getCenter(preview).dy,
      closeTo(tester.getCenter(find.byType(FloatingActionButton)).dy, 1),
    );
    expect(
      tester.getTopLeft(find.byType(FloatingActionButton)).dx -
          tester.getTopRight(preview).dx,
      closeTo(0, 1),
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      (tester.widget<Padding>(floatingRow).padding as EdgeInsets).bottom,
      0,
    );
    expect(
      tester.getRect(find.byType(Scaffold).first).bottom -
          100 -
          tester.getBottomRight(find.byType(FloatingActionButton)).dy,
      closeTo(16, 1),
      reason: 'FAB should stay 16dp above the keyboard when it fully opens',
    );
  });

  testWidgets('keyboard dock accounts for Android gesture-navigation inset', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((p) => p.id.equals(planId)))
            .getSingle();

    final pixelRatio = tester.view.devicePixelRatio;
    tester.view.viewPadding = FakeViewPadding(bottom: 24 * pixelRatio);
    tester.view.viewInsets = FakeViewPadding(bottom: 300 * pixelRatio);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetViewInsets);

    // The real app's root Scaffold has SafeArea(maintainBottomViewPadding:
    // true). With gesture navigation this reduces the route's height while
    // the IME inset still measures from the bottom of the full window.
    await harness.pump(
      tester,
      SafeArea(
        maintainBottomViewPadding: true,
        child: StartPlanPage(plan: plan),
      ),
      surfaceSize: const Size(412, 892),
    );
    await tester.pumpAndSettle();

    final scaffoldBottom = tester.getRect(find.byType(Scaffold).first).bottom;
    final saveBottom = tester.getRect(find.byType(FloatingActionButton)).bottom;
    final keyboardTop = scaffoldBottom + 24 - 300;
    expect(
      keyboardTop - saveBottom,
      closeTo(16, 1),
      reason: 'Real Android keyboard must be 16dp below Save, not 40dp',
    );
  });

  testWidgets('keyboard transitions never move Save through the bottom dock', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((p) => p.id.equals(planId)))
            .getSingle();
    final pixelRatio = tester.view.devicePixelRatio;
    tester.view.viewPadding = FakeViewPadding(bottom: 24 * pixelRatio);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetViewInsets);

    await harness.pump(
      tester,
      SafeArea(
        maintainBottomViewPadding: true,
        child: StartPlanPage(plan: plan),
      ),
      surfaceSize: const Size(412, 892),
    );
    await tester.pumpAndSettle();

    double? lastSaveBottom;
    int? lastInset;
    // Sample an opening AND closing keyboard animation, not just endpoints.
    for (final inset in [
      0,
      20,
      40,
      60,
      80,
      100,
      120,
      140,
      180,
      220,
      300,
      220,
      180,
      140,
      120,
      100,
      80,
      60,
      40,
      20,
      0,
    ]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset * pixelRatio);
      await tester.pumpAndSettle();
      final scaffold = find.byType(Scaffold).first;
      final scaffoldBottom = tester.getRect(scaffold).bottom;
      final saveBottom = tester
          .getRect(find.byType(FloatingActionButton))
          .bottom;
      final previewCenter = tester
          .getCenter(find.byKey(const Key('start-plan-set-preview')))
          .dy;
      final saveCenter = tester.getCenter(find.byType(FloatingActionButton)).dy;
      final keyboardTop = scaffoldBottom + 24 - inset;
      final navTop = scaffoldBottom - 24 - bottomNavHeight;
      final expectedBottom = (keyboardTop < navTop ? keyboardTop : navTop) - 16;
      expect(
        saveBottom,
        closeTo(expectedBottom, 1),
        reason: 'IME inset $inset: Save must stay above keyboard AND dock',
      );
      expect(
        previewCenter,
        closeTo(saveCenter, 1),
        reason: 'IME inset $inset: the preview must follow Save',
      );
      if (lastSaveBottom != null) {
        expect(
          (saveBottom - lastSaveBottom).abs(),
          lessThanOrEqualTo((inset - lastInset!).abs() + 1),
          reason: 'IME inset $inset: FAB jumped faster than keyboard moved',
        );
      }
      lastSaveBottom = saveBottom;
      lastInset = inset;
    }
  });

  testWidgets(
    'StartPlanPage replaces history previews as current sets are saved',
    (WidgetTester tester) async {
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      await insertExerciseSetFixture(
        database,
        'Bench press',
        created: DateTime(yesterday.year, yesterday.month, yesterday.day, 9),
        reps: 8,
        weight: 90,
      );
      await insertExerciseSetFixture(
        database,
        'Bench press',
        created: DateTime(yesterday.year, yesterday.month, yesterday.day, 9, 5),
        reps: 6,
        weight: 95,
      );
      await insertExerciseSetFixture(
        database,
        'Cable fly',
        created: DateTime(yesterday.year, yesterday.month, yesterday.day, 10),
        reps: 12,
        weight: 30,
      );

      final id = await database.plans.insertOne(planFixture(title: 'Push day'));
      await insertPlanExerciseFixture(
        database,
        planId: id,
        exercise: 'Bench press',
        sequence: 0,
      );
      await insertPlanExerciseFixture(
        database,
        planId: id,
        exercise: 'Cable fly',
        sequence: 1,
      );
      final plan =
          await (database.plans.select()..where((plan) => plan.id.equals(id)))
              .getSingle();

      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        surfaceSize: const Size(430, 900),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('previous-performance-0')), findsNothing);
      expect(find.byKey(const Key('previous-set-scroll')), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsNWidgets(2));
      final previousCard = tester.widget<Card>(
        find.ancestor(of: find.text('8 × 90 kg'), matching: find.byType(Card)),
      );
      expect(previousCard.color, isNull);
      await tester.tap(find.text('6 × 95 kg'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
        '6',
      );
      expect(
        tester
            .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
            .controller
            .text,
        '95',
      );
      expect(find.byKey(const Key('previous-set-scroll')), findsOneWidget);
      final saveFab = tester.getRect(find.byType(FloatingActionButton));
      final previews = tester.getRect(
        find.byKey(const Key('start-plan-set-preview')),
      );
      expect(saveFab.right, closeTo(414, 1));
      expect(saveFab.bottom, closeTo(900 - 16 - bottomNavHeight, 1));
      expect(previews.left, closeTo(16, 1));
      expect(previews.right, lessThanOrEqualTo(saveFab.left));
      expect(find.text('8 × 90 kg'), findsOneWidget);
      expect(find.text('6 × 95 kg'), findsOneWidget);
      expect(find.text('12 × 30 kg'), findsNothing);

      Padding lastChip(String key) {
        final row = tester.widget<Row>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Row &&
                  widget.children.every(
                    (child) => child is Padding && child.child is SetChip,
                  ),
            ),
          ),
        );
        return row.children.last as Padding;
      }

      expect(
        lastChip('previous-set-scroll').padding,
        const EdgeInsets.only(right: 8),
      );
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(
        lastChip('previous-set-scroll').padding,
        const EdgeInsets.only(right: 4),
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cable fly'));
      await tester.pumpAndSettle();
      expect(find.text('12 × 30 kg'), findsOneWidget);
      expect(find.text('8 × 90 kg'), findsNothing);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      final visibleCard = find.ancestor(
        of: find.text('12 × 30 kg'),
        matching: find.byType(Card),
      );
      expect(
        tester.getRect(find.byType(FloatingActionButton)).left -
            tester.getRect(visibleCard).right,
        closeTo(4, 1),
        reason:
            'The visible preview card, not just its scroll viewport, must be close to Save',
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bench press'));
      await tester.pumpAndSettle();
      expect(find.text('8 × 90 kg'), findsOneWidget);

      await tester.enterText(textFieldWithLabel('Reps'), '10');
      await tester.enterText(textFieldWithLabel('Weight (kg)'), '100');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('previous-set-scroll')), findsNothing);
      expect(find.byKey(const Key('session-set-scroll')), findsOneWidget);
      expect(find.text('10 × 100 kg'), findsOneWidget);
      final currentCard = tester.widget<Card>(
        find.ancestor(
          of: find.text('10 × 100 kg'),
          matching: find.byType(Card),
        ),
      );
      expect(currentCard.color, isNull);
      expect(find.text('8 × 90 kg'), findsNothing);
      expect(find.text('6 × 95 kg'), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);

      await tester.tap(find.text('6 × 95 kg'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
        '6',
      );
      await tester.enterText(textFieldWithLabel('Reps'), '7');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('10 × 100 kg'), findsOneWidget);
      expect(find.text('7 × 95 kg'), findsOneWidget);
      expect(find.text('6 × 95 kg'), findsNothing);
      expect(find.byIcon(Icons.history_rounded), findsNothing);

      expect(
        lastChip('session-set-scroll').padding,
        const EdgeInsets.only(right: 8),
      );
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(
        lastChip('session-set-scroll').padding,
        const EdgeInsets.only(right: 4),
      );
      final currentSetCard = find.ancestor(
        of: find.text('7 × 95 kg'),
        matching: find.byType(Card),
      );
      expect(
        tester.getRect(find.byType(FloatingActionButton)).left -
            tester.getRect(currentSetCard).right,
        closeTo(4, 1),
        reason: 'Saved set cards must sit beside Save when the IME opens',
      );
    },
  );

  testWidgets('editing a saved preview waits for keyboard close before pop', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(430, 900),
    );
    await tester.pumpAndSettle();

    await tester.enterText(textFieldWithLabel('Reps'), '8');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '100');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8 × 100 kg'));
    await tester.pumpAndSettle();
    expect(find.byType(EditSetPage), findsOneWidget);

    await tester.enterText(textFieldWithLabel('Weight (kg)').last, '105');
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EditSetPage), findsOneWidget);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(find.byType(EditSetPage), findsNothing);
    expect(find.text('8 × 105 kg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all translated locales complete the core workout save flow', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    for (final locale in selectableLocales.where(
      (locale) => const {'de', 'pl', 'ja', 'ar'}.contains(locale.languageCode),
    )) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(locale);
      final exercise = 'User lift ${locale.toLanguageTag()}';
      final id = await database.plans.insertOne(planFixture());
      await insertPlanExerciseFixture(database, planId: id, exercise: exercise);
      await database.settings.update().write(
        testSettings(
          explainedPermissions: true,
          notificationPermissionRequested: true,
        ),
      );
      final plan =
          await (database.plans.select()..where((plan) => plan.id.equals(id)))
              .getSingle();

      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        locale: locale,
        surfaceSize: const Size(430, 900),
        textScaler: const TextScaler.linear(1.1),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining(exercise), findsOneWidget);
      await tester.enterText(textFieldWithLabel(l10n.repsLabel), '5');
      await tester.enterText(
        textFieldWithLabel(l10n.weightWithUnit('kg')),
        '50',
      );
      await tester.tap(find.text(l10n.actionSave));
      await tester.pumpAndSettle();

      final saved = await ExerciseSetQuery(
        database,
        exerciseName: exercise,
      ).firstOrNull();
      expect(saved!.name, exercise, reason: locale.toLanguageTag());
      expect(saved.reps, 5, reason: locale.toLanguageTag());
      expect(saved.weight, 50, reason: locale.toLanguageTag());
      expect(tester.takeException(), isNull, reason: locale.toLanguageTag());
    }
  });

  testWidgets('rapid save taps create only one workout set', (
    WidgetTester tester,
  ) async {
    const exercise = 'Rapid tap bench press';
    final l10n = lookupAppLocalizations(const Locale('en'));
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(database, planId: id, exercise: exercise);
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
        restTimers: false,
      ),
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    await tester.enterText(textFieldWithLabel(l10n.repsLabel), '5');
    await tester.enterText(textFieldWithLabel(l10n.weightWithUnit('kg')), '50');

    await tester.tap(find.text(l10n.actionSave));
    await tester.tap(find.text(l10n.actionSave));
    await tester.pumpAndSettle();

    final saved = await ExerciseSetQuery(
      database,
      exerciseName: exercise,
    ).get();
    expect(saved, hasLength(1));
  });

  testWidgets('plan progress updates preserve unsaved input', (tester) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();
    await tester.enterText(textFieldWithLabel('Reps'), '12');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '75');

    await (database.planExercises.update()
          ..where((row) => row.planId.equals(planId)))
        .write(const PlanExercisesCompanion(maxSets: Value(5)));
    await tester.pumpAndSettle();

    expect(
      tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
      '12',
    );
    expect(
      tester
          .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
          .controller
          .text,
      '75',
    );
  });

  testWidgets('StartPlanPage saves localized German decimal input', (
    WidgetTester tester,
  ) async {
    const locale = Locale('de');
    const exercise = 'Custom dragon press';
    const planTitle = 'Untranslated custom plan';
    const note = 'Keep tempo 3-1-1';
    final l10n = lookupAppLocalizations(locale);
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture(title: planTitle));
    await insertPlanExerciseFixture(database, planId: id, exercise: exercise);
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
        showNotes: true,
      ),
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      locale: locale,
      surfaceSize: const Size(430, 900),
      textScaler: const TextScaler.linear(1.25),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining(exercise), findsOneWidget);
    expect(find.text(planTitle), findsOneWidget);
    await tester.enterText(textFieldWithLabel(l10n.repsLabel), '5');
    await tester.enterText(
      textFieldWithLabel(l10n.weightWithUnit('kg')),
      '50,5',
    );
    await tester.enterText(find.bySemanticsLabel(l10n.notesLabel), note);
    await tester.tap(find.text(l10n.actionSave));
    await tester.pumpAndSettle();

    final saved = await ExerciseSetQuery(
      database,
      exerciseName: exercise,
    ).firstOrNull();
    expect(saved!.name, exercise);
    expect(saved.notes, note);
    expect(saved.weight, 50.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'StartPlanPage renders Japanese without rewriting exercise text',
    (WidgetTester tester) async {
      const locale = Locale('ja');
      const exercise = 'User-defined dragon press';
      final l10n = lookupAppLocalizations(locale);
      final harness = await FlexTestHarness.create();
      final database = harness.database;

      final id = await database.plans.insertOne(planFixture());
      await insertPlanExerciseFixture(database, planId: id, exercise: exercise);
      await database.settings.update().write(
        testSettings(explainedPermissions: true),
      );
      final plan =
          await (database.plans.select()..where((plan) => plan.id.equals(id)))
              .getSingle();

      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        locale: locale,
        surfaceSize: const Size(320, 720),
        textScaler: const TextScaler.linear(1.5),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining(exercise), findsOneWidget);
      expect(textFieldWithLabel(l10n.repsLabel), findsOneWidget);
      expect(textFieldWithLabel(l10n.weightWithUnit('kg')), findsOneWidget);
      expect(find.text(l10n.actionSave), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('StartPlanPage swap immediately loads replacement defaults', (
    WidgetTester tester,
  ) async {
    const originalExercise = 'Machine chest press';
    const replacementExercise = 'Dumbbell chest press';
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final planId = await database.plans.insertOne(
      planFixture(title: 'Chest day'),
    );
    final originalExerciseId = await database.exercises.insertOne(
      exerciseFixture(originalExercise),
    );
    final replacementExerciseId = await database.exercises.insertOne(
      exerciseFixture(replacementExercise),
    );
    await database.planExercises.insertOne(
      planExerciseFixture(planId: planId, exerciseId: originalExerciseId),
    );
    await database.planExercises.insertOne(
      planExerciseFixture(
        planId: planId,
        exerciseId: replacementExerciseId,
        enabled: false,
      ),
    );
    final originalHistory = exerciseSetFixture(
      originalExercise,
      reps: 10,
      weight: 50,
      planId: planId,
      created: testNow.subtract(const Duration(days: 7)),
    );
    final replacementHistory = exerciseSetFixture(
      replacementExercise,
      reps: 8,
      weight: 30,
      created: testNow.subtract(const Duration(days: 2)),
    );
    final oldWorkout = await resumeOrStartWorkout(
      database,
      planId,
      now: originalHistory.created,
    );
    await insertExerciseSet(
      database,
      exerciseSet: originalHistory,
      exerciseId: originalExerciseId,
      workoutId: oldWorkout.id,
    );
    await finishWorkout(
      database,
      oldWorkout.id,
      now: originalHistory.created.add(const Duration(minutes: 30)),
    );
    await insertExerciseSet(
      database,
      exerciseSet: replacementHistory,
      exerciseId: replacementExerciseId,
      workoutId: null,
    );
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );
    final plan =
        await (database.plans.select()..where((p) => p.id.equals(planId)))
            .getSingle();
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    expect(
      tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
      '10',
    );
    expect(
      tester
          .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
          .controller
          .text,
      '50',
    );

    await tester.longPress(find.byKey(const Key(originalExercise)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Swap'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), replacementExercise);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, replacementExercise));
    await tester.pumpAndSettle();

    final swapped =
        await (database.planExercises.select()
              ..where((exercise) => exercise.planId.equals(planId)))
            .getSingle();
    expect(swapped.exerciseId, replacementExerciseId);
    expect(find.text(replacementExercise), findsWidgets);
    expect(
      tester.widget<EditableText>(textFieldWithLabel('Reps')).controller.text,
      '8',
    );
    expect(
      tester
          .widget<EditableText>(textFieldWithLabel('Weight (kg)'))
          .controller
          .text,
      '30',
    );
  });

  testWidgets('StartPlanPage submit focuses notes before saving', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Bench press',
    );
    await database.settings.update().write(testSettings(showNotes: true));
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    final reps = textFieldWithLabel('Reps');
    final weight = textFieldWithLabel('Weight (kg)');
    final notes = editableWithSemanticsLabel('Notes');

    await tester.tap(reps);
    await tester.showKeyboard(reps);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();

    expect(tester.widget<EditableText>(weight).focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();

    expect(notes, findsOne);
    expect(tester.widget<EditableText>(notes).focusNode.hasFocus, isTrue);
    expect(
      await ExerciseSetQuery(database, search: 'Bench press').get(),
      isEmpty,
    );

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      await ExerciseSetQuery(database, search: 'Bench press').get(),
      hasLength(1),
    );
  });

  testWidgets('StartPlanPage cardio submit follows visible fields then saves', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: id,
      exercise: 'Sled push',
      cardio: true,
      unit: 'kg',
    );

    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    final minutes = editableWithSemanticsLabel('Minutes');
    final seconds = editableWithSemanticsLabel('Seconds');
    final weight = textFieldWithLabel('Weight (kg)');
    final incline = editableWithSemanticsLabel('Incline %');

    await tester.tap(minutes);
    await tester.showKeyboard(minutes);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<EditableText>(seconds).focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<EditableText>(weight).focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<EditableText>(incline).focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final saved = await ExerciseSetQuery(database, search: 'Sled push').get();
    expect(saved, hasLength(1));
  });

  testWidgets('StartPlanPage compact desktop exercise list does not overflow', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(id)))
            .getSingle();
    for (final exercise in const [
      'Barbell bench press',
      'Squat',
      'Lat pull-down',
    ]) {
      await insertPlanExerciseFixture(
        database,
        planId: plan.id,
        exercise: exercise,
      );
    }
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );

    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(900, 900),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('StartPlanPage saves', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(
      planFixture(days: 'Monday,Tuesday,Wednesday'),
    );
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();

    await insertPlanExerciseFixture(
      database,
      planId: plan.id,
      exercise: 'Barbell bench press',
      sequence: 0,
    );
    await insertPlanExerciseFixture(
      database,
      planId: plan.id,
      exercise: 'Barbell bent-over row',
      sequence: 1,
    );
    await insertPlanExerciseFixture(
      database,
      planId: plan.id,
      exercise: 'Crunch',
      sequence: 2,
    );
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );
    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();

    await tester.enterText(textFieldWithLabel('Reps'), '5');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '50');
    await tester.pumpAndSettle();
    expect(find.text('50'), findsOne);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final exerciseSetViews = await ExerciseSetQuery(
      database,
      search: 'Barbell bench press',
    ).get();
    expect(
      exerciseSetViews.where((set) => set.name == 'Barbell bench press'),
      hasLength(1),
    );

    final storedExerciseSets = await database.exerciseSets.select().get();
    expect(storedExerciseSets, hasLength(1));
    expect(storedExerciseSets.single.workoutId, isNotNull);
    final workout =
        await (database.workouts.select()..where(
              (row) => row.id.equals(storedExerciseSets.single.workoutId!),
            ))
            .getSingle();
    expect(workout.planId, plan.id);
  });

  testWidgets(
    'StartPlanPage rest timer title includes current and total sets',
    (WidgetTester tester) async {
      final harness = await FlexTestHarness.create();
      final database = harness.database;
      final timerState = RecordingTimerState();

      final id = await database.plans.insertOne(planFixture());
      final plan =
          await (database.plans.select()..where((plan) => plan.id.equals(id)))
              .getSingle();
      await insertPlanExerciseFixture(
        database,
        planId: plan.id,
        exercise: 'Dumbbell rows',
      );
      await database.settings.update().write(
        testSettings(
          restTimers: true,
          explainedPermissions: true,
          notificationPermissionRequested: true,
        ),
      );
      final settings = await (database.settings.select()..limit(1)).getSingle();

      await harness.pump(
        tester,
        StartPlanPage(plan: plan),
        timerState: timerState,
      );
      await tester.pumpAndSettle();

      await tester.enterText(textFieldWithLabel('Reps'), '8');
      await tester.enterText(textFieldWithLabel('Weight (kg)'), '30');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(timerState.lastTitle, 'Dumbbell rows (1/${settings.maxSets})');
      timerState.dispose();
    },
  );

  testWidgets('StartPlanPage shows this-session sets after saving', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;

    final id = await database.plans.insertOne(planFixture());
    final plan =
        await (database.plans.select()..where((plan) => plan.id.equals(id)))
            .getSingle();
    await insertPlanExerciseFixture(
      database,
      planId: plan.id,
      exercise: 'Bench press',
    );
    await database.settings.update().write(
      testSettings(
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(360, 780),
    );
    await tester.pumpAndSettle();

    expect(find.text('Set 1'), findsNothing);

    await tester.enterText(textFieldWithLabel('Reps'), '18');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '40');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Set 1'), findsOne);
    expect(find.text('18 × 40 kg'), findsOne);

    await tester.enterText(textFieldWithLabel('Reps'), '6');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '82.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Set 2'), findsOne);
    expect(find.text('6 × 82.5 kg'), findsOne);

    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    final savedCard = find.ancestor(
      of: find.text('6 × 82.5 kg'),
      matching: find.byType(Card),
    );
    expect(
      tester.getRect(find.byType(FloatingActionButton)).left -
          tester.getRect(savedCard).right,
      closeTo(4, 1),
      reason:
          'A short list of saved sets must align beside Save, not leave unused space',
    );
  });

  testWidgets('many set previews leave room below the chip cards', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    final exercise = await ensureExerciseFixture(database, 'Bench press');
    final workout = await resumeOrStartWorkout(database, planId);
    for (var i = 0; i < 6; i++) {
      await insertExerciseSet(
        database,
        exerciseSet: exerciseSetFixture(
          'Bench press',
          planId: planId,
          reps: 8,
          weight: 20.0 + i,
          created: DateTime.now().toLocal().add(Duration(seconds: i)),
        ),
        exerciseId: exercise.id,
        workoutId: workout.id,
      );
    }

    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();
    await harness.pump(
      tester,
      StartPlanPage(plan: plan),
      surfaceSize: const Size(390, 840),
    );
    await tester.pumpAndSettle();

    final scroll = find.byKey(const Key('session-set-scroll'));
    final card = find.descendant(of: scroll, matching: find.byType(Card)).last;
    final fab = find.byType(FloatingActionButton).last;
    expect(find.text('Set 6'), findsOneWidget);
    expect(
      tester.getBottomLeft(scroll).dy - tester.getBottomLeft(card).dy,
      greaterThanOrEqualTo(6),
    );
    expect(
      (tester.getCenter(card).dy - tester.getCenter(fab).dy).abs(),
      lessThan(1),
    );
    expect(
      (tester.getSize(card).height - tester.getSize(fab).height).abs(),
      lessThan(1),
    );
    expect(
      tester.getBottomLeft(fab).dy,
      closeTo(
        tester.getBottomLeft(find.byType(Scaffold).first).dy -
            bottomNavHeight -
            16,
        1,
      ),
    );
    expect(tester.takeException(), isNull);

    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    final keyboardTop =
        tester.getRect(find.byType(Scaffold).first).bottom - 300;
    final saveBottom = tester.getRect(fab).bottom;
    expect(
      keyboardTop - saveBottom,
      closeTo(16, 1),
      reason:
          'Save and the set previews must float directly above the keyboard',
    );
    expect(tester.getCenter(card).dy, closeTo(tester.getCenter(fab).dy, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('rest timer return keeps current workout and set progress', (
    WidgetTester tester,
  ) async {
    final timerState = RecordingTimerState();
    final harness = await FlexTestHarness.create(timerState: timerState);
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    await database.settings.update().write(
      testSettings(
        restTimers: true,
        explainedPermissions: true,
        notificationPermissionRequested: true,
      ),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();

    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();
    await tester.enterText(textFieldWithLabel('Reps'), '8');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(timerState.lastTitle, contains('Bench press (1/'));
    expect(
      tester
          .widget<CustomSetIndicator>(find.byType(CustomSetIndicator).first)
          .count,
      1,
    );
    final original = await database.workouts.select().getSingle();

    // Rest notification/navigation may dispose the plan screen.
    await harness.pump(tester, const Scaffold(body: Text('Rest timer')));
    await tester.pumpAndSettle();
    final paused = await database.workouts.select().getSingle();
    expect(paused.id, original.id);
    expect(paused.endedAt, isNull);

    await harness.pump(tester, StartPlanPage(plan: plan));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CustomSetIndicator>(find.byType(CustomSetIndicator).first)
          .count,
      1,
    );
    expect(find.text('Set 1'), findsOneWidget);
    expect(await database.workouts.select().get(), hasLength(1));
    timerState.dispose();
  });

  testWidgets('Start Plan leaves the workout open without a Done action', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    final database = harness.database;
    final planId = await database.plans.insertOne(planFixture());
    await insertPlanExerciseFixture(
      database,
      planId: planId,
      exercise: 'Bench press',
    );
    await database.settings.update().write(
      testSettings(explainedPermissions: true),
    );
    final plan =
        await (database.plans.select()..where((row) => row.id.equals(planId)))
            .getSingle();

    await harness.pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StartPlanPage(plan: plan),
              ),
            ),
            child: const Text('Open plan'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.enterText(textFieldWithLabel('Reps'), '8');
    await tester.enterText(textFieldWithLabel('Weight (kg)'), '50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Done'), findsNothing);
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
    final workout = await database.workouts.select().getSingle();
    expect(workout.endedAt, isNull);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CustomSetIndicator>(find.byType(CustomSetIndicator).first)
          .count,
      1,
    );
    expect(await database.workouts.select().get(), hasLength(1));
  });
}
