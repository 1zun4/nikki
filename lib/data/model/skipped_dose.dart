import 'package:flutter/material.dart';
import 'package:mona/data/model/custom_mappers.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/util/ids.dart';

const _timeMapper = TimeOfDayMapper();

/// @agent claude-opus-5-6
@immutable
class SkippedDose {
  final int scheduleId;
  final Date date;
  final TimeOfDay? time;
  final DoseState state;
  final String? reason;

  const SkippedDose({
    required this.scheduleId,
    required this.date,
    required this.time,
    this.state = DoseState.skipped,
    this.reason,
  }) : assert(state == DoseState.skipped || state == DoseState.missed,
            'only a dose that was not taken is skipped or missed');

  int get id => idFor(
        'nikki_skipped_doses',
        '$scheduleId/$date/${_encoded(time) ?? ''}',
      );

  SkippedDose.fromMap(Map<String, Object?> map)
      : scheduleId = map['scheduleId'] as int,
        date = Date.fromString(map['date'] as String),
        time = switch (map['time']) {
          final String time => _timeMapper.decode(time),
          _ => null,
        },
        state = DoseState.values.byName(map['state'] as String),
        reason = map['reason'] as String?;

  Map<String, Object?> toMap() => {
        'id': id,
        'scheduleId': scheduleId,
        'date': '$date',
        'time': _encoded(time),
        'state': state.name,
        'reason': reason,
      };
}

Object? _encoded(TimeOfDay? time) =>
    time == null ? null : _timeMapper.encode(time);
