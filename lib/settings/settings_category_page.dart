import 'package:flutter/foundation.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/responsive.dart';
import 'package:flex/settings/appearance_settings.dart';
import 'package:flex/settings/custom_timer_settings.dart';
import 'package:flex/settings/data_settings.dart';
import 'package:flex/settings/format_settings.dart';
import 'package:flex/settings/graph_settings.dart';
import 'package:flex/settings/plan_settings.dart';
import 'package:flex/settings/settings_category.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:flex/audio/safe_audio_player.dart';
import 'package:flex/settings/timer_settings.dart';
import 'package:flex/settings/workout_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

export 'package:flex/settings/settings_category.dart';
export 'package:flex/settings/settings_section.dart';

List<Widget> settingsSections(
  BuildContext context,
  SettingsCategory category,
  Setting settings,
  SafeAudioPlayer player, {
  String? search,
}) {
  final term = search ?? '';
  return switch (category) {
    SettingsCategory.appearance => getAppearanceSettings(
      context,
      term,
      settings,
    ),
    SettingsCategory.formats => getFormatSettings(context, term, settings),
    SettingsCategory.graphs => getGraphSettings(context, term, settings),
    SettingsCategory.workouts => getWorkoutSettings(context, term, settings),
    SettingsCategory.plans => getPlanSettings(context, term, settings),
    SettingsCategory.data => getDataSettings(term, settings, context),
    SettingsCategory.tabs => const [],
    SettingsCategory.timers =>
      player.enabled
          ? [
              ...getTimerSettings(term, settings, player, context),
              if (search == null) const CustomTimerSettings(),
            ]
          : [
              if (search == null)
                SettingsSection(
                  children: [
                    ListTile(
                      title: Text(
                        context.l10n.timerSettings,
                        textAlign: TextAlign.start,
                      ),
                      subtitle: Text(
                        context.l10n.audioFeaturesUnavailable,
                        textAlign: TextAlign.start,
                      ),
                    ),
                  ],
                ),
            ],
  };
}

List<Widget> settingsSearchResults(
  BuildContext context,
  Setting settings,
  SafeAudioPlayer player,
  String search,
) => [
  for (final category in SettingsCategory.values)
    ..._categoryResults(
      category.presentation(context).$2,
      settingsSections(context, category, settings, player, search: search)
          .whereType<SettingsSection>()
          .where((section) => section.children.isNotEmpty),
    ),
];

List<SettingsSection> _categoryResults(
  String category,
  Iterable<SettingsSection> sections,
) => [
  SettingsSection(
    title: category,
    children: [
      for (final section in sections)
        if (section.title == null || section.title == category)
          ...section.children,
    ],
  ),
  for (final section in sections)
    if (section.title case final title? when title != category)
      SettingsSection(title: '$category · $title', children: section.children),
].where((section) => section.children.isNotEmpty).toList();

class SettingsCategoryPage extends StatefulWidget {
  const SettingsCategoryPage(this.category, {super.key});
  final SettingsCategory category;

  @override
  State<SettingsCategoryPage> createState() => _SettingsCategoryPageState();
}

class _SettingsCategoryPageState extends State<SettingsCategoryPage> {
  final _player = SafeAudioPlayer(enabled: !kIsWeb);

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    appBar: AppBar(title: Text(widget.category.presentation(context).$2)),
    body: ResponsiveSettingsList(
      grouped: true,
      children: sectionsOrEmpty(
        settingsSections(
          context,
          widget.category,
          context.watch<Setting>(),
          _player,
        ),
      ),
    ),
  );
}
