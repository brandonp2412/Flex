import 'package:drift/drift.dart' hide Column;
import 'package:flex/database/database.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/error_state.dart';
import 'package:flex/main.dart';
import 'package:flex/settings/settings_section.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flex/duration_input.dart';

class CustomTimerSettings extends StatefulWidget {
  const CustomTimerSettings({super.key});

  @override
  State<CustomTimerSettings> createState() => _CustomTimerSettingsState();
}

class _CustomTimerSettingsState extends State<CustomTimerSettings> {
  late final _exercises =
      (db.exercises.select()
            ..where(
              (exercise) =>
                  exercise.defaultRestDurationMs.isNotNull() &
                  exercise.archived.equals(false),
            )
            ..orderBy([(exercise) => OrderingTerm.asc(exercise.name)]))
          .watch();

  Widget _buildPerExerciseSection(List<Exercise> exercises) {
    final theme = Theme.of(context);
    return SettingsSection(
      title: context.l10n.perExerciseRestTimes,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            context.l10n.perExerciseRestTimesDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final (index, exercise) in exercises.indexed) ...[
          if (index > 0) const Divider(indent: 16, endIndent: 16),
          _ExerciseTimerField(key: ValueKey(exercise.id), exercise: exercise),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _exercises,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const AppErrorState();
      final exercises = snapshot.data;
      return exercises == null || exercises.isEmpty
          ? const SizedBox.shrink()
          : _buildPerExerciseSection(exercises);
    },
  );
}

class _ExerciseTimerField extends StatelessWidget {
  const _ExerciseTimerField({super.key, required this.exercise});

  final Exercise exercise;

  Future<void> _update(Duration duration) =>
      (db.exercises.update()..where((row) => row.id.equals(exercise.id))).write(
        ExercisesCompanion(
          defaultRestDurationMs: Value(
            duration > Duration.zero ? duration.inMilliseconds : null,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.name,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _update(Duration.zero),
                tooltip: context.l10n.removeCustomTimer,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DurationSettingsFields(
              duration: Duration(milliseconds: exercise.defaultRestDurationMs!),
              minutesLabel: context.l10n.minutesLabel,
              gap: 16,
              onChanged: _update,
            ),
          ),
        ],
      ),
    );
  }
}
