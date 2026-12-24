import 'package:flex/settings/setting_toggle.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/settings/category_management_page.dart';
import 'package:flex/platform_page_route.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsSection> getWorkoutSettings(
  BuildContext context,
  String term,
  Setting settings,
) {
  final l10n = context.l10n;
  bool matches(Iterable<String> values) => settingMatches(term, values);
  return [
    SettingsSection(
      children: [
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.showBodyWeight,
            description: l10n.showBodyWeightDescription,
            showDescription: true,
            value: settings.showBodyWeight,
            icon: Icons.monitor_weight,
            outlinedIcon: Icons.monitor_weight_outlined,
            update: (value) => SettingsCompanion(showBodyWeight: Value(value)),
          ),
          SettingToggle(
            label: l10n.showCategories,
            description: l10n.showCategoriesDescription,
            showDescription: true,
            value: settings.showCategories,
            icon: Icons.category,
            outlinedIcon: Icons.category_outlined,
            update: (value) => SettingsCompanion(showCategories: Value(value)),
          ),
        ]),
        if (matches([l10n.manageCategories, l10n.manageCategoriesDescription]))
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.manageCategories),
            subtitle: Text(l10n.manageCategoriesDescription),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              FlexPageRoute(builder: (_) => const CategoryManagementPage()),
            ),
          ),
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.showNotes,
            description: l10n.showNotesDescription,
            showDescription: true,
            value: settings.showNotes,
            icon: Icons.note_alt,
            outlinedIcon: Icons.note_alt_outlined,
            update: (value) => SettingsCompanion(showNotes: Value(value)),
          ),
        ]),
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.recordNotifications,
            description: l10n.recordNotificationsDescription,
            showDescription: true,
            value: settings.notifications,
            icon: Icons.emoji_events,
            outlinedIcon: Icons.emoji_events_outlined,
            update: (value) => SettingsCompanion(notifications: Value(value)),
          ),
        ]),
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.durationEstimation,
            description: l10n.durationEstimationDescription,
            showDescription: true,
            value: settings.durationEstimation,
            icon: Icons.schedule,
            outlinedIcon: Icons.schedule_outlined,
            update: (value) =>
                SettingsCompanion(durationEstimation: Value(value)),
          ),
        ]),
      ],
    ),
    SettingsSection(
      title: l10n.navHistory,
      children: [
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.groupHistory,
            description: l10n.groupHistoryDescription,
            showDescription: true,
            value: settings.groupHistory,
            icon: Icons.view_agenda,
            outlinedIcon: Icons.view_agenda_outlined,
            update: (value) => SettingsCompanion(groupHistory: Value(value)),
          ),
          SettingToggle(
            label: l10n.showUnits,
            description: l10n.showUnitsDescription,
            showDescription: true,
            value: settings.showUnits,
            icon: Icons.scale,
            outlinedIcon: Icons.scale_outlined,
            update: (value) => SettingsCompanion(showUnits: Value(value)),
          ),
        ]),
      ],
    ),
  ];
}
