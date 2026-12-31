// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:intl/intl.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/administration_route_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent gemini-4-neon
extension MedicationScheduleL10n on MedicationSchedule {
  String get localizedSummary =>
      '${molecule.localizedAmount(dose, dosingBasis)} • '
      '${molecule.localizedNameWithEster(ester)} • '
      '${administrationRoute.localizedName}';

  String get localizedFrequency => scheduling.localizedFrequency;

  String get localizedSummaryWithFrequency =>
      '$localizedSummary\n$localizedFrequency';
}

/// @agent claude-opus-5-6
extension SchedulingStrategyL10n on SchedulingStrategy {
  String get localizedFrequency {
    return switch (this) {
      IntervalDaysSchedule(intervalDays: final n) =>
        t.scheduleFrequencyEveryNDays(count: n),
      DynamicIntervalSchedule(intervalDays: final n) =>
        t.scheduleFrequencyEveryNDays(count: n),
      DailySchedule _ => t.scheduleFrequencyEveryNDays(count: 1),
      WeeklySchedule(:final daysOfWeek) => localizedWeekdays(daysOfWeek),
      MonthlySchedule(:final dayOfMonth, :final intervalMonths) =>
        t.scheduleFrequencyOnDayEveryNMonths(
            count: intervalMonths, day: dayOfMonth),
      AsNeededSchedule _ => t.scheduleFrequencyAsNeeded,
      CycleSchedule(:final daysOn, :final daysOff) =>
        '${t.daysOnCount(count: daysOn)}, ${t.daysOffCount(count: daysOff)}',
      BlocksSchedule(:final blocks) => blocks
          .map((block) => localizedWeekdays(block.daysOfWeek))
          .toSet()
          .join(' • '),
      TitrationSchedule(:final steps) => t.titrationSteps(count: steps.length),
      WashoutSchedule(:final weeksOn, :final weeksOff, :final scheduling) => [
          scheduling.localizedFrequency,
          '${t.weeksOnCount(count: weeksOn)}, '
              '${t.weeksOffCount(count: weeksOff)}',
        ].join(' • '),
    };
  }
}

/// @agent claude-opus-5-6
String localizedWeekdays(List<int> daysOfWeek) {
  if (daysOfWeek.length == 7) return t.scheduleFrequencyEveryNDays(count: 1);
  final formatter = DateFormat.E(
      intlSafeLanguageTag(LocaleSettings.currentLocale.languageTag));
  final days =
      daysOfWeek.map((d) => formatter.format(DateTime(2024, 1, d))).join(', ');
  return days[0].toUpperCase() + days.substring(1);
}
