import 'package:flex/database/database.dart';
import 'package:flex/sets/history_page.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/mock_tab_controller.dart';
import '../integration_test/support/fixtures.dart';
import 'support/test_app.dart';

import 'package:drift/drift.dart';

Future<void> pumpHistoryPage(
  WidgetTester tester,
  FlexTestHarness harness, {
  Size? surfaceSize,
}) async {
  await harness.pump(
    tester,
    HistoryPage(tabController: MockTabController()),
    surfaceSize: surfaceSize,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('HistoryPage loads', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpHistoryPage(tester, harness);

    expect(find.text('Search history...'), findsOne);
    expect(find.text('No entries yet'), findsOne);
  });

  testWidgets('HistoryPage loads while the tab transition is still running', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(harness.database, 'Bench press');
    final controller = TabController(length: 2, initialIndex: 1, vsync: tester);
    addTearDown(controller.dispose);
    controller.animateTo(0, duration: const Duration(seconds: 10));

    await harness.pump(tester, HistoryPage(tabController: controller));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(controller.indexIsChanging, isTrue);
    expect(find.text('Bench press'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('HistoryPage lists items', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 1,
      weight: 90,
    );
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 4,
      weight: 80,
      created: testNow.subtract(const Duration(minutes: 3)),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 8,
      weight: 70,
      created: testNow.subtract(const Duration(minutes: 6)),
    );

    await pumpHistoryPage(tester, harness);

    final list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding! as EdgeInsets).top, 80);
    expect(find.text('Bench press'), findsNWidgets(3));
    expect(find.text('1 × 90 kg'), findsOne);
    expect(find.text('4 × 80 kg'), findsOne);
    expect(find.text('8 × 70 kg'), findsOne);
  });

  testWidgets('HistoryPage uses the selected strength unit', (tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 5,
      weight: 45.359237,
    );
    await harness.database.settings.update().write(
      const SettingsCompanion(strengthUnit: Value('lb')),
    );

    await pumpHistoryPage(tester, harness);
    expect(find.text('5 × 100 lb'), findsOneWidget);
  });

  testWidgets('HistoryPage keeps cardio weight when history is grouped', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Sled push',
      reps: 0,
      weight: 30,
      cardio: true,
      duration: 10,
    );
    await harness.database.settings.update().write(
      testSettings(groupHistory: true),
    );

    await pumpHistoryPage(tester, harness);
    await tester.tap(find.text('Sled push (1)'));
    await tester.pumpAndSettle();

    expect(find.text('30 kg / 10:00'), findsOne);
  });

  testWidgets('HistoryPage groups every exercise of a day into one card', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(groupHistory: true),
    );
    final day = DateTime(2026, 10, 3, 18);
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 3,
      weight: 40,
      created: day,
    );
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 5,
      weight: 45,
      created: day.subtract(const Duration(hours: 1)),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Squat',
      reps: 8,
      weight: 60,
      created: day.subtract(const Duration(hours: 2)),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Deadlift',
      reps: 5,
      weight: 100,
      created: day.subtract(const Duration(days: 1)),
    );

    await pumpHistoryPage(tester, harness);

    final cards = find.byType(Card);
    expect(cards, findsNWidgets(2));

    final newestDay = cards.at(0);
    expect(
      find.descendant(of: newestDay, matching: find.text('Bench press (2)')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: newestDay, matching: find.text('Squat (1)')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: newestDay, matching: find.text('Deadlift (1)')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: newestDay,
        matching: find.byIcon(Icons.calendar_today_rounded),
      ),
      findsOneWidget,
    );

    expect(
      find.descendant(of: cards.at(1), matching: find.text('Deadlift (1)')),
      findsOneWidget,
    );
  });

  testWidgets('HistoryPage expands an exercise inside its day card', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(groupHistory: true),
    );
    final day = DateTime(2026, 10, 3, 18);
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 3,
      weight: 40,
      created: day,
    );
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 5,
      weight: 45,
      created: day.subtract(const Duration(hours: 1)),
    );
    await insertExerciseSetFixture(
      harness.database,
      'Squat',
      reps: 8,
      weight: 60,
      created: day.subtract(const Duration(hours: 2)),
    );

    await pumpHistoryPage(tester, harness);

    final cards = find.byType(Card);
    expect(cards, findsNWidgets(1));
    expect(find.text('3 × 40 kg'), findsNothing);

    await tester.tap(find.text('Bench press (2)'));
    await tester.pumpAndSettle();

    expect(find.text('3 × 40 kg'), findsOneWidget);
    expect(
      find.descendant(of: cards, matching: find.text('3 × 40 kg')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cards, matching: find.text('Squat (1)')),
      findsOneWidget,
    );
    expect(find.byType(Card), findsNWidgets(1));
  });

  testWidgets('HistoryPage tap tile', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 1,
      weight: 90,
    );

    await pumpHistoryPage(tester, harness);
    await tester.tap(find.textContaining('Bench press'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Weight (kg)'), findsOne);
    expect(find.textContaining('Reps'), findsOne);
    expect(find.textContaining('Name'), findsOne);
  });

  testWidgets('HistoryPage settings', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await pumpHistoryPage(tester, harness);

    await tester.tap(find.byTooltip('Show menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOne);
  });

  testWidgets('HistoryPage pairs recent sets on wide desktop', (tester) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1500, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await insertExerciseSetFixture(harness.database, 'Bench press');
    await insertExerciseSetFixture(harness.database, 'Squat');

    await pumpHistoryPage(tester, harness, surfaceSize: const Size(1500, 900));

    final bench = tester.getTopLeft(find.text('Bench press'));
    final squat = tester.getTopLeft(find.text('Squat'));
    expect((bench.dy - squat.dy).abs(), lessThan(2));
    expect((bench.dx - squat.dx).abs(), greaterThan(150));
  });

  testWidgets('HistoryPage exposes desktop row actions on secondary click', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await insertExerciseSetFixture(
      harness.database,
      'Desktop row',
      reps: 5,
      weight: 90,
    );

    await pumpHistoryPage(tester, harness, surfaceSize: const Size(1200, 800));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('5 × 90 kg')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('Grouped history preserves desktop row actions', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(groupHistory: true),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await insertExerciseSetFixture(
      harness.database,
      'Desktop row',
      reps: 5,
      weight: 90,
    );

    await pumpHistoryPage(tester, harness, surfaceSize: const Size(1200, 800));
    await tester.tap(find.text('Desktop row (1)'));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('5 × 90 kg')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('HistoryPage selects', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 1,
      weight: 90,
    );

    await pumpHistoryPage(tester, harness);
    await tester.longPress(find.text('1 × 90 kg'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Delete selected'), findsOne);
  });

  testWidgets('HistoryPage desktop Select All selects offscreen records', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final harness = await FlexTestHarness.create();
    for (var i = 0; i < 125; i++) {
      await insertExerciseSetFixture(
        harness.database,
        'Bench press',
        reps: i + 1,
        weight: 50,
        created: testNow.subtract(Duration(minutes: i)),
      );
    }

    await pumpHistoryPage(tester, harness, surfaceSize: const Size(1440, 900));
    await tester.tap(find.byKey(const Key('desktop-select-all')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('desktop-clear-selection')), findsOneWidget);
    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    expect(find.textContaining('125'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('desktop-clear-selection')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('desktop-clear-selection')), findsNothing);
  });

  testWidgets('HistoryPage deletes', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await insertExerciseSetFixture(
      harness.database,
      'Bench press',
      reps: 1,
      weight: 90,
    );

    await pumpHistoryPage(tester, harness);
    await tester.longPress(find.text('1 × 90 kg'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete selected'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm delete'), findsOne);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Search history...'), findsOne);
  });

  testWidgets(
    'HistoryPage select all includes every filtered row, not just loaded rows',
    (WidgetTester tester) async {
      final harness = await FlexTestHarness.create();
      for (var i = 0; i < 150; i++) {
        await insertExerciseSetFixture(
          harness.database,
          'Bench press',
          reps: i + 1,
          weight: 50,
          created: testNow.subtract(Duration(minutes: i)),
        );
      }
      for (var i = 0; i < 10; i++) {
        await insertExerciseSetFixture(
          harness.database,
          'Squat',
          reps: i + 1,
          weight: 100,
          created: testNow.subtract(Duration(days: 1, minutes: i)),
        );
      }

      await pumpHistoryPage(tester, harness);
      final searchField = find.descendant(
        of: find.byType(SearchBar),
        matching: find.byType(EditableText),
      );
      await tester.enterText(searchField, 'Bench');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();

      expect(find.text('150'), findsOne);
    },
  );

  testWidgets(
    'HistoryPage can clear selection without clearing the search filter',
    (WidgetTester tester) async {
      final harness = await FlexTestHarness.create();
      await insertExerciseSetFixture(
        harness.database,
        'Bench press',
        reps: 5,
        weight: 50,
      );
      await insertExerciseSetFixture(
        harness.database,
        'Squat',
        reps: 5,
        weight: 100,
      );

      await pumpHistoryPage(tester, harness);
      final searchBar = find.byType(SearchBar);
      final searchField = find.descendant(
        of: searchBar,
        matching: find.byType(EditableText),
      );
      await tester.enterText(searchField, 'Bench');
      await tester.pumpAndSettle();
      expect(find.text('Squat'), findsNothing);

      await tester.longPress(find.text('5 × 50 kg'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear selection'));
      await tester.pumpAndSettle();

      final widget = tester.widget<SearchBar>(searchBar);
      expect(widget.controller?.text, 'Bench');
      expect(find.text('Squat'), findsNothing);
      expect(find.byTooltip('Delete selected'), findsNothing);
    },
  );
  testWidgets('HistoryPage clears category and numeric filters together', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    for (final (name, category, reps) in [
      ('Light bench', 'Chest', 2.0),
      ('Heavy bench', 'Chest', 8.0),
      ('Squat', 'Legs', 10.0),
    ]) {
      await insertExerciseSetFixture(
        harness.database,
        name,
        category: category,
        reps: reps,
        weight: 50,
      );
    }
    await pumpHistoryPage(tester, harness);
    final filter = find.byTooltip('Filter');
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chest').last);
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reps'));
    await tester.pumpAndSettle();
    await tester.enterText(find.bySemanticsLabel('Greater than'), '5');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Heavy bench'), findsOneWidget);
    expect(find.text('Light bench'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    for (final name in ['Light bench', 'Heavy bench', 'Squat']) {
      expect(find.text(name), findsOneWidget);
    }
  });
}
