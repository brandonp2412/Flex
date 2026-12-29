import 'package:flex/app_fab.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppFab smoothly collapses and expands when scrolling', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButtonAnimator:
              FloatingActionButtonAnimator.noAnimation,
          floatingActionButton: AppFab(
            onPressed: () {},
            label: const Text('Add'),
            icon: const Icon(Icons.add),
            scroll: scroll,
          ),
          body: ListView(
            controller: scroll,
            children: const [SizedBox(height: 2000)],
          ),
        ),
      ),
    );

    final fab = find.byType(FloatingActionButton);
    final expandedWidth = tester.getSize(fab).width;
    expect(expandedWidth, greaterThan(56));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      1,
    );

    scroll.jumpTo(300);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final intermediateWidth = tester.getSize(fab).width;
    await tester.pumpAndSettle();
    final collapsedWidth = tester.getSize(fab).width;
    expect(collapsedWidth, 56);

    expect(intermediateWidth, greaterThan(collapsedWidth));
    expect(intermediateWidth, lessThan(expandedWidth));

    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getSize(fab).width, expandedWidth);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('AppFab keeps its padding around $locale labels', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(locale);
      for (final label in [
        l10n.actionSave,
        l10n.actionAdd,
        l10n.actionConfirm,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              floatingActionButtonAnimator:
                  FloatingActionButtonAnimator.noAnimation,
              floatingActionButton: AppFab(
                onPressed: () {},
                label: Text(label),
                icon: const Icon(Icons.save),
              ),
            ),
          ),
        );

        final fab = tester.getRect(find.byType(FloatingActionButton));
        expect(
          tester.getRect(find.byIcon(Icons.save)).left - fab.left,
          greaterThanOrEqualTo(16),
        );
        expect(
          fab.right - tester.getRect(find.text(label)).right,
          greaterThanOrEqualTo(20),
        );
        expect(fab.width, greaterThanOrEqualTo(100));
      }
    });
  }

  testWidgets('FAB on a non-resizing page stays put when keyboard closes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          floatingActionButtonAnimator:
              FloatingActionButtonAnimator.noAnimation,
          floatingActionButton: AppFab(
            onPressed: () {},
            label: const Text('Add'),
            icon: const Icon(Icons.add),
          ),
        ),
      ),
    );
    final fab = find.byType(FloatingActionButton);
    final top = tester.getTopLeft(fab).dy;

    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(tester.getTopLeft(fab).dy, top);

    tester.view.viewInsets = FakeViewPadding.zero;
    tester.view.padding = const FakeViewPadding(bottom: 24);
    await tester.pump();
    expect(tester.getTopLeft(fab).dy, top);
  });
}
