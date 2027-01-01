import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';

/// @agent claude-opus-5-6
class ScheduleManager {
  final MedicationScheduleProvider _scheduleProvider;
  final ScheduleStateProvider? _stateProvider;

  const ScheduleManager(this._scheduleProvider, this._stateProvider);

  Future<void> add(MedicationSchedule schedule, ScheduleState state) async {
    await _scheduleProvider.add(schedule);
    if (!state.isEmpty) await _stateProvider?.setState(state);
  }

  Future<void> change(
    Regimen before, {
    MedicationSchedule? schedule,
    ScheduleState? state,
    RegimenStatus? status,
    String? reason,
    String? symptoms,
  }) async {
    final after = Regimen(
      schedule ?? before.schedule,
      state: state ?? before.state,
      changes: before.changes,
    );
    final stateProvider = _stateProvider;
    if (stateProvider == null) {
      await _scheduleProvider.updateSchedule(after.schedule);
      return;
    }

    final db = await stateProvider.database;
    await db.transaction((txn) async {
      if ((status ?? before.status) != before.status ||
          _differ(before, after)) {
        await txn.insert(
          'nikki_schedule_changes',
          before
              .changedTo(
                status ?? before.status,
                reason: reason,
                symptoms: symptoms,
              )
              .toMap(),
        );
      }
      await txn.update(
        'medication_schedules',
        after.schedule.toMap(),
        where: 'id = ?',
        whereArgs: [after.schedule.id],
      );
      await writeState(txn, after.state);
    });
    await stateProvider.fetchStates();
    await _scheduleProvider.fetchSchedules();
  }

  Future<void> undoRealigning(Regimen before, Date startDate) async {
    final stateProvider = _stateProvider;
    if (stateProvider == null) {
      await _scheduleProvider.updateSchedule(before.schedule);
      return;
    }

    final db = await stateProvider.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'medication_schedules',
        where: 'id = ?',
        whereArgs: [before.schedule.id],
      );
      if (rows.isEmpty) return;
      final schedule = MedicationScheduleMapper.fromMap(rows.first);
      final after = await readRegimen(txn, schedule);
      if (after.changes.length != before.changes.length + 1 ||
          schedule.startDate != startDate ||
          after.changes.last.oldRule != before.currentRule) {
        return;
      }
      await txn.delete(
        'nikki_schedule_changes',
        where: 'id = ?',
        whereArgs: [after.changes.last.id],
      );
      await txn.update(
        'medication_schedules',
        schedule.copyWith(startDate: before.schedule.startDate).toMap(),
        where: 'id = ?',
        whereArgs: [schedule.id],
      );
      await writeState(
        txn,
        after.state.copyWith(endDate: () => before.state.endDate),
      );
    });
    await stateProvider.fetchStates();
    await _scheduleProvider.fetchSchedules();
  }

  bool _differ(Regimen before, Regimen after) =>
      before.schedule.dose != after.schedule.dose ||
      before.schedule.startDate != after.schedule.startDate ||
      before.schedule.scheduling != after.schedule.scheduling ||
      before.state.endDate != after.state.endDate ||
      before.state.draw != after.state.draw ||
      before.state.reminderOnly != after.state.reminderOnly;
}
