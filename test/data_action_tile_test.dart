import 'package:flex/data_action_tile.dart';
import 'package:flex/responsive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Data action menu dispatches only the selected action', (
    tester,
  ) async {
    final selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataActionTile(
            icon: Icons.download_outlined,
            label: 'Export data',
            actions: [
              (Icons.insights, 'Graphs', () => selected.add('graphs')),
              (Icons.event, 'Plans', () => selected.add('plans')),
              (Icons.storage, 'Backup', () => selected.add('backup')),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Export data'));
    await tester.pumpAndSettle();
    expect(find.text('Graphs'), findsOneWidget);
    expect(find.text('Plans'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
    await tester.tap(find.text('Plans'));
    await tester.pumpAndSettle();
    expect(selected, ['plans']);
    expect(find.text('Graphs'), findsNothing);
    expect(find.text('Export data'), findsOneWidget);
  });

  testWidgets('Settings action sheet aligns icons with settings rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: ResponsiveSettingsList(
            children: [
              DataActionTile(
                icon: Icons.upload_outlined,
                label: 'Import data',
                actions: [
                  (Icons.insights, 'Graphs', () {}),
                  (Icons.fitness_center, 'Import workout CSV', () {}),
                  (Icons.event, 'Plans', () {}),
                  (Icons.storage, 'Backup', () {}),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final settingsIconLeft = tester
        .getTopLeft(find.byIcon(Icons.upload_outlined))
        .dx;
    await tester.tap(find.text('Import data'));
    await tester.pumpAndSettle();
    for (final icon in [
      Icons.insights,
      Icons.fitness_center,
      Icons.event,
      Icons.storage,
    ]) {
      expect(tester.getTopLeft(find.byIcon(icon)).dx, settingsIconLeft);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dismissing data action menu does not run an action', (
    tester,
  ) async {
    var ran = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataActionTile(
            icon: Icons.delete_outline,
            label: 'Delete records',
            destructive: true,
            actions: [(Icons.insights, 'Graphs', () => ran = true)],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Delete records'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(ran, isFalse);
    expect(find.text('Graphs'), findsNothing);
  });
}
