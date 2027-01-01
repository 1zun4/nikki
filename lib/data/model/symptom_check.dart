import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/person.dart';
import 'package:mona/util/ids.dart';

const _week = Duration(days: 7);
const _longestPeriod = Duration(days: 28);

/// @agent claude-opus-5-6
@immutable
class SymptomCheck {
  final int id;
  final Date firstDay;
  final Date lastDay;
  final bool feltFine;
  final DateTime answeredAt;

  SymptomCheck({
    int? id,
    int person = yourself,
    required this.firstDay,
    required this.lastDay,
    required this.feltFine,
    DateTime? answeredAt,
  })  : id = id ?? idFor('nikki_symptom_checks', '$person/$lastDay'),
        answeredAt = (answeredAt ?? clock.now()).toUtc();

  SymptomCheck.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int,
          firstDay: Date.fromString(map['firstDay'] as String),
          lastDay: Date.fromString(map['lastDay'] as String),
          feltFine: map['feltFine'] == 1,
          answeredAt: DateTime.parse(map['answeredAt'] as String),
        );

  static ({Date firstDay, Date lastDay})? due({
    required Date today,
    required Date? lastAnswer,
    required Date? firstDose,
  }) {
    final from = lastAnswer ?? firstDose;
    if (from == null || today.isBefore(from.add(_week))) return null;
    final earliest =
        today.subtract(lastAnswer == null ? _week : _longestPeriod);
    return (
      firstDay: from.isBefore(earliest) ? earliest : from,
      lastDay: today,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'firstDay': '$firstDay',
        'lastDay': '$lastDay',
        'feltFine': feltFine ? 1 : 0,
        'answeredAt': answeredAt.toIso8601String(),
      };
}
