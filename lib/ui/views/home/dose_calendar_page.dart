import 'package:collection/collection.dart';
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
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/dose_state_look.dart';
import 'package:mona/ui/extensions/week_start.dart';
import 'package:mona/ui/widgets/adherence_card.dart';
import 'package:mona/ui/widgets/dose_tile.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class DoseCalendarPage extends StatefulWidget {
  final int? scheduleId;
  final Date? date;

  const DoseCalendarPage({super.key, this.scheduleId, this.date});

  @override
  State<DoseCalendarPage> createState() => _DoseCalendarPageState();
}

class _DoseCalendarPageState extends State<DoseCalendarPage> {
  late int? _scheduleId = widget.scheduleId;
  late Date _selected = widget.date ?? Date.today();
  late Date _month = _firstOf(_selected);
  DoseState? _state;
  bool _isList = false;

  Date _firstOf(Date date) => Date(year: date.year, month: date.month);

  void _showMonth(Date month) => setState(() {
        _month = month;
        final today = Date.today();
        _selected = _firstOf(today) == month ? today : month;
      });

  @override
  Widget build(BuildContext context) {
    context.watch<TodayProvider>();
    context.watch<PreferencesService>();
    context.watch<MedicationIntakeProvider>();
    context.watchOrNull<ScheduleStateProvider>();
    final schedules = context.watch<MedicationScheduleProvider>().schedules;
    final scheduleId =
        schedules.any((it) => it.id == _scheduleId) ? _scheduleId : null;
    final histories = [
      for (final schedule in schedules)
        if (scheduleId == null || schedule.id == scheduleId)
          context.historyOf(schedule),
    ];
    final today = Date.today();
    final inTwoMonths = today.addMonths(2);
    final lastDay =
        _firstOf(today).addMonths(3).subtract(const Duration(days: 1));
    final horizon = inTwoMonths.isAfter(lastDay) ? lastDay : inTwoMonths;
    final nextMonth = _month.addMonths(1);
    final end = nextMonth.subtract(const Duration(days: 1));
    final all = [
      for (final history in histories)
        ...history.between(_month, end.isAfter(horizon) ? horizon : end),
    ].sortedBy((it) => it.dateTime);
    final shown =
        all.where((it) => _state == null || it.state == _state).toList();
    final first = minBy(histories.map((it) => it.firstDate), (it) => it.value);
    final entries = _isList
        ? _listEntries(shown, today)
        : <Object>[
            _selected,
            ...shown.where((it) => it.date == _selected),
          ];

    return Scaffold(
      appBar: AppBar(title: Text(t.doseCalendar)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding,
              sliver: SliverList.list(
                children: [
                  M3EToggleButtonGroup(
                    key: const ValueKey('calendarMode'),
                    type: M3EButtonGroupType.connected,
                    size: M3EButtonSize.xs,
                    selectedIndex: _isList ? 1 : 0,
                    onSelectedIndexChanged: (index) {
                      if (index != null) setState(() => _isList = index == 1);
                    },
                    actions: [
                      M3EToggleButtonGroupAction(label: Text(t.calendarMonth)),
                      M3EToggleButtonGroupAction(label: Text(t.calendarList)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (schedules.length > 1)
                    FormDropdownField<int?>(
                      key: const ValueKey('calendarSchedule'),
                      label: t.schedule,
                      value: scheduleId,
                      items: [
                        DropdownMenuItem(child: Text(t.allSchedules)),
                        for (final schedule in schedules)
                          DropdownMenuItem(
                            value: schedule.id,
                            child: Text(
                              schedule.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (id) => setState(() => _scheduleId = id),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final state in DoseState.values)
                          FilterChip(
                            key: ValueKey('calendarState_${state.name}'),
                            avatar: Icon(state.icon),
                            showCheckmark: false,
                            label: Text(state.localizedName),
                            selected: _state == state,
                            onSelected: (selected) => setState(
                                () => _state = selected ? state : null),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        key: const ValueKey('previousMonth'),
                        tooltip: t.previousMonth,
                        icon: const Icon(Symbols.chevron_left_rounded),
                        onPressed: first != null && first.isBefore(_month)
                            ? () => _showMonth(_month.addMonths(-1))
                            : null,
                      ),
                      Expanded(
                        child: Text(
                          _month.format(
                              DateFormat.yMMMM(context.intlLanguageTag)),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('nextMonth'),
                        tooltip: t.nextMonth,
                        icon: const Icon(Symbols.chevron_right_rounded),
                        onPressed: nextMonth.isAfter(horizon)
                            ? null
                            : () => _showMonth(nextMonth),
                      ),
                    ],
                  ),
                  if (!_isList)
                    _MonthGrid(
                      month: _month,
                      doses: shown.groupListsBy((it) => it.date),
                      selected: _selected,
                      onSelected: (date) => setState(() => _selected = date),
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: pagePadding,
              sliver: SliverList.builder(
                itemCount: entries.length,
                itemBuilder: (context, index) => switch (entries[index]) {
                  final DoseRecord dose => DoseTile(dose),
                  final Date date => Padding(
                      padding: const EdgeInsets.fromLTRB(
                          contentInset, 16, contentInset, 4),
                      child: Text(
                        context.doseDate(date),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
            SliverPadding(
              padding: pagePadding,
              sliver: SliverList.list(
                children: [
                  if (_isList ? shown.isEmpty : entries.length == 1)
                    Padding(
                      padding: const EdgeInsets.all(contentInset),
                      child: Text(t.noDoses),
                    ),
                  const SizedBox(height: borderPadding),
                  if (!_month.isAfter(today))
                    AdherenceCard([
                      (
                        _month
                            .format(DateFormat.yMMMM(context.intlLanguageTag)),
                        Adherence.of(all.where((it) => !it.date.isAfterToday)),
                      ),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Object> _listEntries(List<DoseRecord> doses, Date today) {
    final byDate = doses.groupListsBy((it) => it.date);
    final dates = [
      ...byDate.keys.where((it) => !it.isAfter(today)).toList().reversed,
      ...byDate.keys.where((it) => it.isAfter(today)),
    ];
    return [
      for (final date in dates) ...[date, ...byDate[date]!],
    ];
  }
}

class _MonthGrid extends StatelessWidget {
  final Date month;
  final Map<Date, List<DoseRecord>> doses;
  final Date selected;
  final ValueChanged<Date> onSelected;

  const _MonthGrid({
    required this.month,
    required this.doses,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = context.startOfWeek(month);
    final next = month.addMonths(1);
    final weekdays = DateFormat('ccccc', context.intlLanguageTag);
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    first.add(Duration(days: i)).format(weekdays),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ),
          ],
        ),
        for (var week = first;
            week.isBefore(next);
            week = week.add(const Duration(days: 7)))
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: switch (week.add(Duration(days: i))) {
                    final date
                        when date.month == month.month &&
                            date.year == month.year =>
                      _DayCell(
                        date: date,
                        doses: doses[date] ?? const [],
                        isSelected: date == selected,
                        onTap: () => onSelected(date),
                      ),
                    _ => const SizedBox.shrink(),
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final Date date;
  final List<DoseRecord> doses;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayCell({
    required this.date,
    required this.doses,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final states = doses.map((it) => it.state).toSet();
    return Semantics(
      button: true,
      selected: isSelected,
      label: context.doseDay(date, doses),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('day_${date.month}_${date.day}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color:
                isSelected ? theme.colorScheme.surfaceContainerHighest : null,
            border: date.isToday
                ? Border.all(color: theme.colorScheme.outline)
                : null,
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${date.day}', style: theme.textTheme.bodyMedium),
              ),
              SizedBox(
                width: 32,
                height: 32,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final state in DoseState.values)
                      if (states.contains(state)) DoseStateMark(state),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
