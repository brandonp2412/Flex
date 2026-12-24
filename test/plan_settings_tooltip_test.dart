import 'package:flex/settings/settings_category_page.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('plan trailing tooltip does not wrap the plan preview', (
    tester,
  ) async {
    final harness = await FlexTestHarness.create();
    const locale = Locale('en');
    final l10n = lookupAppLocalizations(locale);

    await harness.pump(
      tester,
      const SettingsCategoryPage(SettingsCategory.plans),
      locale: locale,
      surfaceSize: const Size(1200, 800),
    );
    await tester.pumpAndSettle();

    final tooltip = find.byTooltip(l10n.planTrailingDisplayDescription);
    expect(tooltip, findsOneWidget);
    expect(find.text(l10n.examplePlanExercises), findsOneWidget);
    expect(
      find.descendant(
        of: tooltip,
        matching: find.text(l10n.examplePlanExercises),
      ),
      findsNothing,
    );
  });
}
