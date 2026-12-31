import 'package:flutter/material.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent gemini-4-neon
class ScheduleStateProvider extends ChangeNotifier {
  final Future<Database> _dbFuture;
  final Map<int, ScheduleState> _states = {};
  bool _isLoading = true;

  ScheduleStateProvider({Database? db})
      : _dbFuture =
            db != null ? Future.value(db) : AppDatabase.getInstance().database {
    _init();
  }

  bool get isLoading => _isLoading;

  ScheduleState? stateOf(int scheduleId) => _states[scheduleId];

  MealTiming? mealTimingOf(int scheduleId) => _states[scheduleId]?.mealTiming;

  Future<void> _init() async {
    await fetchStates();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchStates() async {
    final db = await _dbFuture;
    final rows = await db.query('nikki_schedule_states');
    _states
      ..clear()
      ..addAll({
        for (final row in rows) row['id'] as int: ScheduleState.fromMap(row),
      });
    notifyListeners();
  }

  Future<void> setMealTiming(int scheduleId, MealTiming? mealTiming) async {
    final db = await _dbFuture;
    final next = ScheduleState(scheduleId: scheduleId, mealTiming: mealTiming);
    if (next.isEmpty) {
      _states.remove(scheduleId);
      await db.delete(
        'nikki_schedule_states',
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
    } else {
      _states[scheduleId] = next;
      await db.insert(
        'nikki_schedule_states',
        next.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    notifyListeners();
  }

  void pruneMissing(Set<int> activeScheduleIds) {
    final before = _states.length;
    _states.removeWhere((id, _) => !activeScheduleIds.contains(id));
    if (_states.length != before) notifyListeners();
  }
}
