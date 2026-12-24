import 'package:drift/drift.dart';
import 'package:flex/bottom_nav.dart';
import 'package:flex/sets/history_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/support/fixtures.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('HistoryList', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);

    await harness.pump(
      tester,
      Scaffold(
        body: HistoryList(
          scroll: scroll,
          sets: [
            exerciseSetModelFixture(
              id: 1,
              bodyWeight: 54,
              duration: 8,
              distance: 9,
            ),
          ],
          onNext: () {},
          onSelect: (value) {},
          selected: const {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bench press'), findsOne);
    expect(find.text('2 × 3 kg'), findsOne);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding! as EdgeInsets).top, 0);
    expect((list.padding! as EdgeInsets).bottom, fabListPadding);
  });

  testWidgets('keeps leading avatar visible while selected', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      testSettings(showImages: true),
    );
    final scroll = ScrollController();
    addTearDown(scroll.dispose);

    await harness.pump(
      tester,
      Scaffold(
        body: HistoryList(
          scroll: scroll,
          sets: [exerciseSetModelFixture(id: 1)],
          onNext: () {},
          onSelect: (value) {},
          selected: const {1},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('B'), findsOne);
  });
}
