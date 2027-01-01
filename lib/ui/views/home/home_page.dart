// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/controllers/slots_builder.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/intake_slot.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/intake_time_provider.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/symptom_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/symptom_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/daily_backup.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/services/reminder_notes.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/views/home/daily_backup_notice.dart';
import 'package:mona/ui/views/home/intake_tile.dart';
import 'package:mona/ui/views/home/overdue_doses_page.dart';
import 'package:mona/ui/views/home/split_by_day.dart';
import 'package:mona/ui/views/home/stock_notices_card.dart';
import 'package:mona/ui/views/home/symptom_question.dart';
import 'package:mona/ui/views/home/take_together.dart';
import 'package:mona/ui/views/home/week_card.dart';
import 'package:mona/ui/views/symptoms/symptoms_page.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // needed for the titles and intake cards
    final today = context.watch<TodayProvider>().today;
    context.watch<IntakeTimeProvider>(); // needed for the daily intake cards
    final preferences = context.watch<PreferencesService>();
    final scheduleProvider = context.watch<MedicationScheduleProvider>();
    final scheduleStateProvider = context.watchOrNull<ScheduleStateProvider>();
    final intakeProvider = context.watch<MedicationIntakeProvider>();
    final reminderNotes = context.watchOrNull<ReminderNotesState>();
    final daily = context.watch<DailyBackup>();
    final symptoms = context.watchOrNull<SymptomProvider>();
    final question = preferences.asksForSymptoms
        ? symptoms?.questionOn(
            today,
            firstDose: intakeProvider.firstTakenLocalDate,
          )
        : null;

    final limits = preferences.stockLimits;
    final notices = [
      for (final notice in context.watchSupplyNotices())
        if (notice.part.stage == VialStage.inUse && notice.isUrgent(limits))
          notice,
    ];

    final cards = <Widget>[
      if (daily.hasFailed) const DailyBackupNotice(),
      if (notices.isNotEmpty) StockNoticesCard(notices, limits: limits),
      if (question case (:final firstDay, :final lastDay))
        SymptomQuestion(firstDay: firstDay, lastDay: lastDay),
    ];

    final occurrences = splitByDay(
      SlotsBuilder(
        intakeProvider,
        scheduleProvider,
        scheduleStateProvider?.regimenOf ?? Regimen.new,
      ).intakeSlots(),
      scheduleOrder: scheduleProvider.schedules.map((s) => s.id).toList(),
    );

    return MainPageWrapper(
      isLoading: scheduleProvider.isLoading ||
          intakeProvider.isLoading ||
          (scheduleStateProvider?.isLoading ?? false) ||
          (symptoms?.isLoading ?? false) ||
          (reminderNotes?.isPending ?? false),
      isEmpty: scheduleProvider.schedules.isEmpty &&
          cards.isEmpty &&
          (symptoms?.isEmpty ?? true),
      emptyMessage: t.empty_home,
      child: SingleChildScrollView(
        child: Padding(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...cards,
              if (occurrences.overdue.isNotEmpty) ...[
                _SectionTitle(t.overdue),
                _IntakeCardList(occurrences.overdue.take(3).toList()),
                _OverdueReviewCard(occurrences.overdue.length),
              ],
              if (occurrences.today.isNotEmpty ||
                  occurrences.overdue.isEmpty) ...[
                _SectionTitle(_todayTitle(context)),
                if (occurrences.today.isEmpty)
                  _NoIntakesDueCard()
                else
                  _IntakeCardList(
                    occurrences.today,
                    together: occurrences.today.dueTogether(
                      MedicationIntakeManager(
                        intakeProvider,
                        context.watch<SupplyItemProvider>(),
                        preferences,
                        context.regimens,
                      ),
                    ),
                  ),
              ],
              if (scheduleProvider.schedules
                  .any((it) => it.scheduling is! AsNeededSchedule))
                const WeekCard(),
              if (symptoms != null) _SymptomsCard(symptoms),
              if (occurrences.asNeeded.isNotEmpty) ...[
                _SectionTitle(t.asNeeded),
                _IntakeCardList(occurrences.asNeeded),
              ],
              if (occurrences.upcoming.isNotEmpty) ...[
                _SectionTitle(t.upcoming),
                _IntakeCardList(occurrences.upcoming),
              ],
              const SizedBox(height: borderPadding),
            ],
          ),
        ),
      ),
    );
  }

  String _todayTitle(BuildContext context) {
    final formatted =
        Date.today().format(DateFormat.MMMMEEEEd(context.intlLanguageTag));
    return formatted.replaceRange(
        0, 1, formatted.substring(0, 1).toUpperCase());
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
      child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
    );
  }
}

/// @agent claude-opus-5-6
class _IntakeCardList extends StatelessWidget {
  const _IntakeCardList(this.occurrences, {this.together = const {}});

  final List<IntakeSlot> occurrences;
  final Map<IntakeSlot, List<IntakeSlot>> together;

  @override
  Widget build(BuildContext context) {
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: Theme.of(context).colorScheme.surface,
      children: [
        for (final slot in occurrences) ...[
          IntakeTile(slot),
          if (together[slot] case final slots?) TakeTogetherTile(slots),
        ],
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _OverdueReviewCard extends StatelessWidget {
  const _OverdueReviewCard(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: Theme.of(context).colorScheme.surface,
      children: [
        TappableListTile(
          key: const ValueKey('overdueReview'),
          leading: const Icon(Symbols.checklist_rounded),
          title: t.overdueReview(count: count),
          subtitle: t.overdueReviewHint,
          trailing: context.isNarrow
              ? null
              : const Icon(Symbols.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const OverdueDosesPage()),
          ),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _SymptomsCard extends StatelessWidget {
  const _SymptomsCard(this.symptoms);

  final SymptomProvider symptoms;

  @override
  Widget build(BuildContext context) {
    final symptom = symptoms.symptoms.firstOrNull;
    final check = symptoms.checks.where((it) => it.feltFine).firstOrNull;
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: Theme.of(context).colorScheme.surface,
      children: [
        TappableListTile(
          key: const ValueKey('openSymptoms'),
          leading: const Icon(Symbols.sick_rounded),
          title: t.symptoms,
          subtitle: switch ((symptom, check)) {
            (null, null) => t.noSymptomsYet,
            (final symptom?, final check)
                when check == null || !check.lastDay.isAfter(symptom.lastDay) =>
              [
                symptom.localizedName,
                symptom.lastDay.localizedShort(context.intlLanguageTag),
              ].join(' • '),
            (_, final check) => [
                t.feltFine,
                context.localizedPeriod(check!.firstDay, check.lastDay),
              ].join(' • '),
          },
          trailing: context.isNarrow
              ? null
              : const Icon(Symbols.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SymptomsPage()),
          ),
        ),
      ],
    );
  }
}

class _NoIntakesDueCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: theme.colorScheme.surface,
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.tertiaryContainer,
            child: Icon(
              Symbols.check_rounded,
              color: theme.colorScheme.onTertiaryContainer,
            ),
          ),
          title: Text(t.allDone, style: theme.textTheme.titleMedium),
          subtitle: Text(t.noIntakesDue),
        ),
      ],
    );
  }
}
