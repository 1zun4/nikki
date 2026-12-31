import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/schedule_change.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/administration_route_l10n.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/schedule_state_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension RegimenL10n on Regimen {
  DueDose get currentDose =>
      doseOn(Date.today(), time: TimeOfDay.fromDateTime(clock.now()));

  String get localizedSummary => [
        if (schedule.localizedDose(currentDose) case final dose?) dose,
        schedule.molecule.localizedNameWithEster(schedule.ester),
        schedule.administrationRoute.localizedName,
      ].join(' • ');

  String get localizedFrequency => [
        schedule.localizedFrequency,
        for (final phase in phasesOn(Date.today()))
          if (phase.kind == PhaseKind.step)
            phase.scheduling!.localizedFrequency,
        if (state.reminderOnly) t.reminderOnly,
        if (state.mealTiming case final timing?) timing.localizedName,
      ].join(' • ');

  String? localizedStatus(DateFormat format) => switch (status) {
        RegimenStatus.paused =>
          t.pausedSince(date: statusSince!.format(format)),
        RegimenStatus.ended => t.endedOn(date: statusSince!.format(format)),
        RegimenStatus.active => switch (state.endDate) {
            final end? when isOver => t.endDatePassed(date: end.format(format)),
            final end? => t.endsOn(date: end.format(format)),
            null => null,
          },
      };
}

/// @agent claude-opus-5-6
extension DueDoseL10n on MedicationSchedule {
  String? localizedDose(DueDose due, {DoseUnit? unit}) =>
      due.dose == Decimal.zero
          ? null
          : molecule.localizedAmount(due.dose, dosingBasis, unit: unit);
}

/// @agent claude-opus-5-6
extension PhaseL10n on Phase {
  String localizedFor(MedicationSchedule schedule) => switch (kind) {
        PhaseKind.daysOn => t.daysOnCount(count: length),
        PhaseKind.daysOff => t.daysOffCount(count: length),
        PhaseKind.weeksOn => t.weeksOnCount(count: length),
        PhaseKind.weeksOff => t.weeksOffCount(count: length),
        PhaseKind.step => [
            if (dose case final dose?)
              schedule.molecule.localizedAmount(dose, schedule.dosingBasis),
            scheduling!.localizedFrequency,
          ].join(' • '),
      };
}
