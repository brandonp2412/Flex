import 'package:drift/drift.dart' hide Column;
import 'package:flex/database/database.dart';
import 'package:flex/graph/graph_curve_settings.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/settings/setting_choice.dart';
import 'package:flex/settings/setting_toggle.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsSection> getGraphSettings(
  BuildContext context,
  String term,
  Setting settings,
) {
  final l10n = context.l10n;
  bool matches(Iterable<String> values) => settingMatches(term, values);
  return [
    SettingsSection(
      children: matchingToggles(term, [
        SettingToggle(
          label: l10n.peekGraph,
          description: l10n.peekGraphDescription,
          value: settings.peekGraph,
          icon: Icons.visibility,
          outlinedIcon: Icons.visibility_outlined,
          update: (value) => SettingsCompanion(peekGraph: Value(value)),
        ),
        SettingToggle(
          label: l10n.showGlobalProgress,
          description: l10n.showGlobalProgressDescription,
          value: settings.showGlobalProgress,
          icon: Icons.public,
          outlinedIcon: Icons.public_outlined,
          update: (value) =>
              SettingsCompanion(showGlobalProgress: Value(value)),
        ),
      ]),
    ),
    SettingsSection(
      children: [
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.showGraphXAxisToggle,
            description: l10n.showGraphXAxisToggleDescription,
            showDescription: true,
            value: settings.showGraphXAxis,
            icon: Icons.show_chart,
            outlinedIcon: Icons.show_chart_outlined,
            update: (value) => SettingsCompanion(showGraphXAxis: Value(value)),
          ),
          SettingToggle(
            label: l10n.showGraphLimit,
            description: l10n.showGraphLimitDescription,
            showDescription: true,
            value: settings.showGraphLimit,
            icon: Icons.tune,
            outlinedIcon: Icons.tune_outlined,
            update: (value) => SettingsCompanion(showGraphLimit: Value(value)),
          ),
        ]),
        ...matchingChoices(term, [
          SettingChoice<String>(
            label: l10n.defaultGraphMetric,
            icon: Icons.query_stats,
            searchTerms: ['1RM'],
            value: settings.defaultGraphMetric,
            choices: {
              'bestWeight': l10n.bestWeight,
              'bestReps': l10n.bestReps,
              'oneRepMax': l10n.oneRepMax,
              'volume': l10n.volume,
              'pace': l10n.paceCardio,
              'distance': l10n.distanceCardio,
            },
            update: (value) =>
                SettingsCompanion(defaultGraphMetric: Value(value)),
          ),
          SettingChoice<String>(
            label: l10n.defaultGraphPeriod,
            icon: Icons.date_range_outlined,
            value: settings.defaultGraphPeriod,
            choices: {
              'day': l10n.daily,
              'week': l10n.weekly,
              'month': l10n.monthly,
              'year': l10n.yearly,
            },
            update: (value) =>
                SettingsCompanion(defaultGraphPeriod: Value(value)),
          ),
          SettingChoice<int>(
            label: l10n.defaultGraphLimit,
            icon: Icons.filter_list,
            value: settings.defaultGraphLimit,
            choices: {
              for (final n in [10, 20, 30, 50, 100, 200]) n: n.toString(),
            },
            update: (value) =>
                SettingsCompanion(defaultGraphLimit: Value(value)),
          ),
        ]),
        ...matchingToggles(term, [
          SettingToggle(
            label: l10n.defaultTimeBasedXAxis,
            description: l10n.defaultTimeBasedXAxisDescription,
            showDescription: true,
            value: settings.defaultGraphTimeBasedXAxis,
            icon: Icons.timeline,
            outlinedIcon: Icons.timeline_outlined,
            update: (value) =>
                SettingsCompanion(defaultGraphTimeBasedXAxis: Value(value)),
          ),
        ]),
      ],
    ),
    SettingsSection(
      children: [
        if (matches([
          l10n.chartGridlines,
          l10n.chartShading,
          l10n.curveLineGraphs,
          l10n.curveLineGraphsDescription,
          l10n.curveSmoothness,
        ]))
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GraphCurveSettings(showPreview: true),
          ),
      ],
    ),
  ];
}
