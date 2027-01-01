// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/settings/schedules/schedule_page.dart';
import 'package:mona/ui/widgets/nested_navigator.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

import 'new_schedule_main_info_page.dart';

/// @agent claude-opus-5-6
class SchedulesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    context.watch<PreferencesService>();
    context.watchOrNull<ScheduleStateProvider>();
    context.watch<MedicationIntakeProvider>();
    context.watch<TodayProvider>();
    final medicationScheduleProvider =
        context.watch<MedicationScheduleProvider>();

    if (medicationScheduleProvider.isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(t.schedules),
        ),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.schedules),
      ),
      body: medicationScheduleProvider.schedules.isEmpty
          ? SafeArea(
              child: Center(
                child: Text(t.addScheduleToGetStarted),
              ),
            )
          : M3EReorderableSegmentedList(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              listPadding: pagePadding +
                  EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              keyBuilder: (index) =>
                  ValueKey(medicationScheduleProvider.schedules[index].id),
              onReorder: (oldIndex, newIndex) =>
                  medicationScheduleProvider.reorder(oldIndex, newIndex),
              children: [
                for (final schedule in medicationScheduleProvider.schedules)
                  TappableListTile(
                    title: schedule.name,
                    fitsTitle: true,
                    colors: context.colorsOf(schedule.id),
                    subtitle: switch (context.regimenOf(schedule)) {
                      final regimen => [
                          regimen.localizedSummary,
                          regimen.localizedFrequency,
                          if (regimen.localizedStatus(
                                  DateFormat.yMMMd(context.intlLanguageTag))
                              case final status?)
                            status,
                          if (context.historyOf(schedule).lastDays(30).percent
                              case final percent?)
                            t.takenInLastDays(percent: percent, count: 30),
                        ].join('\n'),
                    },
                    leading: CircleAvatar(
                      child: Icon(
                        schedule.administrationRoute.icon,
                      ),
                    ),
                    trailing: Icon(Symbols.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              SchedulePage(scheduleId: schedule.id),
                        ),
                      );
                    },
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (context) =>
                const NestedNavigator(initialPage: NewScheduleMainInfoPage()),
          ));
        },
        tooltip: t.addSchedule,
        child: Icon(Symbols.add_rounded),
      ),
    );
  }
}
