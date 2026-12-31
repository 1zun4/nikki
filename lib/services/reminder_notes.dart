import 'dart:convert';
import 'dart:ui' show IsolateNameServer;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mona/controllers/draws.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/consumable_supply_item.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/medication_supply_item.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/model/supply_item.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/services/db/owners.dart';
import 'package:mona/util/ids.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sqflite/sqlite_api.dart';

const justTakenActionId = 'nikki_just_taken';
const skipActionId = 'nikki_skip';
const reminderNotePrefix = 'nikki_reminder_note_';
const reminderNotePortName = 'nikki_reminder_note_port';

/// @agent gemini-4-neon
String formatSlotDate(Date date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// @agent gemini-4-neon
Date? parseSlotDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return Date(year: y, month: m, day: d);
}

/// @agent gemini-4-neon
String formatSlotTime(TimeOfDay time) => '${time.hour}:${time.minute}';

/// @agent gemini-4-neon
TimeOfDay? parseSlotTime(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return TimeOfDay(hour: h, minute: m);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
enum ReminderNoteKind { taken, skipped }

/// @agent gemini-4-neon
class ReminderNote {
  final ReminderNoteKind kind;
  final int scheduleId;
  final DateTime scheduledTime;
  final Date? scheduledDate;
  final TimeOfDay? slotTime;
  final DateTime tappedAtUtc;

  const ReminderNote({
    required this.kind,
    required this.scheduleId,
    required this.scheduledTime,
    this.scheduledDate,
    this.slotTime,
    required this.tappedAtUtc,
  });

  String get storageKey =>
      '$reminderNotePrefix${scheduleId}_${scheduledTime.millisecondsSinceEpoch}_${tappedAtUtc.microsecondsSinceEpoch}';

  String toJson() => jsonEncode({
        'kind': kind.name,
        'scheduleId': scheduleId,
        'scheduledTime': scheduledTime.toIso8601String(),
        if (scheduledDate != null)
          'scheduledDate': formatSlotDate(scheduledDate!),
        if (slotTime != null) 'slotTime': formatSlotTime(slotTime!),
        'tappedAtUtc': tappedAtUtc.toUtc().toIso8601String(),
      });

  static ReminderNote? fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final kindName = decoded['kind'];
      final scheduleId = decoded['scheduleId'];
      final scheduledTime =
          (decoded['scheduledTime'] as String?)?.toDateTimeOrNull;
      final tappedAtUtc =
          (decoded['tappedAtUtc'] as String?)?.toDateTimeOrNull?.toUtc();
      if (kindName is! String ||
          scheduleId is! int ||
          scheduledTime == null ||
          tappedAtUtc == null) {
        return null;
      }
      final kind = ReminderNoteKind.values
          .where((value) => value.name == kindName)
          .firstOrNull;
      if (kind == null) return null;
      return ReminderNote(
        kind: kind,
        scheduleId: scheduleId,
        scheduledTime: scheduledTime,
        scheduledDate: parseSlotDate(decoded['scheduledDate'] as String?),
        slotTime: parseSlotTime(decoded['slotTime'] as String?),
        tappedAtUtc: tappedAtUtc,
      );
    } catch (_) {
      return null;
    }
  }
}

