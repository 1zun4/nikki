import 'package:collection/collection.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_intake.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';

/// @agent claude-opus-5-6
class DiaryDay {
  final Date date;
  final List<MedicationIntake> taken;
  final List<DoseRecord> notTaken;
  final List<(Regimen, ScheduleChange)> notedChanges;

  DiaryDay(
    this.date, {
    required Iterable<MedicationIntake> intakes,
    required Iterable<DoseHistory> histories,
  })  : taken = intakes
            .where((it) => it.isTaken && it.takenLocalDate == date)
            .sortedBy((it) => it.takenDateTime!),
        notTaken = [
          for (final history in histories)
            ...history.between(date, date).where((it) =>
                it.state == DoseState.skipped || it.state == DoseState.missed),
        ].sortedBy((it) => it.dateTime),
        notedChanges = [
          for (final history in histories)
            for (final change in history.regimen.symptomNotes)
              if (change.date == date) (history.regimen, change),
        ];

  bool get isEmpty => taken.isEmpty && notTaken.isEmpty && notedChanges.isEmpty;
}
