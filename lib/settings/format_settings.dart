import 'package:flex/settings/setting_choice.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:drift/drift.dart';
import 'package:flex/constants.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/utils.dart';
import 'package:material_ui/material_ui.dart';

final List<String> long = [
  'timeago',
  'dd/MM/yy',
  'dd/MM/yy h:mm a',
  'dd/MM/yy H:mm',
  'dd.MM.yyyy H:mm',
  'EEE h:mm a',
  'yyyy-MM-dd',
  'yyyy-MM-dd h:mm a',
  'yyyy-MM-dd H:mm',
  'yyyy.MM.dd',
  'yyyy.MM.dd h:mm a',
  'yyyy.MM.dd H:mm',
  'MMM d (EEE) h:mm a',
  'EEE, dd.MM.yyyy H:mm',
];

final List<String> short = [
  'd/M/yy',
  'M/d/yy',
  'd-M-yy',
  'M-d-yy',
  'd.M.yy',
  'M.d.yy',
  'dd.MM.yy',
];

List<SettingsSection> getFormatSettings(
  BuildContext context,
  String term,
  Setting settings,
) {
  final l10n = context.l10n;
  final now = DateTime.now();
  final sample = DateTime(now.year, 1, 25, 15, 45);
  String longExample(String pattern) => pattern == 'timeago'
      ? formatRelativeTime(context, now.subtract(const Duration(hours: 2)))
      : formatDisplayDate(context, sample, pattern);
  return [
    SettingsSection(
      children: matchingChoices(term, [
        SettingChoice<String>(
          label: l10n.strengthUnit,
          icon: Icons.fitness_center,
          value: settings.strengthUnit,
          choices: {'last-entry': l10n.lastEntry, ...strengthUnitLabels(l10n)},
          isExpanded: true,
          update: (value) => SettingsCompanion(strengthUnit: Value(value)),
        ),
        SettingChoice<String>(
          label: l10n.cardioUnit,
          icon: Icons.directions_run,
          value: settings.cardioUnit,
          choices: {'last-entry': l10n.lastEntry, ...cardioUnitLabels(l10n)},
          isExpanded: true,
          update: (value) => SettingsCompanion(cardioUnit: Value(value)),
        ),
      ]),
    ),
    SettingsSection(
      children: matchingChoices(term, [
        SettingChoice<String>(
          label: l10n.longDateFormat,
          icon: Icons.event_note_outlined,
          value: settings.longDateFormat,
          choices: {for (final value in long) value: longExample(value)},
          details: {
            for (final value in long)
              if (value != 'timeago') value: value,
          },
          searchTerms: long,
          description: l10n.longDateFormatDescription,
          isExpanded: true,
          menuMaxHeight: 300,
          update: (value) => SettingsCompanion(longDateFormat: Value(value)),
        ),
        SettingChoice<String>(
          icon: Icons.today_outlined,
          label: l10n.shortDateFormat,
          value: settings.shortDateFormat,
          choices: {
            for (final value in short)
              value: formatDisplayDate(context, sample, value),
          },
          details: {for (final value in short) value: value},
          searchTerms: short,
          description: l10n.shortDateFormatDescription,
          isExpanded: true,
          update: (value) => SettingsCompanion(shortDateFormat: Value(value)),
        ),
      ]),
    ),
  ];
}
