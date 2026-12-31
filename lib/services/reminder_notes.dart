import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const justTakenActionId = 'nikki_just_taken';
const reminderNotePrefix = 'nikki_reminder_note_';

/// @agent gemini-4-neon
enum ReminderNoteKind { taken }

/// @agent gemini-4-neon
class ReminderNote {
  final ReminderNoteKind kind;
  final int scheduleId;
  final DateTime scheduledTime;
  final DateTime tappedAtUtc;

  const ReminderNote({
    required this.kind,
    required this.scheduleId,
    required this.scheduledTime,
    required this.tappedAtUtc,
  });

  String get storageKey =>
      '$reminderNotePrefix${scheduleId}_${scheduledTime.millisecondsSinceEpoch}_${tappedAtUtc.microsecondsSinceEpoch}';

  String toJson() => jsonEncode({
        'kind': kind.name,
        'scheduleId': scheduleId,
        'scheduledTime': scheduledTime.toIso8601String(),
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
class SharedPreferencesNoteStore implements ReminderNoteStore {
  const SharedPreferencesNoteStore();

  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<Map<String, String>> readAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return {
      for (final key in prefs.getKeys())
        if (key.startsWith(reminderNotePrefix))
          if (prefs.getString(key) case final value?) key: value,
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
Future<bool> recordReminderAction(
  NotificationResponse response, {
  ReminderNoteStore store = const SharedPreferencesNoteStore(),
  Future<void> Function(int id)? cancelNotification,
}) async {
  if (response.actionId != justTakenActionId) return false;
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
    kind: ReminderNoteKind.taken,
    scheduleId: scheduleId,
    scheduledTime: scheduledTime,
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
  return true;
}

/// @agent gemini-4-neon
class ReminderDrainResult {
  final int loggedCount;
  final List<({MedicationSchedule schedule, Date date, TimeOfDay? time})>
      needsForm;

  const ReminderDrainResult({
    required this.loggedCount,
    required this.needsForm,
  });
}

/// @agent gemini-4-neon
Future<ReminderDrainResult> drainReminderNotes({
  required MedicationScheduleProvider scheduleProvider,
  required MedicationIntakeManager intakeManager,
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

  var loggedCount = 0;
  final needsForm =
      <({MedicationSchedule schedule, Date date, TimeOfDay? time})>[];

  for (final (key, note) in parsed) {
    final schedule = scheduleProvider.getScheduleById(note.scheduleId);
    if (schedule == null) {
      await store.remove(key);
      continue;
    }
    final date = note.scheduledTime.toDate;
    final time = schedule.scheduling is DailySchedule
        ? TimeOfDay.fromDateTime(note.scheduledTime)
        : null;
    if (note.kind == ReminderNoteKind.taken) {
      final result = await intakeManager.quickTake(
        schedule: schedule,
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
          await store.remove(key);
          needsForm.add((schedule: schedule, date: date, time: time));
      }
    }
  }

  return ReminderDrainResult(loggedCount: loggedCount, needsForm: needsForm);
}

/// @agent gemini-4-neon
class ReminderNotesState extends ChangeNotifier {
  bool _isPending = true;

  bool get isPending => _isPending;

  void markReady() {
    if (!_isPending) return;
    _isPending = false;
    notifyListeners();
  }
}
