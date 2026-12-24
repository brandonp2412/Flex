import 'package:flex/settings/setting_toggle.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flex/constants.dart';
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:flex/settings/plan_trailing_preview.dart';
import 'package:flex/utils.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsSection> getPlanSettings(
  BuildContext context,
  String term,
  Setting settings,
) {
  final l10n = context.l10n;
  bool matches(Iterable<String> values) => settingMatches(term, values);
  return [
    SettingsSection(
      children: [
        if (matches([l10n.warmupSets, l10n.warmupSetsDescription]))
          SettingsFieldRow(
            icon: Icons.local_fire_department_outlined,
            child: Tooltip(
              message: l10n.warmupSetsDescription,
              child: _SetCountField(
                key: const ValueKey('warmupSets'),
                value: settings.warmupSets ?? 0,
                label: l10n.warmupSets,
                isValid: (value) => value >= 0,
                onChanged: (value) => db.settings.update().write(
                  SettingsCompanion(warmupSets: Value(value)),
                ),
              ),
            ),
          ),
        if (matches([l10n.setsPerExerciseMax, l10n.setsPerExerciseDescription]))
          SettingsFieldRow(
            icon: Icons.repeat,
            child: Tooltip(
              message: l10n.setsPerExerciseDescription,
              child: _SetCountField(
                key: const ValueKey('maxSets'),
                value: settings.maxSets,
                label: l10n.setsPerExerciseMax,
                isValid: (value) => value > 0 && value <= 20,
                onChanged: (value) => db.settings.update().write(
                  SettingsCompanion(maxSets: Value(value)),
                ),
              ),
            ),
          ),
      ],
    ),
    SettingsSection(
      title: l10n.planTrailingDisplay,
      children: [
        if (matches([
          l10n.planTrailingDisplay,
          l10n.planTrailingDisplayDescription,
          l10n.countLabel,
          l10n.ratioLabel,
          l10n.reorder,
          l10n.none,
          ...PlanTrailing.values.map((value) => value.name),
          '%',
        ]))
          Padding(
            padding: settingsBlockPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    final current = PlanTrailing.values.byName(
                      settings.planTrailing.replaceFirst('PlanTrailing.', ''),
                    );
                    void save(PlanTrailing v) => db.settings.update().write(
                      SettingsCompanion(planTrailing: Value(v.toString())),
                    );
                    final options = [
                      (PlanTrailing.count, l10n.countLabel, Icons.tag),
                      (PlanTrailing.percent, '%', Icons.percent),
                      (
                        PlanTrailing.ratio,
                        l10n.ratioLabel,
                        Icons.format_list_numbered,
                      ),
                      (PlanTrailing.reorder, l10n.reorder, Icons.menu),
                      (PlanTrailing.none, l10n.none, Icons.block),
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tooltip(
                          message: l10n.planTrailingDisplayDescription,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final (value, label, icon) in options)
                                ChoiceChip(
                                  avatar: current == value || label == '%'
                                      ? null
                                      : Icon(icon, size: 18),
                                  label: Text(label),
                                  selected: current == value,
                                  onSelected: (_) => save(value),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        PlanTrailingPreview(trailing: current),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    ),
  ];
}

class _SetCountField extends StatefulWidget {
  const _SetCountField({
    super.key,
    required this.value,
    required this.label,
    required this.isValid,
    required this.onChanged,
  });

  final int value;
  final String label;
  final bool Function(int) isValid;
  final ValueChanged<int> onChanged;

  @override
  State<_SetCountField> createState() => _SetCountFieldState();
}

class _SetCountFieldState extends State<_SetCountField> {
  late final _controller = TextEditingController(text: widget.value.toString());
  final _focus = FocusNode();
  bool _invalid = false;

  void _sync() {
    if (!_focus.hasFocus && _invalid) setState(() => _invalid = false);
    if (!_focus.hasFocus && int.tryParse(_controller.text) != widget.value) {
      _controller.text = widget.value.toString();
    }
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_sync);
  }

  @override
  void didUpdateWidget(_SetCountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _sync();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    focusNode: _focus,
    decoration: InputDecoration(
      labelText: widget.label,
      errorText: _invalid ? context.l10n.invalidNumber : null,
    ),
    keyboardType: const TextInputType.numberWithOptions(decimal: false),
    onTap: () => selectAll(_controller),
    onChanged: (text) {
      final parsed = int.tryParse(text);
      final valid = parsed != null && widget.isValid(parsed);
      if (valid) widget.onChanged(parsed);
      if (_invalid == valid) setState(() => _invalid = !valid);
    },
  );

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }
}
