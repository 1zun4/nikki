import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class ScheduleStateProvider extends ChangeNotifier {
  final Future<Database> _dbFuture;
  final Map<int, ScheduleState> _states = {};
  Map<int, List<ScheduleChange>> _changes = {};
  bool _isLoading = true;

  ScheduleStateProvider({Database? db})
      : _dbFuture =
            db != null ? Future.value(db) : AppDatabase.getInstance().database {
    _init();
  }

  bool get isLoading => _isLoading;

  Future<Database> get database => _dbFuture;

  ScheduleState? stateOf(int scheduleId) => _states[scheduleId];

  MealTiming? mealTimingOf(int scheduleId) => _states[scheduleId]?.mealTiming;

  Regimen regimenOf(MedicationSchedule schedule) => Regimen(
        schedule,
        state: _states[schedule.id],
        changes: _changes[schedule.id] ?? const [],
      );

  Future<void> _init() async {
    await fetchStates();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchStates() async {
    final db = await _dbFuture;
    final rows = await db.query('nikki_schedule_states');
    final changes = await _changesIn(db);
    _states
      ..clear()
      ..addAll({
        for (final row in rows) row['id'] as int: ScheduleState.fromMap(row),
      });
    _changes = changes.groupListsBy((change) => change.scheduleId);
    notifyListeners();
  }

  Future<void> setMealTiming(int scheduleId, MealTiming? mealTiming) =>
      setState(
        (_states[scheduleId] ?? ScheduleState(scheduleId: scheduleId))
            .copyWith(mealTiming: () => mealTiming),
      );

  Future<void> setState(ScheduleState state) async {
    if (state.isEmpty) {
      _states.remove(state.scheduleId);
    } else {
      _states[state.scheduleId] = state;
    }
    await writeState(await _dbFuture, state);
    notifyListeners();
  }

  void pruneMissing(Set<int> activeScheduleIds) {
    final before = _states.length + _changes.length;
    _states.removeWhere((id, _) => !activeScheduleIds.contains(id));
    _changes.removeWhere((id, _) => !activeScheduleIds.contains(id));
    if (_states.length + _changes.length != before) notifyListeners();
  }
}

/// @agent claude-opus-5-6
Future<void> writeState(DatabaseExecutor db, ScheduleState state) async {
  if (state.isEmpty) {
    await db.delete(
      'nikki_schedule_states',
      where: 'id = ?',
      whereArgs: [state.scheduleId],
    );
  } else {
    await db.insert(
      'nikki_schedule_states',
      state.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

/// @agent claude-opus-5-6
Future<Regimen> readRegimen(
  DatabaseExecutor db,
  MedicationSchedule schedule,
) async {
  final states = await db.query(
    'nikki_schedule_states',
    where: 'id = ?',
    whereArgs: [schedule.id],
  );
  return Regimen(
    schedule,
    state: states.isEmpty ? null : ScheduleState.fromMap(states.first),
    changes: await _changesIn(db, scheduleId: schedule.id),
  );
}

/// @agent claude-opus-5-6
Future<List<ScheduleChange>> _changesIn(
  DatabaseExecutor db, {
  int? scheduleId,
}) async =>
    [
      for (final row in await db.query(
        'nikki_schedule_changes',
        where: scheduleId == null ? null : 'scheduleId = ?',
        whereArgs: scheduleId == null ? null : [scheduleId],
        orderBy: 'date, dateTime',
      ))
        ScheduleChange.fromMap(row),
    ];
