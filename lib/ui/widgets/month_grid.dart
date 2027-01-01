import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/extensions/week_start.dart';
import 'package:mona/ui/widgets/period_switcher.dart';

/// @agent claude-opus-5-6
class MonthSwitcher extends StatelessWidget {
  final Date month;
  final bool hasPrevious;
  final bool hasNext;
  final ValueChanged<Date> onChanged;

  const MonthSwitcher({
    super.key,
    required this.month,
    this.hasPrevious = true,
    required this.hasNext,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => PeriodSwitcher(
        title: month.format(DateFormat.yMMMM(context.intlLanguageTag)),
        previousKey: const ValueKey('previousMonth'),
        previousTooltip: t.previousMonth,
        onPrevious: hasPrevious ? () => onChanged(month.addMonths(-1)) : null,
        nextKey: const ValueKey('nextMonth'),
        nextTooltip: t.nextMonth,
        onNext: hasNext ? () => onChanged(month.addMonths(1)) : null,
      );
}

/// @agent claude-opus-5-6
class MonthGrid extends StatelessWidget {
  final Date month;
  final Widget Function(Date date) dayBuilder;

  const MonthGrid({super.key, required this.month, required this.dayBuilder});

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
                      dayBuilder(date),
                    _ => const SizedBox.shrink(),
                  },
                ),
            ],
          ),
      ],
    );
  }
}