/// @agent gemini-4-neon
abstract class ReminderNoteStore {
  Future<void> write(String key, String value);
  Future<Map<String, String>> readAll();
  Future<void> remove(String key);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class SharedPreferencesNoteStore implements ReminderNoteStore {
  const SharedPreferencesNoteStore();

  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<Map<String, String>> readAll() async {
    const store = 'flutter.';
    final notes =
        await SharedPreferencesStorePlatform.instance.getAllWithParameters(
      GetAllParameters(
        filter: PreferencesFilter(prefix: '$store$reminderNotePrefix'),
      ),
    );
    return {
      for (final MapEntry(:key, :value) in notes.entries)
        if (value is String) key.substring(store.length): value,
    };
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}

/// @agent gemini-4-neon
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await recordReminderAction(response);
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<bool> recordReminderAction(
  NotificationResponse response, {
  ReminderNoteStore store = const SharedPreferencesNoteStore(),
  Future<void> Function(int id)? cancelNotification,
}) async {
  final kind = switch (response.actionId) {
    justTakenActionId => ReminderNoteKind.taken,
    skipActionId => ReminderNoteKind.skipped,
    _ => null,
  };
  if (kind == null) return false;
  final raw = response.payload;
  if (raw == null || raw.isEmpty) return false;
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    return false;
  }
  if (decoded is! Map) return false;
  final scheduleId = decoded['scheduleId'];
  final scheduledTime = (decoded['scheduledTime'] as String?)?.toDateTimeOrNull;
  if (scheduleId is! int || scheduledTime == null) return false;

  final note = ReminderNote(
    kind: kind,
    scheduleId: scheduleId,
    scheduledTime: scheduledTime,
    scheduledDate: parseSlotDate(decoded['scheduledDate'] as String?),
    slotTime: parseSlotTime(decoded['slotTime'] as String?),
    tappedAtUtc: clock.now().toUtc(),
  );
  await store.write(note.storageKey, note.toJson());
  if (response.id case final id?) {
    final cancel = cancelNotification ??
        ((int nId) => FlutterLocalNotificationsPlugin().cancel(id: nId));
    try {
      await cancel(id);
    } catch (_) {}
  }
  IsolateNameServer.lookupPortByName(reminderNotePortName)?.send(null);
  return true;
}

/// @agent gemini-4-neon
class ReminderNeedsForm {
  final String noteKey;
  final MedicationSchedule schedule;
  final Date date;
  final TimeOfDay? time;
  final DateTime tappedAtUtc;
  final MedicationIntake? existingIntake;

  const ReminderNeedsForm({
    required this.noteKey,
    required this.schedule,
    required this.date,
    required this.time,
    required this.tappedAtUtc,
    this.existingIntake,
  });
}

/// @agent gemini-4-neon
class ReminderDrainResult {
  final int loggedCount;
  final List<ReminderNeedsForm> needsForm;

