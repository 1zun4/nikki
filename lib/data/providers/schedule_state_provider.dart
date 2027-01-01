import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/data/model/site_group.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/services/db/app_database.dart';
import 'package:mona/services/db/owners.dart';
import 'package:sqflite/sqlite_api.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class ScheduleStateProvider extends ChangeNotifier {
  final int person;
  final Future<Database> _dbFuture;
  final Map<int, ScheduleState> _states = {};
  Map<int, List<ScheduleChange>> _changes = {};
  Map<int, List<SkippedDose>> _skippedDoses = {};
  Map<int, bool> _extraDoses = {};
  List<SiteGroup> _siteGroups = [];
  Map<int, SyringeSize> _syringes = {};
  bool _isLoading = true;

  ScheduleStateProvider({Database? db, this.person = yourself})
      : _dbFuture =
            db != null ? Future.value(db) : AppDatabase.getInstance().database {
    _init();
  }

  bool get isLoading => _isLoading;

  Future<Database> get database => _dbFuture;

  ScheduleState? stateOf(int scheduleId) => _states[scheduleId];

  SyringeSize? syringeOf(int intakeId) => _syringes[intakeId];

  MealTiming? mealTimingOf(int scheduleId) => _states[scheduleId]?.mealTiming;

  ScheduleColor? colorOf(int scheduleId) => _states[scheduleId]?.color;

  List<SiteGroup> get siteGroups => _siteGroups;

  SiteGroup? siteGroupById(int? id) =>
      _siteGroups.firstWhereOrNull((group) => group.id == id);

  Regimen regimenOf(MedicationSchedule schedule) => Regimen(
        schedule,
        state: _states[schedule.id],
        changes: _changes[schedule.id] ?? const [],
        skippedDoses: _skippedDoses[schedule.id] ?? const [],
        extraDoses: _extraDoses,
        siteGroup: siteGroupById(_states[schedule.id]?.siteGroup),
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
    final skippedDoses = await _skippedDosesIn(db);
    final extraDoses = await _extraDosesIn(db);
    final siteGroups = await db.query(
      'nikki_site_groups',
      where: visibleRows('nikki_site_groups', person: person),
      orderBy: 'name COLLATE NOCASE, id',
    );
    final syringes = await _syringesIn(db);
    _states
      ..clear()
      ..addAll({
        for (final row in rows) row['id'] as int: ScheduleState.fromMap(row),
      });
    _changes = changes.groupListsBy((change) => change.scheduleId);
    _skippedDoses = skippedDoses.groupListsBy((dose) => dose.scheduleId);
    _extraDoses = extraDoses;
    _siteGroups = siteGroups.map(SiteGroup.fromMap).toList();
    _syringes = syringes;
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

  Future<void> setNotes(
    ScheduleChange change, {
    String? reason,
    String? symptoms,
  }) async {
    final db = await _dbFuture;
    await db.update(
      'nikki_schedule_changes',
      {'reason': reason, 'symptoms': symptoms},
      where: 'id = ?',
      whereArgs: [change.id],
    );
    await fetchStates();
  }

  Future<void> skip(SkippedDose dose) async {
    await writeSkippedDose(await _dbFuture, dose);
    await fetchStates();
  }

  Future<void> undoSkip(SkippedDose dose) async {
    final db = await _dbFuture;
    await db.delete(
      'nikki_skipped_doses',
      where: 'id = ?',
      whereArgs: [dose.id],
    );
    await fetchStates();
  }

  Future<void> setExtraDose(int intakeId, {required bool counts}) =>
      _setDetails(intakeId, {'extraDoseCounts': counts ? 1 : 0});

  Future<void> setSyringe(int intakeId, SyringeSize? syringe) =>
      _setDetails(intakeId, {'syringe': syringe?.name});

  Future<void> _setDetails(int intakeId, Map<String, Object?> details) async {
    final db = await _dbFuture;
    await db.transaction((txn) async {
      final updated = await txn.update(
        'nikki_intake_details',
        details,
        where: 'id = ?',
        whereArgs: [intakeId],
      );
      if (updated == 0) {
        await txn.insert('nikki_intake_details', {'id': intakeId, ...details});
      }
    });
    await fetchStates();
  }

  Future<void> saveSiteGroup(SiteGroup group) async {
    final db = await _dbFuture;
    await db.transaction((txn) async {
      final updated = await txn.update(
        'nikki_site_groups',
        group.toMap(),
        where: 'id = ?',
        whereArgs: [group.id],
      );
      if (updated == 0) {
        await txn.insert('nikki_site_groups', group.toMap());
        await setOwner(txn, 'nikki_site_groups', group.id, person: person);
      }
    });
    await fetchStates();
  }

  Future<void> deleteSiteGroup(SiteGroup group) async {
    final db = await _dbFuture;
    await db.delete(
      'nikki_site_groups',
      where: 'id = ?',
      whereArgs: [group.id],
    );
    await fetchStates();
  }

  void pruneMissing(Set<int> activeScheduleIds) {
    final before = _states.length + _changes.length + _skippedDoses.length;
    _states.removeWhere((id, _) => !activeScheduleIds.contains(id));
    _changes.removeWhere((id, _) => !activeScheduleIds.contains(id));
    _skippedDoses.removeWhere((id, _) => !activeScheduleIds.contains(id));
    if (_states.length + _changes.length + _skippedDoses.length != before) {
      notifyListeners();
    }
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
    skippedDoses: await _skippedDosesIn(db, scheduleId: schedule.id),
    extraDoses: await _extraDosesIn(db),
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
        orderBy: 'dateTime',
      ))
        ScheduleChange.fromMap(row),
    ];

/// @agent claude-opus-5-6
Future<void> writeSkippedDose(DatabaseExecutor db, SkippedDose dose) =>
    db.insert(
      'nikki_skipped_doses',
      dose.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

/// @agent claude-opus-5-6
Future<List<SkippedDose>> _skippedDosesIn(
  DatabaseExecutor db, {
  int? scheduleId,
}) async =>
    [
      for (final row in await db.query(
        'nikki_skipped_doses',
        where: scheduleId == null ? null : 'scheduleId = ?',
        whereArgs: scheduleId == null ? null : [scheduleId],
        orderBy: 'date, id',
      ))
        SkippedDose.fromMap(row),
    ];

/// @agent claude-opus-5-6
Future<Map<int, SyringeSize>> _syringesIn(DatabaseExecutor db) async => {
      for (final row in await db.query(
        'nikki_intake_details',
        where: 'syringe IS NOT NULL',
      ))
        if (SyringeSize.values.asNameMap()[row['syringe']] case final size?)
          row['id'] as int: size,
    };

/// @agent claude-opus-5-6
Future<Map<int, bool>> _extraDosesIn(DatabaseExecutor db) async => {
      for (final row in await db.query(
        'nikki_intake_details',
        where: 'extraDoseCounts IS NOT NULL',
      ))
        row['id'] as int: row['extraDoseCounts'] == 1,
    };
