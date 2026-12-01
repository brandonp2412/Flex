import 'package:drift/drift.dart';
import 'package:flex/database/database.dart';
import 'package:flex/database/body_weight_repository.dart';
import 'package:flex/constants.dart';
import 'package:flex/database/exercise_analytics.dart';
import 'package:flex/database/exercise_catalog.dart';
import 'package:flex/database/exercise_set_repository.dart';
import 'package:flex/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mock_tests.dart';
import '../integration_test/support/fixtures.dart';

void main() {
  setUp(() {
    db = testDb();
  });

  tearDown(() => db.close());

  test(
    'weekly buckets use calendar Mondays and retain the year boundary',
    () async {
      for (final (created, weight) in [
        (DateTime(2026, 3, 8, 23, 30), 1.0),
        (DateTime(2026, 3, 9), 2.0),
        (DateTime(2026, 3, 15, 23, 30), 4.0),
        (DateTime(2026, 3, 16), 8.0),
        (DateTime(2026, 12, 31, 23, 30), 16.0),
        (DateTime(2027, 1, 1), 32.0),
        (DateTime(2027, 1, 3, 23, 30), 64.0),
        (DateTime(2027, 1, 4), 128.0),
      ]) {
        await insertExerciseSetFixture(
          db,
          'Weekly lift',
          reps: 1,
          weight: weight,
          category: 'Weekly',
          created: created,
        );
      }
      final local = await getStrengthData(
        target: 'kg',
        name: 'Weekly lift',
        metric: StrengthMetric.volume,
        period: Period.week,
        start: null,
        end: null,
        limit: 20,
      );
      expect(local.map((row) => row.value), [1, 6, 8, 16, 96, 128]);
      final global = await getGlobalData(
        target: 'kg',
        metric: StrengthMetric.volume,
        period: Period.week,
        start: null,
        end: null,
        limit: 2,
      );
      expect(global.map((row) => row.value), [96, 128]);
    },
  );

  test('strength analytics normalize mixed units and survive rename', () async {
    await insertExerciseSetFixture(
      db,
      'Bench old',
      reps: 5,
      weight: 100,
      unit: 'kg',
      bodyWeight: 80,
      category: 'Chest',
      created: testNow,
    );
    await insertExerciseSetFixture(
      db,
      'Bench old',
      reps: 10,
      weight: 220.462262,
      unit: 'lb',
      bodyWeight: 176.36981,
      category: 'Chest',
      created: testNow.add(const Duration(minutes: 1)),
    );

    final exercise = await getExerciseByName(db, 'Bench old');
    await updateExerciseDefinition(
      db,
      exerciseId: exercise!.id,
      name: 'Bench renamed',
      cardio: false,
      displayUnit: 'lb',
      category: 'Chest',
    );

    final bestWeight = await getStrengthData(
      target: 'kg',
      name: 'Bench renamed',
      metric: StrengthMetric.bestWeight,
      period: Period.day,
      start: testNow.subtract(const Duration(days: 1)),
      end: testNow.add(const Duration(days: 1)),
      limit: 20,
    );
    final bestReps = await getStrengthData(
      target: 'kg',
      name: 'Bench renamed',
      metric: StrengthMetric.bestReps,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );
    final volume = await getStrengthData(
      target: 'kg',
      name: 'Bench renamed',
      metric: StrengthMetric.volume,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );
    final oneRepMax = await getStrengthData(
      target: 'kg',
      name: 'Bench renamed',
      metric: StrengthMetric.oneRepMax,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );
    final relative = await getStrengthData(
      target: 'kg',
      name: 'Bench renamed',
      metric: StrengthMetric.relativeStrength,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );

    expect(bestWeight.single.value, closeTo(100, 0.0001));
    expect(bestReps.single.value, 10);
    expect(volume.single.value, closeTo(1500, 0.01));
    expect(oneRepMax.single.value, closeTo(133.37, 0.02));
    expect(relative.single.value, closeTo(1.25, 0.0001));
    expect(
      await getStrengthData(
        target: 'kg',
        name: 'Bench old',
        metric: StrengthMetric.bestWeight,
        period: Period.day,
        start: null,
        end: null,
        limit: 20,
      ),
      isEmpty,
    );

    final global = await getGlobalData(
      target: 'kg',
      metric: StrengthMetric.volume,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );
    expect(global.single.category, 'Chest');
    expect(global.single.value, closeTo(1500, 0.01));

    final summary = (await watchGraphs().first).singleWhere(
      (row) => row.exerciseId == exercise.id,
    );
    expect(summary.name, 'Bench renamed');
    expect(summary.unit, 'lb');
  });

  test(
    'cardio analytics normalize distance, incline, load and duration',
    () async {
      await insertExerciseSetFixture(
        db,
        'Run',
        cardio: true,
        unit: 'km',
        distance: 1,
        duration: 5,
        incline: 2.25,
        created: testNow,
      );
      await insertExerciseSetFixture(
        db,
        'Run',
        cardio: true,
        unit: 'mi',
        distance: 0.621371192,
        duration: 5,
        incline: 4.25,
        created: testNow.add(const Duration(minutes: 1)),
      );

      Future<double> runMetric(CardioMetric metric) async {
        final data = await getCardioData(
          target: 'km',
          name: 'Run',
          metric: metric,
          period: Period.day,
          start: null,
          end: null,
        );
        return data.single.value;
      }

      expect(await runMetric(CardioMetric.distance), closeTo(2, 0.01));
      expect(await runMetric(CardioMetric.duration), 10);
      expect(await runMetric(CardioMetric.pace), closeTo(0.2, 0.01));
      expect(await runMetric(CardioMetric.incline), 3.25);
      expect(await runMetric(CardioMetric.inclineAdjustedPace), 0.27);

      await insertExerciseSetFixture(
        db,
        'Sled',
        cardio: true,
        unit: 'kg',
        weight: 50,
        duration: 1,
        created: testNow,
      );
      await insertExerciseSetFixture(
        db,
        'Sled',
        cardio: true,
        unit: 'lb',
        weight: 132.277357,
        duration: 2,
        created: testNow.add(const Duration(minutes: 1)),
      );

      final weighted = await getCardioData(
        target: 'kg',
        name: 'Sled',
        metric: CardioMetric.weight,
        period: Period.day,
        start: null,
        end: null,
      );
      final timed = await getCardioData(
        target: 'kg',
        name: 'Sled',
        metric: CardioMetric.duration,
        period: Period.day,
        start: null,
        end: null,
      );

      expect(weighted.single.value, closeTo(60, 0.01));
      expect(timed.single.value, 3);
    },
  );

  test(
    'global analytics keeps complete latest buckets at the requested limit',
    () async {
      final old = DateTime(2020, 1, 1, 8);
      await insertExerciseSetFixture(
        db,
        'Old chest',
        reps: 10,
        weight: 100,
        category: 'Old',
        created: old,
      );

      final backDay = testNow.subtract(const Duration(days: 1));
      await insertExerciseSetFixture(
        db,
        'Row',
        reps: 4,
        weight: 50,
        category: 'Back',
        created: DateTime(backDay.year, backDay.month, backDay.day, 10),
      );

      final chestDay = testNow;
      await insertExerciseSetFixture(
        db,
        'Bench',
        reps: 5,
        weight: 80,
        category: 'Chest',
        created: DateTime(chestDay.year, chestDay.month, chestDay.day, 8),
      );
      await insertExerciseSetFixture(
        db,
        'Bench',
        reps: 5,
        weight: 100,
        category: 'Chest',
        created: DateTime(chestDay.year, chestDay.month, chestDay.day, 20),
      );

      final global = await getGlobalData(
        target: 'kg',
        metric: StrengthMetric.volume,
        period: Period.day,
        start: null,
        end: null,
        limit: 2,
      );

      expect(global.map((row) => row.category).toList(), ['Back', 'Chest']);
      expect(global.last.value, 900);
      expect(global.map((row) => row.category), isNot(contains('Old')));
    },
  );

  test('preview keeps complete recent days across query pages', () async {
    final exercise = await ensureExerciseFixture(db, 'Preview lift');
    await db.batch((batch) {
      batch.insertAll(db.exerciseSets, [
        for (var day = 1; day <= 25; day++)
          for (var set = 0; set < 9; set++)
            ExerciseSetsCompanion.insert(
              exerciseId: exercise.id,
              timestamp: DateTime(2026, 1, day, 12),
              reps: Value(set.toDouble()),
              loadKg: Value((day + set).toDouble()),
            ),
      ]);
    });
    final summary = (await watchGraphs().first).singleWhere(
      (row) => row.exerciseId == exercise.id,
    );
    expect(summary.hasPreview, isTrue);
    final expected = await getStrengthData(
      target: summary.unit,
      name: summary.name,
      metric: StrengthMetric.bestWeight,
      period: Period.day,
      start: null,
      end: null,
      limit: 20,
    );
    final actual = await watchInitialGraphData(summary).first;
    expect(actual, hasLength(20));
    expect(
      actual.map((point) => point.created),
      expected.map((point) => point.created),
    );
    expect(
      actual.map((point) => point.value),
      expected.map((point) => point.value),
    );
    expect(actual.first.value, 14);
    expect(actual.last.value, 33);
  });

  test(
    'preview eligibility uses local days for cardio and body weight',
    () async {
      final exercise = await ensureExerciseFixture(
        db,
        'Preview run',
        cardio: true,
        unit: 'km',
      );
      await db.batch((batch) {
        batch.insertAll(db.exerciseSets, [
          for (final time in [
            DateTime(2026, 1, 10, 8),
            DateTime(2026, 1, 10, 23),
            DateTime.now().add(const Duration(days: 7)),
          ])
            ExerciseSetsCompanion.insert(
              exerciseId: exercise.id,
              timestamp: time,
              durationMs: const Value(60000),
              distanceMetres: const Value(100),
            ),
        ]);
      });
      await recordBodyWeight(
        db,
        timestamp: DateTime(2026, 1, 10, 8),
        weightKg: 80,
      );
      await recordBodyWeight(
        db,
        timestamp: DateTime(2026, 1, 10, 23),
        weightKg: 81,
      );
      final before = await watchGraphs().first;
      expect(
        before.singleWhere((row) => row.exerciseId == exercise.id).hasPreview,
        isFalse,
      );
      expect(before.singleWhere((row) => row.bodyWeight).hasPreview, isFalse);
      await db.exerciseSets.insertOne(
        ExerciseSetsCompanion.insert(
          exerciseId: exercise.id,
          timestamp: DateTime(2026, 1, 11),
          durationMs: const Value(120000),
          distanceMetres: const Value(500),
        ),
      );
      await recordBodyWeight(
        db,
        timestamp: DateTime(2026, 1, 11),
        weightKg: 82,
      );
      final after = await watchGraphs().first;
      final cardio = after.singleWhere((row) => row.exerciseId == exercise.id);
      final weight = after.singleWhere((row) => row.bodyWeight);
      expect(cardio.hasPreview, isTrue);
      expect(weight.hasPreview, isTrue);
      expect(
        (await watchInitialGraphData(cardio).first).map((point) => point.value),
        [0.1, 0.25],
      );
      expect(
        (await watchInitialGraphData(weight).first).map((point) => point.value),
        [81, 82],
      );
    },
  );

  test('best-set detection reads redesigned exercise sets', () async {
    final now = DateTime.now().toLocal();
    final first = await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 4,
      weight: 50,
      created: now.subtract(const Duration(minutes: 2)),
    );
    final second = await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 6,
      weight: 50,
      created: now.subtract(const Duration(minutes: 1)),
    );

    expect(await isBestExerciseSet(db, first), isFalse);
    expect(await isBestExerciseSet(db, second), isTrue);
  });

  test(
    'rep records at a previously lifted weight count below max load',
    () async {
      final now = DateTime.now().toLocal();
      await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 5,
        weight: 30,
        created: now.subtract(const Duration(days: 7)),
      );
      await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 3,
        weight: 35,
        created: now.subtract(const Duration(days: 5)),
      );
      final record = await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 6,
        weight: 30,
        created: now,
      );
      expect(await isBestExerciseSet(db, record), isTrue);
      final tie = await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 6,
        weight: 30,
        created: now,
      );
      expect(await isBestExerciseSet(db, tie), isFalse);
      final lighter = await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 10,
        weight: 25,
        created: now,
      );
      expect(await isBestExerciseSet(db, lighter), isFalse);
      final heavier = await insertExerciseSetFixture(
        db,
        'Preacher curl',
        reps: 1,
        weight: 40,
        created: now,
      );
      expect(await isBestExerciseSet(db, heavier), isTrue);
    },
  );

  test('celebrates only the first record per exercise and workout', () async {
    final day = DateTime(2026, 1, 15, 12);
    final firstWorkout = await db.workouts.insertOne(
      WorkoutsCompanion.insert(startedAt: day),
    );
    final nextWorkout = await db.workouts.insertOne(
      WorkoutsCompanion.insert(startedAt: day.add(const Duration(hours: 3))),
    );
    for (final exercise in ['Curl', 'Row']) {
      await insertExerciseSetFixture(
        db,
        exercise,
        reps: 5,
        weight: 30,
        created: day.subtract(const Duration(days: 1)),
      );
    }
    Future<ExerciseSetView> save(String name, double reps, int workout) =>
        insertExerciseSetFixture(
          db,
          name,
          reps: reps,
          weight: 30,
          created: day,
          workoutId: workout,
        );
    final warmup = await save('Curl', 4, firstWorkout);
    expect(await shouldCelebrateExerciseSet(db, warmup), isFalse);
    final record = await save('Curl', 6, firstWorkout);
    expect(await shouldCelebrateExerciseSet(db, record), isTrue);
    final repeat = await save('Curl', 7, firstWorkout);
    expect(await isBestExerciseSet(db, repeat), isTrue);
    expect(await shouldCelebrateExerciseSet(db, repeat), isFalse);
    expect(
      await shouldCelebrateExerciseSet(db, await save('Row', 6, firstWorkout)),
      isTrue,
    );
    expect(
      await shouldCelebrateExerciseSet(db, await save('Curl', 8, nextWorkout)),
      isTrue,
    );
  });

  test('unplanned records are limited by local history day', () async {
    final day = DateTime(2026, 1, 15, 12);
    await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 5,
      weight: 30,
      created: day.subtract(const Duration(days: 1)),
    );
    final record = await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 6,
      weight: 30,
      created: day,
    );
    expect(await shouldCelebrateExerciseSet(db, record), isTrue);
    final repeat = await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 7,
      weight: 30,
      created: day.add(const Duration(minutes: 5)),
    );
    expect(await shouldCelebrateExerciseSet(db, repeat), isFalse);
    final tomorrow = await insertExerciseSetFixture(
      db,
      'Curl',
      reps: 8,
      weight: 30,
      created: day.add(const Duration(days: 1)),
    );
    expect(await shouldCelebrateExerciseSet(db, tomorrow), isTrue);
  });

  test('best-set detection preserves cardio ranking', () async {
    final now = DateTime.now().toLocal();
    final loadedFirst = await insertExerciseSetFixture(
      db,
      'Sled',
      cardio: true,
      unit: 'kg',
      weight: 20,
      duration: 10,
      created: now.subtract(const Duration(minutes: 5)),
    );
    final loadedLonger = await insertExerciseSetFixture(
      db,
      'Sled',
      cardio: true,
      unit: 'kg',
      weight: 20,
      duration: 12,
      created: now.subtract(const Duration(minutes: 4)),
    );
    final loadedLighter = await insertExerciseSetFixture(
      db,
      'Sled',
      cardio: true,
      unit: 'kg',
      weight: 19,
      duration: 20,
      created: now.subtract(const Duration(minutes: 3)),
    );

    expect(await isBestExerciseSet(db, loadedFirst), isFalse);
    expect(await isBestExerciseSet(db, loadedLonger), isTrue);
    expect(await isBestExerciseSet(db, loadedLighter), isFalse);

    final pacedFirst = await insertExerciseSetFixture(
      db,
      'Run',
      cardio: true,
      unit: 'km',
      distance: 5,
      duration: 30,
      created: now.subtract(const Duration(minutes: 2)),
    );
    final pacedFaster = await insertExerciseSetFixture(
      db,
      'Run',
      cardio: true,
      unit: 'km',
      distance: 5,
      duration: 25,
      created: now.subtract(const Duration(minutes: 1)),
    );

    expect(await isBestExerciseSet(db, pacedFirst), isFalse);
    expect(await isBestExerciseSet(db, pacedFaster), isTrue);
  });
}
