import 'package:drift/drift.dart' hide isNull;
import 'package:flex/database/database.dart';
import 'package:flex/main.dart';
import 'package:flex/no_animation_page_transitions_builder.dart';
import 'package:flex/platform_page_route.dart';
import 'package:flex/settings/settings_category_page.dart';
import 'package:flex/timer/timer_state.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/test_app.dart';

Future<FlexTestHarness> _pumpApp(
  WidgetTester tester, {
  required bool animations,
}) async {
  final harness = await FlexTestHarness.create();
  await harness.database.settings.update().write(
    SettingsCompanion(navigationAnimations: Value(animations)),
  );
  final settings = await (harness.database.settings.select()..limit(1))
      .getSingle();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        StreamProvider<Setting>(
          initialData: settings,
          create: (_) => harness.database.watchSettings(),
        ),
        ChangeNotifierProvider<TimerState>.value(value: harness.timerState),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

NavigatorState _rootNavigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

MaterialApp _themedApp(WidgetTester tester) =>
    tester.widgetList<MaterialApp>(find.byType(MaterialApp)).last;

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  testWidgets('Navigation animations are on by default', (tester) async {
    final harness = await FlexTestHarness.create();
    final settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.navigationAnimations, isTrue);
  });

  testWidgets('Pages push and pop instantly when animations are off', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _pumpApp(tester, animations: false);

    final builder = _themedApp(
      tester,
    ).theme!.pageTransitionsTheme.builders[TargetPlatform.android];
    expect(builder, isA<NoAnimationPageTransitionsBuilder>());

    final route = FlexPageRoute<void>(
      builder: (context) => const Scaffold(body: Text('Pushed page')),
    );
    _rootNavigator(tester).push(route);
    await tester.pump();
    await tester.pump();
    expect(route.animation!.status, AnimationStatus.completed);
    expect(find.text('Pushed page'), findsOneWidget);

    _rootNavigator(tester).pop();
    await tester.pump();
    await tester.pump();
    expect(find.text('Pushed page'), findsNothing);
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Pages still animate when animations are on', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _pumpApp(tester, animations: true);

    final builder = _themedApp(
      tester,
    ).theme!.pageTransitionsTheme.builders[TargetPlatform.android];
    expect(builder, isNot(isA<NoAnimationPageTransitionsBuilder>()));

    final route = FlexPageRoute<void>(
      builder: (context) => const Scaffold(body: Text('Pushed page')),
    );
    _rootNavigator(tester).push(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(route.animation!.status, AnimationStatus.forward);

    await tester.pumpAndSettle();
    _rootNavigator(tester).pop();
    await tester.pumpAndSettle();
    expect(find.text('Pushed page'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Turning the setting off applies without a restart', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final harness = await _pumpApp(tester, animations: true);

    await harness.database.settings.update().write(
      const SettingsCompanion(navigationAnimations: Value(false)),
    );
    await tester.pumpAndSettle();

    final builder = _themedApp(
      tester,
    ).theme!.pageTransitionsTheme.builders[TargetPlatform.android];
    expect(builder, isA<NoAnimationPageTransitionsBuilder>());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Appearance toggle turns navigation animations off', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    await harness.pump(
      tester,
      const SettingsCategoryPage(SettingsCategory.appearance),
    );
    await tester.pumpAndSettle();

    final toggle = find.byKey(const Key('navigation-animations-toggle'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Navigation animations'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    final settings = await (harness.database.settings.select()..limit(1))
        .getSingle();
    expect(settings.navigationAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });
}
