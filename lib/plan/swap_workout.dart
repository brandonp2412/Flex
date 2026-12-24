import 'package:drift/drift.dart' as drift;
import 'package:flex/database/database.dart';
import 'package:flex/database/exercise_catalog.dart';
import 'package:flex/error_state.dart';
import 'package:flex/flex_search_bar.dart';
import 'package:flex/responsive.dart';
import 'package:flex/graph/exercise_editor_page.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/main.dart';
import 'package:flex/platform_page_route.dart';
import 'package:material_ui/material_ui.dart';

class SwapWorkout extends StatefulWidget {
  final int planExerciseId;

  const SwapWorkout({super.key, required this.planExerciseId});

  @override
  State<SwapWorkout> createState() => _SwapWorkoutState();
}

class _SwapWorkoutState extends State<SwapWorkout> {
  late Stream<List<Exercise>> _exercises;
  final TextEditingController _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _searchQuery = '';
  Set<int> _usedIds = const {};

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() {
        _searchQuery = _searchCtrl.text;
      });
    });

    _exercises = watchExerciseCatalog(db);
    _loadUnavailableExercises();
  }

  Future<void> _loadUnavailableExercises() async {
    final source =
        await (db.planExercises.select()
              ..where((row) => row.id.equals(widget.planExerciseId)))
            .getSingle();
    final enabled =
        await (db.planExercises.select()..where(
              (row) =>
                  row.planId.equals(source.planId) & row.enabled.equals(true),
            ))
            .get();

    if (!mounted) return;
    setState(() {
      _usedIds = enabled
          .where((row) => row.id != source.id)
          .map((row) => row.exerciseId)
          .toSet();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _swapToExercise(Exercise exercise) async {
    final didSwap = await db.transaction(() async {
      final source =
          await (db.planExercises.select()
                ..where((row) => row.id.equals(widget.planExerciseId)))
              .getSingle();
      final existing =
          await (db.planExercises.select()..where(
                (row) =>
                    row.planId.equals(source.planId) &
                    row.exerciseId.equals(exercise.id),
              ))
              .getSingleOrNull();

      if (existing?.id == source.id) return true;
      if (existing?.enabled == true) return false;

      if (existing != null) {
        await (db.planExercises.delete()
              ..where((row) => row.id.equals(existing.id)))
            .go();
      }
      await (db.planExercises.update()
            ..where((row) => row.id.equals(source.id)))
          .write(PlanExercisesCompanion(exerciseId: drift.Value(exercise.id)));
      return true;
    });

    if (!mounted || !didSwap) return;
    Navigator.pop(context, true);
  }

  Future<void> _createAndSwap() async {
    final exercise = await Navigator.of(context).push<Exercise>(
      FlexPageRoute(
        builder: (context) => ExerciseEditorPage.add(name: _searchQuery),
      ),
    );
    if (exercise == null || !mounted) return;
    await _swapToExercise(exercise);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(context.l10n.swapWorkout)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(pagePadding),
            child: FlexSearchBar(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              hintText: context.l10n.searchExercises,
            ),
          ),
          ListTile(
            key: const Key('create-swap-exercise'),
            leading: const Icon(Icons.add_rounded),
            title: Text(
              _searchQuery.isEmpty
                  ? context.l10n.addExercise
                  : context.l10n.addNamed(_searchQuery),
            ),
            onTap: _createAndSwap,
          ),
          Expanded(
            child: StreamBuilder<List<Exercise>>(
              stream: _exercises,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const AppErrorState();
                }
                if (!snapshot.hasData) {
                  return const SizedBox();
                }

                final exercises = filterExerciseCatalog(
                  snapshot.data!,
                  _usedIds,
                  _searchQuery,
                );

                return ListView.builder(
                  itemCount: exercises.length,
                  itemBuilder: (context, index) {
                    final exercise = exercises[index];
                    return ListTile(
                      title: Text(exercise.name),
                      onTap: () => _swapToExercise(exercise),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
