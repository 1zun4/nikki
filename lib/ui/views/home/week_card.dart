import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/dose_history.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/medication_intake_provider.dart';
import 'package:mona/data/providers/medication_schedule_provider.dart';
import 'package:mona/data/providers/schedule_state_provider.dart';
import 'package:mona/data/providers/today_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/extensions/week_start.dart';
import 'package:mona/ui/views/home/dose_calendar_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class WeekCard extends StatelessWidget {
  const WeekCard({super.key});

  void _openCalendar(BuildContext context, [Date? date]) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => DoseCalendarPage(date: date)),
      );

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watch<PreferencesService>();
    context.watch<MedicationIntakeProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final first = context.startOfWeek(Date.today());
    final last = first.add(const Duration(days: 6));
    final doses = [
      for (final schedule
          in context.watch<MedicationScheduleProvider>().schedules)
        ...context
            .historyOf(schedule)
            .between(first, last)
            .where((it) => it.isPlannedDose),
    ];
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: Theme.of(context).colorScheme.surface,
      children: [
        TappableListTile(
          key: const ValueKey('openCalendar'),
          leading: const Icon(Symbols.calendar_month_rounded),
          title: t.thisWeek,
          trailing: const Icon(Symbols.chevron_right_rounded),
          onTap: () => _openCalendar(context),
        ),
        Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 7; i++)
                  if (first.add(Duration(days: i)) case final date)
                    Expanded(
                      child: _Day(
                        date: date,
                        doses: [
                          for (final dose in doses)
                            if (dose.date == date) dose,
                        ],
                        onTap: () => _openCalendar(context, date),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  final Date date;
  final List<DoseRecord> doses;
  final VoidCallback onTap;

  const _Day({required this.date, required this.doses, required this.onTap});

  DoseState? get _state {
    final states = doses.map((it) => it.state).toSet();
    return const [
      DoseState.missed,
      DoseState.open,
      DoseState.skipped,
      DoseState.planned,
      DoseState.taken,
    ].where(states.contains).firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taken = doses.where((it) => it.state == DoseState.taken).length;
    return Semantics(
      button: true,
      label: context.doseDay(date, doses),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: ValueKey('week_${date.weekday}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _fitted(
                date.format(DateFormat('ccccc', context.intlLanguageTag)),
                date.isToday
                    ? theme.textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w900)
                    : theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 32,
                child: switch (_state) {
                  final state? => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: DoseStateAvatar(state, radius: 16),
                    ),
                  null => Icon(
                      Symbols.remove_rounded,
                      color: theme.colorScheme.outlineVariant,
                    ),
                },
              ),
              const SizedBox(height: 4),
              _fitted(
                doses.isEmpty ? '' : '$taken/${doses.length}',
                theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fitted(String text, TextStyle? style) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: style),
      );
}
