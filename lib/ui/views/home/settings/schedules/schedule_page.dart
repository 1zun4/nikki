import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/medication_intake_manager.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/regimen.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/medication_schedule_l10n.dart';
import 'package:mona/i18n/helpers/placement_l10n.dart';
import 'package:mona/i18n/helpers/regimen_l10n.dart';
import 'package:mona/i18n/helpers/supply_item_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/edit_schedule_main_info.dart';
import 'package:mona/ui/views/home/settings/schedules/edit_schedule/regimen_actions.dart';
import 'package:mona/ui/views/home/take_medication_page.dart';
import 'package:mona/ui/widgets/about_compound_tile.dart';
import 'package:mona/ui/widgets/adherence_card.dart';
import 'package:mona/ui/widgets/coming_doses_card.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class SchedulePage extends StatelessWidget {
  final int scheduleId;

  const SchedulePage({super.key, required this.scheduleId});

  Future<void> _edit(BuildContext context, MedicationSchedule schedule) async {
    final schedules = context.read<MedicationScheduleProvider>();
    final navigator = Navigator.of(context);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => EditScheduleMainInfoPage(schedule: schedule),
      ),
    );
    if (navigator.mounted && schedules.getScheduleById(scheduleId) == null) {
      navigator.pop();
    }
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watch<MedicationIntakeProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final schedule =
        context.watch<MedicationScheduleProvider>().getScheduleById(scheduleId);
    if (schedule == null) return const Scaffold();

    final regimen = context.regimenOf(schedule);
    final history = context.historyOf(schedule);
    final today = Date.today();
    final past = history.firstDate.isAfter(today)
        ? const <DoseRecord>[]
        : history.between(history.firstDate, today);
    final lastMonth = today.subtract(const Duration(days: 29));
    final adherence = Adherence.of(past);
    final isAsNeeded = schedule.scheduling is AsNeededSchedule;

    return Scaffold(
      appBar: AppBar(
        title: Text(schedule.name),
        actions: [
          IconButton(
            key: const ValueKey('editSchedule'),
            tooltip: t.editSchedule,
            icon: const Icon(Symbols.edit_rounded),
            onPressed: () => _edit(context, schedule),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _card([
                TappableListTile(
                  leading: CircleAvatar(
                    child: Icon(schedule.administrationRoute.icon),
                  ),
                  title: regimen.localizedSummary,
                  subtitle: regimen.localizedFrequency,
                ),
                if (regimen.siteGroup case final group?
                    when schedule.administrationRoute.usesPlacements)
                  TappableListTile(
                    leading: const Icon(Symbols.workspaces_rounded),
                    title: group.name,
                    subtitle: group.localizedSites(
                        context.watch<PreferencesService>().placementsList),
                  ),
                if (regimen.localizedStatus(
                        DateFormat.yMMMd(context.intlLanguageTag))
                    case final status?)
                  TappableListTile(
                    key: const ValueKey('regimenStatus'),
                    leading: const Icon(Symbols.info_rounded),
                    title: status,
                  ),
                if (regimen.state.note case final note?)
                  TappableListTile(
                    key: const ValueKey('scheduleNote'),
                    leading: const Icon(Symbols.notes_rounded),
                    title: note,
                    subtitle: t.notes,
                  ),
              ]),
              _card([AboutCompoundTile(schedule.molecule)]),
              ..._steps(context, regimen),
              if (!isAsNeeded || adherence.total > 0)
                AdherenceCard([
                  (
                    t.lastDays(count: 30),
                    Adherence.of(
                        past.where((it) => !it.date.isBefore(lastMonth))),
                  ),
                  (t.sinceStart, adherence),
                ]),
              if (regimen.isRunning)
                ComingDosesCard(
                  regimen: regimen,
                  drawOf: (dose) => MedicationIntakeManager(
                    context.read<MedicationIntakeProvider>(),
                    context.watch<SupplyItemProvider>(),
                    context.read<PreferencesService>(),
                  ).drawOf(schedule, dose),
                ),
              ..._supplies(context, schedule),
              _title(context, t.doseHistory),
              _card([
                for (final dose in past.reversed.take(5))
                  DoseTile(dose, showsDate: true),
                TappableListTile(
                  key: const ValueKey('scheduleCalendar'),
                  leading: const Icon(Symbols.calendar_month_rounded),
                  title: t.doseCalendar,
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () =>
                      _open(context, DoseCalendarPage(scheduleId: schedule.id)),
                ),
                TappableListTile(
                  key: const ValueKey('logExtraDose'),
                  leading: const Icon(Symbols.add_circle_rounded),
                  title: isAsNeeded ? t.enterDose : t.enterExtraDose,
                  onTap: () => _open(
                      context, TakeMedicationPage(schedule, isExtra: true)),
                ),
              ]),
              RegimenActions(regimen: regimen),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _steps(BuildContext context, Regimen regimen) {
    final scheduling = switch (regimen.schedule.scheduling) {
      WashoutSchedule(:final scheduling) => scheduling,
      final other => other,
    };
    if (scheduling is! TitrationSchedule) return const [];
    final current = scheduling.stepOn(Date.today(), regimen.schedule.startDate);
    return [
      _title(context, t.steps),
      _card([
        for (final step in scheduling.steps)
          TappableListTile(
            leading: Icon(step == current
                ? Symbols.play_arrow_rounded
                : Symbols.stairs_rounded),
            title: [
              t.fromWeek(week: step.startWeek),
              if (step == current) t.currentStep,
            ].join(' • '),
            subtitle: [
              if (regimen.schedule.localizedDose(
                      (time: null, dose: step.dose, draw: step.draw))
                  case final dose? when !regimen.state.reminderOnly)
                dose,
              step.scheduling.localizedFrequency,
            ].join(' • '),
          ),
      ]),
    ];
  }

  List<Widget> _supplies(BuildContext context, MedicationSchedule schedule) {
    final supplies = context.watch<SupplyItemProvider>();
    final items = supplies.getItemsForMedication(
      schedule.molecule,
      schedule.administrationRoute,
      schedule.ester,
    );
    return [
      if (items.isNotEmpty) ...[
        _title(context, t.whatIsLeft),
        _card([
          for (final item in items)
            TappableListTile(
              leading: const Icon(Symbols.inventory_2_rounded),
              title: item.name,
              subtitle: supplies.historyOf(item.id) != null
                  ? supplies.localizedVial(item)
                  : item.localizedConcentrationAndRemaining,
            ),
        ]),
      ],
    ];
  }

  Widget _title(BuildContext context, String text) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: contentInset, vertical: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _card(List<Widget> children) => M3ESegmentedColumn(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(vertical: 8),
        children: children,
      );
}
