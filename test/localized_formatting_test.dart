import 'package:flex/constants.dart';
import 'package:flex/l10n/generated/app_localizations.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget formattingApp(Locale locale, String Function(BuildContext) value) =>
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(builder: (context) => Text(value(context))),
    );

void main() {
  testWidgets('formats decimal values using the active locale', (tester) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => formatDisplayNumber(context, 1234.5),
      ),
    );

    expect(find.text('1.234,5'), findsOneWidget);
  });

  testWidgets('keeps cached number precision settings independent', (
    tester,
  ) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('en'),
        (context) =>
            '${formatDisplayNumber(context, 12.345, maxDigits: 0)}|'
            '${formatDisplayNumber(context, 12.345, maxDigits: 2)}',
      ),
    );

    expect(find.text('12|12.35'), findsOneWidget);
  });

  testWidgets('parses localized decimal input using the active locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => '${parseDisplayNumber(context, '1.234,5')}',
      ),
    );

    expect(find.text('1234.5'), findsOneWidget);
  });

  testWidgets('keeps normalized decimal input parse-safe in any locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => '${parseDisplayNumber(context, '12.5')}',
      ),
    );

    expect(find.text('12.5'), findsOneWidget);
  });

  testWidgets('formats editable decimals using the active locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => formatEditableNumber(context, 12.5),
      ),
    );

    expect(find.text('12,5'), findsOneWidget);
  });

  testWidgets('formats weight without changing its stored numeric value', (
    tester,
  ) async {
    const storedWeight = 1234.5;
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) =>
            '${formatDisplayNumber(context, storedWeight)} ${displayMeasurementUnit(context.l10n, 'kg')}|$storedWeight',
      ),
    );

    expect(find.text('1.234,5 kg|1234.5'), findsOneWidget);
  });

  testWidgets('formats distance without changing its stored numeric value', (
    tester,
  ) async {
    const storedDistance = 12.5;
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) =>
            '${formatDisplayNumber(context, storedDistance)} ${displayMeasurementUnit(context.l10n, 'km')}|$storedDistance',
      ),
    );

    expect(find.text('12,5 km|12.5'), findsOneWidget);
  });

  testWidgets('formats percentages using the active locale', (tester) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => formatDisplayPercent(context, 0.125),
      ),
    );

    final text = tester.widget<Text>(find.byType(Text)).data!;
    expect(text, contains('12,5'));
    expect(text, contains('%'));
  });

  testWidgets('formats dates using localized month names', (tester) async {
    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) =>
            formatDisplayDate(context, DateTime(2026, 9, 18), 'd MMMM yyyy'),
      ),
    );

    final text = tester.widget<Text>(find.byType(Text)).data!;
    expect(text, contains('September'));
    expect(text, contains('2026'));
  });

  testWidgets('formats relative times in the active locale', (tester) async {
    final fiveMinutesAgo = DateTime.now().subtract(const Duration(minutes: 5));

    await tester.pumpWidget(
      formattingApp(
        const Locale('de'),
        (context) => formatRelativeTime(context, fiveMinutesAgo),
      ),
    );

    expect(find.textContaining('vor 5 Minuten'), findsOneWidget);
  });

  testWidgets('counts calendar days, not 24 hour blocks', (tester) async {
    final now = DateTime.now();
    // Two calendar days ago, but under 48 hours elapsed.
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2, 23, 59);

    await tester.pumpWidget(
      formattingApp(
        const Locale('en'),
        (context) => formatRelativeTime(context, twoDaysAgo),
      ),
    );

    expect(find.textContaining('2 days ago'), findsOneWidget);
  });

  testWidgets('relative time falls back to the right regional catalog', (
    tester,
  ) async {
    // Portuguese falls back to Brazilian Portuguese, unsupported Chinese
    // regions to Simplified Chinese, and Taiwan keeps Traditional Chinese.
    for (final (locale, minutesAgo, expected) in const [
      (Locale('pt', 'PT'), 5, 'há 5 minutos'),
      (Locale('zh', 'HK'), 1, '约1分钟 前'),
      (Locale('zh', 'TW'), 1, '約1分鐘 前'),
    ]) {
      final time = DateTime.now().subtract(Duration(minutes: minutesAgo));

      await tester.pumpWidget(
        formattingApp(locale, (context) => formatRelativeTime(context, time)),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining(expected),
        findsOneWidget,
        reason: locale.toString(),
      );
    }
  });
}
