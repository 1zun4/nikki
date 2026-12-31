import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/util/ids.dart';

/// @agent claude-opus-5-6
enum SymptomWord {
  nausea,
  vomiting,
  diarrhea,
  constipation,
  stomachPain,
  bloating,
  lessAppetite,
  headache,
  dizziness,
  tiredness,
  poorSleep,
  hotFlashes,
  sweating,
  palpitations,
  moodSwings,
  lowMood,
  anxiety,
  breastTenderness,
  jointPain,
  muscleCramps,
  pimples,
  itching,
  soreInjectionSite,
  hairLoss,
}

/// @agent claude-opus-5-6
enum SymptomImpact { noticed, gotInTheWay, stoppedTheDay }

/// @agent claude-opus-5-6
@immutable
class Symptom {
  final int id;
  final String name;
  final List<Date> days;
  final bool beganEarlier;
  final SymptomImpact? impact;
  final String? note;
  final String? compound;
  final int? checkId;
  final DateTime enteredAt;

  Symptom({
    int? id,
    required this.name,
    required Iterable<Date> days,
    this.beganEarlier = false,
    this.impact,
    this.note,
    this.compound,
    this.checkId,
    DateTime? enteredAt,
  })  : id = id ?? randomId(),
        days = List.unmodifiable(days.toSet().sortedBy((it) => it.value)),
        enteredAt = (enteredAt ?? clock.now()).toUtc();

  Symptom.fromMap(Map<String, Object?> map)
      : this(
          id: map['id'] as int,
          name: map['name'] as String,
          days: [
            for (final day in jsonDecode(map['days'] as String) as List)
              Date.fromString(day as String),
          ],
          beganEarlier: map['beganEarlier'] == 1,
          impact: switch (map['impact']) {
            final String impact => SymptomImpact.values.byName(impact),
            _ => null,
          },
          note: map['note'] as String?,
          compound: map['compound'] as String?,
          checkId: map['checkId'] as int?,
          enteredAt: DateTime.parse(map['enteredAt'] as String),
        );

  SymptomWord? get word => SymptomWord.values.asNameMap()[name];

  Date get lastDay => days.lastOrNull ?? enteredAt.toLocal().toDate;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'days': jsonEncode([for (final day in days) '$day']),
        'beganEarlier': beganEarlier ? 1 : 0,
        'impact': impact?.name,
        'note': note,
        'compound': compound,
        'checkId': checkId,
        'enteredAt': enteredAt.toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is Symptom && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => id.hashCode;
}
