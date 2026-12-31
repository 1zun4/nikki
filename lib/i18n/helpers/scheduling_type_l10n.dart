// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/translations.g.dart';

/// @agent claude-opus-5-6
extension SchedulingTypeL10n on SchedulingType {
  String get localizedName => switch (this) {
        SchedulingType.daily => t.scheduleFrequencyDaily,
        SchedulingType.intervalDays => t.scheduleFrequencyInterval,
        SchedulingType.weekly => t.scheduleFrequencyWeekly,
        SchedulingType.monthly => t.scheduleFrequencyMonthly,
        SchedulingType.blocks => t.scheduleFrequencyBlocks,
        SchedulingType.cycle => t.scheduleFrequencyCycle,
        SchedulingType.titration => t.scheduleFrequencyTitration,
        SchedulingType.asNeeded => t.scheduleFrequencyAsNeeded,
      };

  String get localizedDescription => switch (this) {
        SchedulingType.daily => t.scheduleFrequencyDailyDescription,
        SchedulingType.intervalDays => t.scheduleFrequencyIntervalDescription,
        SchedulingType.weekly => t.scheduleFrequencyWeeklyDescription,
        SchedulingType.monthly => t.scheduleFrequencyMonthlyDescription,
        SchedulingType.blocks => t.scheduleFrequencyBlocksDescription,
        SchedulingType.cycle => t.scheduleFrequencyCycleDescription,
        SchedulingType.titration => t.scheduleFrequencyTitrationDescription,
        SchedulingType.asNeeded => t.scheduleFrequencyAsNeededDescription,
      };
}
