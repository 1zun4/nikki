import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
typedef Rule = ({
  SchedulingStrategy scheduling,
  Date startDate,
  Date? endDate,
  Decimal dose,
  String? draw,
  bool reminderOnly,
});

/// @agent claude-opus-5-6
enum RegimenStatus { active, paused, ended }

/// @agent claude-opus-5-6
class ScheduleChange {
  final int id;
  final int scheduleId;
  final DateTime dateTime;
  final Date date;
  final RegimenStatus status;
  final Date startDate;
  final Date? endDate;
  final Decimal dose;
  final String? draw;
  final bool reminderOnly;
  final SchedulingStrategy scheduling;
  final String? reason;
  final String? symptoms;

  ScheduleChange({
    int? id,
    required MedicationSchedule before,
    required this.dateTime,
    required this.status,
    this.endDate,
    this.draw,
    this.reminderOnly = false,
    this.reason,
    this.symptoms,
  })  : id = id ?? randomId(),
        scheduleId = before.id,
        date = dateTime.toLocal().toDate,
        startDate = before.startDate,
        dose = before.dose,
        scheduling = before.scheduling;

  ScheduleChange.fromMap(Map<String, Object?> map)
      : id = map['id'] as int,
        scheduleId = map['scheduleId'] as int,
        dateTime = DateTime.parse(map['dateTime'] as String),
        date = Date.fromString(map['date'] as String),
        status = RegimenStatus.values.byName(map['status'] as String),
        startDate = Date.fromString(map['startDate'] as String),
        endDate = (map['endDate'] as String?)?.toDate,
        dose = Decimal.parse(map['dose'] as String),
        draw = map['draw'] as String?,
        reminderOnly = map['reminderOnly'] == 1,
        scheduling = SchedulingStrategyMapper.fromMap(
            jsonDecode(map['scheduling'] as String)),
        reason = map['reason'] as String?,
        symptoms = map['symptoms'] as String?;

  Rule get oldRule => (
        scheduling: scheduling,
        startDate: startDate,
        endDate: endDate,
        dose: dose,
        draw: draw,
        reminderOnly: reminderOnly,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'scheduleId': scheduleId,
        'dateTime': dateTime.toUtc().toIso8601String(),
        'date': '$date',
        'status': status.name,
        'startDate': '$startDate',
        'endDate': endDate?.toString(),
        'dose': '$dose',
        'draw': draw,
        'reminderOnly': reminderOnly ? 1 : 0,
        'scheduling': jsonEncode(scheduling.toMap()),
        'reason': reason,
        'symptoms': symptoms,
      };
}
