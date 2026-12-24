import 'package:drift/drift.dart' hide isNull;
import 'package:flex/database/database.dart';
import 'package:flex/about_page.dart';
import 'package:flex/settings/settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

Future<FlexTestHarness> render(
  WidgetTester tester, {
  Locale? locale,
  Size? surfaceSize,
  TextScaler? textScaler,
}) async {
  final harness = await FlexTestHarness.create();
  await harness.pump(
    tester,
    const SettingsPage(),
    locale: locale,
    surfaceSize: surfaceSize,
    textScaler: textScaler,
  );
  await tester.pumpAndSettle();
  return harness;
}

void main() {
  for (final width in [320.0, 1200.0]) {
    testWidgets('Settings navigation works at width $width', (tester) async {
      await render(
        tester,
        surfaceSize: Size(width, 900),
        textScaler: const TextScaler.linear(1.5),
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Workouts'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.text('Workouts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Workouts'));
      await tester.pumpAndSettle();
      expect(find.text('Show body weight'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [390.0, 1200.0]) {
    testWidgets('Settings categories are alphabetical at width $width', (
      tester,
    ) async {
      await render(tester, surfaceSize: Size(width, 1000));
      final labels = tester
          .widgetList<ListTile>(find.byType(ListTile))
          .map((tile) => (tile.title as Text).data);
      expect(labels, [
        'Appearance',
        'Data management',
        'Formats',
        'Graphs',
        'Plans',
        'Tabs',
        'Timers',
        'Workouts',
      ]);
    });
  }

  testWidgets('New Zealand branding stays out of phone settings', (
    WidgetTester tester,
  ) async {
    await render(tester, surfaceSize: const Size(390, 844));
    expect(find.byKey(const Key('made-in-new-zealand-branding')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New Zealand branding stays out of desktop settings', (
    WidgetTester tester,
  ) async {
    await render(tester, surfaceSize: const Size(1200, 900));
    expect(find.byKey(const Key('made-in-new-zealand-branding')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('About page shows New Zealand branding beneath the app icon', (
    WidgetTester tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.pump(tester, const AboutPage());
    await tester.pumpAndSettle();

    final badge = find.byKey(const Key('made-in-new-zealand-branding'));
    expect(badge, findsOneWidget);
    expect(
      find.descendant(
        of: badge,
        matching: find.byKey(const Key('new-zealand-outline')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: badge, matching: find.byIcon(Icons.public)),
      findsNothing,
    );

    expect(
      tester.getRect(badge).top,
      greaterThan(tester.getRect(find.byType(Image).first).bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage searches', (WidgetTester tester) async {
    await render(tester);
    expect(find.text('Settings'), findsOne);
    expect(find.text('Search...'), findsOne);

    await tester.enterText(find.bySemanticsLabel('Search...'), 'Show units');
    await tester.pumpAndSettle();

    expect(find.textContaining('Appearance'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Show units'), findsOne);
  });

  testWidgets('Plan settings fields reflect database changes while open', (
    tester,
  ) async {
    final harness = await render(tester, surfaceSize: const Size(1200, 900));
    await tester.tap(find.text('Plans'));
    await tester.pumpAndSettle();

    await harness.database.settings.update().write(
      const SettingsCompanion(maxSets: Value(12), warmupSets: Value(4)),
    );
    await tester.pumpAndSettle();

    final values = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller?.text);
    expect(values, containsAll(['12', '4']));
  });

  testWidgets('Settings search finds 1RM and backup actions', (tester) async {
    await render(tester);
    final search = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(EditableText),
    );

    await tester.enterText(search, '1RM');
    await tester.pumpAndSettle();
    expect(find.text('Default graph metric'), findsOneWidget);

    await tester.enterText(search, 'manual backup');
    await tester.pumpAndSettle();
    expect(find.text('Export data'), findsOneWidget);

    await tester.enterText(search, 'restore');
    await tester.pumpAndSettle();
    expect(find.text('Import data'), findsOneWidget);
  });

  testWidgets('Settings search matches selectable values', (tester) async {
    await render(tester);
    final search = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(EditableText),
    );

    await tester.enterText(search, 'reorder');
    await tester.pumpAndSettle();
    expect(find.textContaining('Plan trailing display'), findsOneWidget);

    await tester.enterText(search, 'ratio');
    await tester.pumpAndSettle();
    expect(find.textContaining('Plan trailing display'), findsOneWidget);

    await tester.enterText(search, 'outlined');
    await tester.pumpAndSettle();
    expect(find.textContaining('Input style'), findsWidgets);

    await tester.enterText(search, 'bottom');
    await tester.pumpAndSettle();
    expect(find.textContaining('Progress bar position'), findsOneWidget);

    await tester.enterText(search, 'dd.MM.yy');
    await tester.pumpAndSettle();
    expect(find.textContaining('Short date format'), findsOneWidget);

    await tester.enterText(search, '100');
    await tester.pumpAndSettle();
    expect(find.text('Default graph limit'), findsOneWidget);
  });

  testWidgets('Graph settings have their own category', (
    WidgetTester tester,
  ) async {
    await render(tester, surfaceSize: const Size(800, 900));
    await tester.tap(find.text('Graphs'));
    await tester.pumpAndSettle();

    expect(find.text('Peek graph'), findsOneWidget);
    expect(find.text('Default graph metric'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chart shading'), 200);
    expect(find.text('Chart shading'), findsOneWidget);
  });

  testWidgets('Sets per exercise flags out of range values', (tester) async {
    final harness = await render(tester, surfaceSize: const Size(800, 900));
    await tester.tap(find.text('Plans'));
    await tester.pumpAndSettle();

    final field = find.widgetWithText(TextField, 'Sets per exercise (max: 20)');
    await tester.enterText(field, '25');
    await tester.pumpAndSettle();
    expect(find.text('Invalid number'), findsOneWidget);
    final saved = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(saved.maxSets, isNot(25));

    await tester.enterText(field, '5');
    await tester.pumpAndSettle();
    expect(find.text('Invalid number'), findsNothing);
    final updated = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(updated.maxSets, 5);
  });

  testWidgets('Rest duration retains rapid edits to both fields', (
    tester,
  ) async {
    final harness = await render(tester);
    await tester.enterText(find.bySemanticsLabel('Search...'), 'Rest minutes');
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    final minutes = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Rest minutes',
    );
    final seconds = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Seconds',
    );
    expect(fields, findsWidgets);
    await tester.enterText(minutes, '2');
    await tester.enterText(seconds, '17');
    await tester.pumpAndSettle();
    final settings = await harness.database.settings.select().getSingle();
    expect(settings.timerDuration, 137000);
  });

  testWidgets('Plan warmup setting displays an actual zero', (
    WidgetTester tester,
  ) async {
    await render(tester);
    await tester.enterText(find.bySemanticsLabel('Search...'), 'Warmup sets');
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Warmup sets',
      ),
    );
    expect(field.controller?.text, '0');
    expect(field.decoration?.hintText, isNull);
  });

  testWidgets('SettingsPage changes theme', (WidgetTester tester) async {
    await render(tester);

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(find.text('Light'), findsOne);
  });

  testWidgets('Theme mode labels stay on one line on a narrow phone', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      surfaceSize: const Size(360, 800),
      textScaler: const TextScaler.linear(1.3),
    );

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();

    final lineHeight = tester.getSize(find.text('Dark')).height;
    for (final label in ['System', 'Dark', 'Light']) {
      expect(tester.getSize(find.text(label)).height, lineHeight);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Theme swatches and custom hex colour persist', (
    WidgetTester tester,
  ) async {
    final harness = await render(tester, surfaceSize: const Size(390, 844));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();

    final blue = const Color(0xFF1976D2);
    final blueSwatch = find.byKey(Key('theme-color-${blue.toARGB32()}'));
    await tester.ensureVisible(blueSwatch);
    await tester.tap(blueSwatch);
    await tester.pumpAndSettle();

    var settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.seedColor, blue.toARGB32());

    final custom = find.byKey(const Key('theme-color-custom'));
    await tester.ensureVisible(custom);
    await tester.tap(custom);
    await tester.pumpAndSettle();
    expect(find.text('Custom colour'), findsWidgets);

    final hexField = find.byKey(const Key('theme-hex-field'));
    await tester.enterText(hexField, '#12345');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('theme-color-save')))
          .onPressed,
      isNull,
    );

    await tester.enterText(hexField, '#12AB34');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme-color-save')));
    await tester.pumpAndSettle();

    settings = await (harness.database.settings.select()..limit(1)).getSingle();
    expect(settings.seedColor, 0xFF12AB34);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelling a custom theme colour keeps the saved seed', (
    WidgetTester tester,
  ) async {
    final harness = await render(tester, surfaceSize: const Size(390, 844));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final custom = find.byKey(const Key('theme-color-custom'));
    await tester.ensureVisible(custom);
    await tester.tap(custom);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('theme-hex-field')), '#101010');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.seedColor, Colors.deepPurple.toARGB32());
  });

  testWidgets('SettingsPage searches and persists language', (
    WidgetTester tester,
  ) async {
    final harness = await render(tester);

    await tester.enterText(find.bySemanticsLabel('Search...'), 'Language');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('language-setting-dropdown')), findsOneWidget);
    expect(find.text('Español'), findsNothing);

    await tester.tap(find.byKey(const Key('language-setting-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    var settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.localeOverride, 'en');

    await tester.tap(find.byKey(const Key('language-setting-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System default').last);
    await tester.pumpAndSettle();

    settings = await (harness.database.settings.select()..limit(1)).getSingle();
    expect(settings.localeOverride, isNull);
  });

  testWidgets('SettingsPage renders German at narrow scaled layout', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('de'),
      surfaceSize: const Size(320, 640),
      textScaler: const TextScaler.linear(1.5),
    );

    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Suchen...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.bySemanticsLabel('Suchen...'), 'Sprache');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('language-setting-dropdown')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage renders German at desktop width', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('de'),
      surfaceSize: const Size(1200, 800),
    );

    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Suchen...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage renders Polish at narrow scaled layout', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('pl'),
      surfaceSize: const Size(320, 640),
      textScaler: const TextScaler.linear(1.5),
    );

    expect(find.text('Ustawienia'), findsOneWidget);
    expect(find.text('Szukaj...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.bySemanticsLabel('Szukaj...'), 'Język');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('language-setting-dropdown')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage renders Polish at desktop width', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('pl'),
      surfaceSize: const Size(1200, 800),
    );

    expect(find.text('Ustawienia'), findsOneWidget);
    expect(find.text('Szukaj...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage renders Japanese at narrow scaled layout', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('ja'),
      surfaceSize: const Size(320, 640),
      textScaler: const TextScaler.linear(1.5),
    );

    expect(find.text('設定'), findsOneWidget);
    expect(find.text('検索...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.bySemanticsLabel('検索...'), '言語');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('language-setting-dropdown')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage renders Japanese at desktop width', (
    WidgetTester tester,
  ) async {
    await render(
      tester,
      locale: const Locale('ja'),
      surfaceSize: const Size(1200, 800),
    );

    expect(find.text('設定'), findsOneWidget);
    expect(find.text('検索...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage shows images', (WidgetTester tester) async {
    final harness = await FlexTestHarness.create();
    await harness.database.settings.update().write(
      const SettingsCompanion(showImages: Value(false)),
    );
    await harness.pump(tester, const SettingsPage());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show images'));
    await tester.pumpAndSettle();

    final settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.showImages, equals(true));
  });
}
