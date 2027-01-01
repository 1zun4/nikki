import 'dart:convert';
import 'dart:ui' show IsolateNameServer;

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/services/db/owners.dart';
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

typedef RemindedDose = ({int scheduleId, Date? date, TimeOfDay? time});

/// @agent claude-opus-5-6
Map<String, Object?> encodeDose(RemindedDose dose) => {
      'scheduleId': dose.scheduleId,
      if (dose.date case final date?) 'scheduledDate': formatSlotDate(date),
      if (dose.time case final time?) 'slotTime': formatSlotTime(time),
    };

/// @agent claude-opus-5-6
List<RemindedDose> decodeDoses(Map<dynamic, dynamic> payload) => [
      for (final dose in [
        payload,
        if (payload['together'] case final List<dynamic> others) ...others,
      ])
        if (dose case {'scheduleId': final int scheduleId})
          (
            scheduleId: scheduleId,
            date: parseSlotDate(dose['scheduledDate'] as String?),
            time: parseSlotTime(dose['slotTime'] as String?),
          ),
    ];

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
  final doses = decodeDoses(decoded);
  final scheduledTime = (decoded['scheduledTime'] as String?)?.toDateTimeOrNull;
  if (doses.isEmpty || scheduledTime == null) return false;

  final tappedAt = clock.now().toUtc();
  for (final dose in doses) {
    final note = ReminderNote(
      kind: kind,
      scheduleId: dose.scheduleId,
      scheduledTime: scheduledTime,
      scheduledDate: dose.date,
      slotTime: dose.time,
      tappedAtUtc: tappedAt,
    );
    await store.write(note.storageKey, note.toJson());
  }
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
  ScheduleStateProvider? scheduleStateProvider,
  Database? db,
  ReminderNoteStore store = const SharedPreferencesNoteStore(),
  Set<String> except = const {},
}) async {
  final rawNotes = {
    for (final MapEntry(:key, :value) in (await store.readAll()).entries)
      if (!except.contains(key)) key: value,
  };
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
    if (await ownerOfSchedule(database, schedule.id) !=
        scheduleProvider.repository.person) {
      continue;
    }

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
