import 'package:flex/settings/setting_toggle.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flex/database/database.dart';
import 'package:flex/main.dart';
import 'package:material_ui/material_ui.dart';

class SettingChoice<T extends Object> extends StatelessWidget {
  const SettingChoice({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.update,
    this.description,
    this.isExpanded = false,
    this.menuMaxHeight,
    this.searchTerms = const [],
    this.icon,
    this.details = const {},
  });
  final String label;
  final T value;
  final Map<T, String> choices;
  final SettingsCompanion Function(T) update;
  final String? description;
  final bool isExpanded;
  final double? menuMaxHeight;
  final List<String> searchTerms;
  final IconData? icon;
  final Map<T, String> details;

  bool matches(String term) => settingMatches(term, [
    label,
    ?description,
    ...choices.values,
    ...searchTerms,
  ]);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tileTheme = ListTileTheme.of(context);
    final titleStyle =
        tileTheme.titleTextStyle ??
        theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500);
    final valueStyle =
        tileTheme.subtitleTextStyle ??
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final field = DropdownButtonFormField<T>(
      decoration: const InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        contentPadding: EdgeInsets.zero,
      ),
      isDense: false,
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      menuMaxHeight: menuMaxHeight,
      borderRadius: BorderRadius.circular(16),
      icon: Icon(Icons.expand_more_rounded, color: colors.onSurfaceVariant),
      selectedItemBuilder: (context) => [
        for (final entry in choices.entries)
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: titleStyle),
              const SizedBox(height: 2),
              Text(
                entry.value,
                style: valueStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
      ],
      items: [
        for (final entry in choices.entries)
          DropdownMenuItem(
            value: entry.key,
            child: switch (details[entry.key]) {
              final detail? => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.value),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              _ => Text(entry.value),
            },
          ),
      ],
      onChanged: (value) => db.settings.update().write(update(value!)),
    );
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: colors.onSurfaceVariant),
            const SizedBox(width: 16),
          ],
          Expanded(child: field),
        ],
      ),
    );
    return description == null
        ? row
        : Tooltip(message: description!, child: row);
  }
}

List<Widget> matchingChoices(String term, List<SettingChoice> choices) =>
    choices.where((choice) => choice.matches(term)).toList();
