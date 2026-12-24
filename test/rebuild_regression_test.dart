/// Rebuild-cycle regression tests using simulated frame counts.
///
/// In Flutter's test environment, each [pump()] call advances a simulated
/// clock by 16ms and processes exactly one frame -- no real GPU involved.
/// Frame counts are therefore hardware-independent: they measure how many
/// rebuild passes the framework needs to settle, not how fast the CPU runs
/// or how expensive any single frame is to paint.
///
/// What frame counts tell you:
///   - More frames = more setState/rebuild cycles = less efficient UI
///   - A regression here means a change introduced unnecessary rebuilds
///   - Virtualization can be verified: a 100-item list should need the same
///     frames as a 10-item list because ListView.builder only builds visible items
///
/// Thresholds below are pinned close to measured values (small buffer for
/// natural variance), not the loose bounds a first pass tends to pick --
/// a tight bound is what actually catches a regression instead of just a
/// runaway rebuild loop.
library;

import 'package:drift/drift.dart';
import 'package:flex/database/database.dart';
import 'package:flex/database/exercise_set_repository.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:flex/main.dart';
import 'package:flex/sets/history_page.dart';
import 'package:flex/timer/timer_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../integration_test/support/mock_tab_controller.dart';
import 'mock_tests.dart';
import '../integration_test/support/fixtures.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Pumps frames one at a time until nothing is scheduled, returning the count.
/// Each pump() is one simulated 16ms tick -- completely hardware-independent.
///
/// Uses do-while rather than while: a DB write (e.g. insertOne/deleteWhere)
/// returns before Drift's stream has dispatched its update, so
/// hasScheduledFrame can still read false immediately afterwards. A plain
/// while loop would exit having pumped zero frames and never observe the
/// rebuild it was meant to measure -- the first pump must always happen
/// unconditionally to let that pending stream event land.
Future<int> countFramesToSettle(WidgetTester tester) async {
  int frames = 0;
  do {
    await tester.pump(const Duration(milliseconds: 16));
    frames++;
    if (frames > 500) {
      throw Exception('Widget did not settle after 500 frames (~8s simulated)');
    }
  } while (tester.binding.hasScheduledFrame);
  return frames;
}

Widget historyApp(Setting settings) {
  return MultiProvider(
    providers: [
      StreamProvider<Setting>(
        initialData: settings,
        create: (_) => db.watchSettings(),
      ),
      ChangeNotifierProvider(create: (_) => TimerState()),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HistoryPage(tabController: MockTabController()),
    ),
  );
}

Future<ExerciseSetView> insertSet(String name, {int minutesAgo = 0}) =>
    insertExerciseSetFixture(
      db,
      name,
      reps: 5,
      weight: 100,
      unit: 'kg',
      created: DateTime.now().subtract(Duration(minutes: minutesAgo)),
    );

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  setUp(() {
    db = testDb();
  });

  Future<Setting> settings() => (db.settings.select()..limit(1)).getSingle();

  // --- Virtualization -------------------------------------------------
  // Check that a larger dataset does not need more build frames.

  testWidgets('History list virtualizes as it grows from 10 to 100 items', (
    tester,
  ) async {
    for (var i = 0; i < 10; i++) {
      await insertSet('Bench press', minutesAgo: i);
    }
    final setting = await settings();
    await tester.pumpWidget(historyApp(setting));
    final smallFrames = await countFramesToSettle(tester);
    expect(smallFrames, lessThan(6));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    for (var i = 10; i < 100; i++) {
      await insertSet('Bench press', minutesAgo: i);
    }
    await tester.pumpWidget(historyApp(setting));
    final largeFrames = await countFramesToSettle(tester);
    expect(largeFrames, lessThan(6));
    expect(largeFrames, lessThanOrEqualTo(smallFrames + 2));
  });

  // --- Stream update --------------------------------------------------

  testWidgets(
    'inserting a new set settles in few frames (StreamBuilder + HistoryList rebuild)',
    (tester) async {
      await tester.pumpWidget(historyApp(await settings()));
      await tester.pumpAndSettle();

      // Triggers: DB stream emit -> StreamBuilder rebuild -> HistoryList.didUpdateWidget -> setState
      await insertSet('Squat');
      final frames = await countFramesToSettle(tester);

      expect(
        frames,
        lessThan(4),
        reason:
            'Stream update took $frames frames -- '
            'expected ~2 (StreamBuilder + HistoryList setState)',
      );
    },
  );

  testWidgets('deleting a set settles in few frames', (tester) async {
    final id = (await insertSet('Romanian DL')).id;
    await tester.pumpWidget(historyApp(await settings()));
    await tester.pumpAndSettle();

    await deleteExerciseSets(db, [id]);
    final frames = await countFramesToSettle(tester);

    expect(frames, lessThan(4), reason: 'Delete settled in $frames frames');
  });

  // --- Selection animation --------------------------------------------

  testWidgets('entering selection mode settles within 45 frames', (
    tester,
  ) async {
    await insertSet('Deadlift');
    await tester.pumpWidget(historyApp(await settings()));
    await tester.pumpAndSettle();

    // longPress recognition takes kLongPressTimeout (500ms = ~31 frames at 16ms),
    // then AnimatedSwitcher animates the leading icon (150ms = ~10 frames).
    // Measured baseline: 39 frames.
    await tester.longPress(find.text('5 × 100 kg'));
    final frames = await countFramesToSettle(tester);

    expect(
      frames,
      lessThan(45),
      reason: 'Entering selection mode took $frames frames',
    );
  });

  testWidgets('exiting selection mode settles within 45 frames', (
    tester,
  ) async {
    await insertSet('OHP');
    await tester.pumpWidget(historyApp(await settings()));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('5 × 100 kg'));
    await tester.pumpAndSettle();

    // Tap to deselect -- AnimatedSwitcher plays in reverse (150ms = ~10 frames)
    // Measured baseline: 40 frames.
    await tester.tap(find.text('5 × 100 kg'));
    final frames = await countFramesToSettle(tester);

    expect(
      frames,
      lessThan(45),
      reason: 'Exiting selection mode took $frames frames',
    );
  });
}
