import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/skipped_dose.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension DoseStateL10n on DoseState {
  String get localizedName => switch (this) {
        DoseState.taken => t.taken,
        DoseState.skipped => t.doseSkipped,
        DoseState.missed => t.doseMissed,
        DoseState.open => t.doseOpen,
        DoseState.planned => t.dosePlanned,
      };
}

/// @agent claude-opus-5-6
extension SkippedDoseL10n on SkippedDose {
  String get localizedSummary =>
      [state.localizedName, if (reason != null) reason!].join(' • ');
}

/// @agent claude-opus-5-6
extension DoseDateL10n on BuildContext {
  String doseDate(Date date, [TimeOfDay? time]) => [
        date.format(date.year == Date.today().year
            ? DateFormat.MMMEd(intlLanguageTag)
            : DateFormat.yMMMEd(intlLanguageTag)),
        if (time != null) time.format(this),
      ].join(', ');

  String doseDay(Date date, List<DoseRecord> doses) => [
        doseDate(date),
        [for (final dose in doses) dose.state].localizedCounts,
      ].join(', ');
}

/// @agent claude-opus-5-6
extension DoseStatesL10n on List<DoseState> {
  String get localizedCounts {
    final counts =
        groupFoldBy<DoseState, int>((it) => it, (count, _) => (count ?? 0) + 1);
    return [
      if (isEmpty) t.noDoses,
      for (final state in DoseState.values)
        if (counts[state] case final count?) '${state.localizedName}: $count',
    ].join(', ');
  }
}

/// @agent claude-opus-5-6
extension AdherenceL10n on Adherence {
  String get localizedCounts => total == 0
      ? t.noPastDosesYet
      : [
          for (final (state, count) in [
            (DoseState.taken, taken),
            (DoseState.skipped, skipped),
            (DoseState.missed, missed),
          ])
            '${state.localizedName}: $count',
        ].join('\n');
}