  const ReminderDrainResult({
    required this.loggedCount,
    required this.needsForm,
  });
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<ReminderDrainResult> drainReminderNotes({
  required MedicationScheduleProvider scheduleProvider,
  required MedicationIntakeManager intakeManager,
  SupplyItemProvider? supplyItemProvider,
  ScheduleStateProvider? scheduleStateProvider,
  Database? db,
  ReminderNoteStore store = const SharedPreferencesNoteStore(),
}) async {
  final rawNotes = await store.readAll();
  if (rawNotes.isEmpty) {
    return const ReminderDrainResult(loggedCount: 0, needsForm: []);
  }

  final parsed = <(String, ReminderNote)>[];
  for (final MapEntry(key: key, value: raw) in rawNotes.entries) {
    final note = ReminderNote.fromJson(raw);
    if (note == null) {
      await store.remove(key);
    } else {
      parsed.add((key, note));
    }
  }
  parsed.sort((a, b) => a.$2.tappedAtUtc.compareTo(b.$2.tappedAtUtc));

  final database = db ?? await scheduleProvider.repository.database;
  var loggedCount = 0;
  var hasSkipped = false;
  final needsForm = <ReminderNeedsForm>[];

  for (final (key, note) in parsed) {
    final scheduleRows = await database.query(
      'medication_schedules',
      where: 'id = ?',
      whereArgs: [note.scheduleId],
    );
    if (scheduleRows.isEmpty) {
      await store.remove(key);
      continue;
    }
    final schedule = MedicationScheduleMapper.fromMap(
      Map<String, dynamic>.from(scheduleRows.first),
    );
    final ownerRows = await database.query(
      'nikki_owners',
      columns: ['person'],
      where: 'tableName = ? AND rowId = ?',
      whereArgs: ['medication_schedules', schedule.id],
    );
    final owner =
        ownerRows.isEmpty ? yourself : ownerRows.first['person'] as int;

    final date = note.scheduledDate ?? note.scheduledTime.toDate;
    final time = schedule.scheduling.hasSlots
        ? (note.slotTime ?? TimeOfDay.fromDateTime(note.scheduledTime))
        : null;

    final regimen = await readRegimen(database, schedule);
    if (note.kind == ReminderNoteKind.skipped) {
      hasSkipped |= await _skip(database, regimen, date, time);
      await store.remove(key);
      continue;
    }
    final dose = regimen.doseOn(date, time: time).dose;

    if (owner == selectedPerson) {
      final result = await intakeManager.quickTake(
        schedule: schedule,
        dose: dose,
        scheduledDate: date,
        scheduledTime: time,
        takenDateTime: note.tappedAtUtc,
      );
      switch (result) {
        case QuickTakeLogged():
          await store.remove(key);
          loggedCount++;
        case QuickTakeAlreadyLogged():
          await store.remove(key);
        case QuickTakeNeedsForm():
          needsForm.add(
            ReminderNeedsForm(
              noteKey: key,
              schedule: schedule,
              date: date,
              time: time,
              tappedAtUtc: note.tappedAtUtc,
            ),
          );
        case QuickTakeAmbiguous(:final existingIntake):
          needsForm.add(
            ReminderNeedsForm(
              noteKey: key,
              schedule: schedule,
              date: date,
              time: time,
              tappedAtUtc: note.tappedAtUtc,
              existingIntake: existingIntake,
            ),
          );
      }
    } else {
      final outcome = await _logForOtherOwner(
        db: database,
        regimen: regimen,
        dose: dose,
        owner: owner,
        scheduledDate: date,
        scheduledTime: time,
        tappedAtUtc: note.tappedAtUtc,
      );
      switch (outcome) {
        case _OtherOwnerOutcome.logged:
          await store.remove(key);
          loggedCount++;
          await supplyItemProvider?.fetchItems();
        case _OtherOwnerOutcome.alreadyLogged:
          await store.remove(key);
        case _OtherOwnerOutcome.keepForOwner:
          break;
      }
    }
  }

  if (hasSkipped) await scheduleStateProvider?.fetchStates();
  return ReminderDrainResult(loggedCount: loggedCount, needsForm: needsForm);
}

/// @agent claude-opus-5-6
Future<bool> _skip(
  Database db,
  Regimen regimen,
  Date date,
  TimeOfDay? time,
) async {
  final schedule = regimen.schedule;
  final history = DoseHistory(regimen, [
    for (final row in await db.query(
      'medication_intakes',
      where: 'scheduleId = ?',
      whereArgs: [schedule.id],
    ))
      MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(row)),
  ]);
  if (schedule.scheduling is AsNeededSchedule ||
      schedule.scheduling.hasSlots && history.hasUnnamedOn(date) ||
      history.isLogged(date, time) ||
      history.doseAt(date, time)?.skipped != null) {
    return false;
  }
  await writeSkippedDose(
    db,
    SkippedDose(scheduleId: schedule.id, date: date, time: time),
  );
  return true;
}

/// @agent gemini-4-neon
enum _OtherOwnerOutcome { logged, alreadyLogged, keepForOwner }

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
Future<_OtherOwnerOutcome> _logForOtherOwner({
  required Database db,
  required Regimen regimen,
  required Decimal dose,
  required int owner,
  required Date scheduledDate,
  required TimeOfDay? scheduledTime,
  required DateTime tappedAtUtc,
}) async {
  final schedule = regimen.schedule;
  final intakeRows = await db.query(
    'medication_intakes',
    where:
        "scheduleId = ? AND ${visibleRows('medication_intakes', person: owner)}",
    whereArgs: [schedule.id],
  );
  final intakes = [
    for (final row in intakeRows)
      MedicationIntakeMapper.fromMap(Map<String, dynamic>.from(row)),
  ];
  final taken = intakes.where((i) => i.isTaken).toList()
    ..sort((a, b) => b.takenDateTime!.compareTo(a.takenDateTime!));

  if (schedule.scheduling is! AsNeededSchedule &&
      DoseHistory(regimen, taken).isLogged(scheduledDate, scheduledTime)) {
    return _OtherOwnerOutcome.alreadyLogged;
  }
  final hasUnslotted = schedule.scheduling.hasSlots &&
      taken.any(
        (i) =>
            i.takenLocalDate == scheduledDate &&
            i.scheduledDate == null &&
            i.scheduledTime == null &&
            !regimen.extraDoses.containsKey(i.id),
      );
  if (hasUnslotted) return _OtherOwnerOutcome.keepForOwner;

  final isMeasured = dose > Decimal.zero;
  if (isMeasured &&
      !MedicationIntakeManager.routeAllowsQuickTake(
        schedule.administrationRoute,
      )) {
    return _OtherOwnerOutcome.keepForOwner;
  }

  final supplyRows = await db.query(
    'supply_items',
    where: visibleRows('supply_items', person: owner),
  );
  final supplies = [
    for (final row in supplyRows)
      SupplyItemMapper.fromMap(Map<String, dynamic>.from(row)),
  ];
  final stages = {
    for (final row in await db.query(
      'nikki_vials',
      where: 'supplyItemId IS NOT NULL',
    ))
      row['supplyItemId']: Vial.fromMap(row).stage,
  };
  final suitable = (isMeasured ? supplies : const <SupplyItem>[])
      .whereType<MedicationSupplyItem>()
      .where(
        (item) =>
            item.molecule == schedule.molecule &&
            item.administrationRoute == schedule.administrationRoute &&
            item.ester == schedule.ester &&
            stages[item.id] != VialStage.discarded,
      )
      .toList()
    ..sort((a, b) => a.getRatio().compareTo(b.getRatio()));
  final options = [
    for (final item in suitable)
      if (stages[item.id] != VialStage.reserve) item,
  ];
  if (options.isEmpty && suitable.isNotEmpty) {
    return _OtherOwnerOutcome.keepForOwner;
  }

  final lastIntake = taken.firstOrNull;
  MedicationSupplyItem? suggested;
  if (lastIntake?.medicationSupplyItemId case final lastId?) {
    suggested = options.firstWhereOrNull((item) => item.id == lastId);
  }
  if (options.length > 1) {
    final usedCount = options.where((item) => item.isUsed).length;
    if (suggested == null && usedCount != 1) {
      return _OtherOwnerOutcome.keepForOwner;
    }
  }
  suggested ??= options.firstOrNull;
  if (suggested != null && !suggested.canUseDose(dose)) {
    return _OtherOwnerOutcome.keepForOwner;
  }
  if (suggested != null &&
      (suggested.administrationRoute.usesContainers ||
          stages.containsKey(suggested.id)) &&
      suggested.contents.draw(dose).doesNotFit.contains(VialProblem.notWhole)) {
    return _OtherOwnerOutcome.keepForOwner;
  }

  final supplyById = {for (final item in supplies) item.id: item};
  final consumableIds = isMeasured
      ? lastIntake?.consumableSupplyItemIds ?? const <int>[]
      : const <int>[];
  final consumables = [
    for (final id in consumableIds)
      if (supplyById[id] case final ConsumableSupplyItem item) item,
  ];
  for (final group in consumables.groupListsBy((c) => c.id).values) {
    if (group.first.amount < group.length) {
      return _OtherOwnerOutcome.keepForOwner;
    }
  }

  final timezone = await FlutterTimezone.getLocalTimezone();
  final intake = MedicationIntake(
    id: randomId(),
    takenDose: dose,
    scheduledDate: scheduledDate,
    scheduledTime: scheduledTime,
    takenDateTime: tappedAtUtc.toUtc(),
    takenTimeZone: timezone.identifier,
    scheduleId: schedule.id,
    molecule: schedule.molecule,
    administrationRoute: schedule.administrationRoute,
    ester: schedule.ester,
    medicationSupplyItemId: suggested?.id,
    consumableSupplyItemIds: consumables.map((c) => c.id).toList(),
    dosingBasis: schedule.dosingBasis,
  );

  final affectedSupplies = <int>{
    if (suggested case final item?) item.id,
    for (final c in consumables) c.id,
  };

  await db.transaction((txn) async {
    await recordUnexplainedStock(txn, affectedSupplies);
    await txn.insert(
      'medication_intakes',
      intake.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await setOwner(txn, 'medication_intakes', intake.id, person: owner);
    await settleStock(txn, affectedSupplies);
  });

  return _OtherOwnerOutcome.logged;
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class ReminderNotesState extends ChangeNotifier {
  bool _isPending = true;
  int _holds = 0;
  Future<void> Function()? _onDiaryReloaded;

  bool get isPending => _isPending;

  bool get isHeld => _holds > 0;

  void markReady() {
    if (!_isPending) return;
    _isPending = false;
    notifyListeners();
  }

  void registerReloadHandler(Future<void> Function()? handler) {
    _onDiaryReloaded = handler;
  }

  void hold() => _holds++;

  Future<void> release() async {
    _holds--;
    if (!isHeld) await _onDiaryReloaded?.call();
  }
}
