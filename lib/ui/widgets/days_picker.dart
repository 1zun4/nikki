import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/i18n/helpers/dose_history_l10n.dart';
import 'package:mona/ui/widgets/month_grid.dart';

/// @agent claude-opus-5-6
class DaysPicker extends StatefulWidget {
  final Set<Date> days;
  final Date lastDay;
  final ValueChanged<Set<Date>> onChanged;

  const DaysPicker({
    super.key,
    required this.days,
    required this.lastDay,
    required this.onChanged,
  });

  @override
  State<DaysPicker> createState() => _DaysPickerState();
}

/// @agent claude-opus-5-6
class _DaysPickerState extends State<DaysPicker> {
  late Date _month = _firstOf(widget.days.fold(null, _later) ?? widget.lastDay);

  Date _later(Date? a, Date b) => a == null || a.isBefore(b) ? b : a;

  Date _firstOf(Date date) => Date(year: date.year, month: date.month);

  void _toggle(Date date) => widget.onChanged(
        widget.days.contains(date)
            ? widget.days.difference({date})
            : {...widget.days, date},
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MonthSwitcher(
          month: _month,
          hasNext: _month.isBefore(_firstOf(widget.lastDay)),
          onChanged: (month) => setState(() => _month = month),
        ),
        MonthGrid(
          month: _month,
          dayBuilder: (date) => _DayToggle(
            date: date,
            isSelected: widget.days.contains(date),
            onTap: date.isAfter(widget.lastDay) && !widget.days.contains(date)
                ? null
                : () => _toggle(date),
          ),
        ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _DayToggle extends StatelessWidget {
  final Date date;
  final bool isSelected;
  final VoidCallback? onTap;

  const _DayToggle({
    required this.date,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = switch (onTap) {
      null => theme.disabledColor,
      _ when isSelected => scheme.onPrimaryContainer,
      _ => scheme.onSurface,
    };
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: context.doseDate(date),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: ValueKey('pickDay_${date.month}_${date.day}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isSelected ? scheme.primaryContainer : null,
            border: date.isToday ? Border.all(color: scheme.outline) : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  '${date.day}',
                  style: theme.textTheme.bodyMedium?.copyWith(color: color),
                ),
                if (isSelected)
                  Icon(Symbols.check_rounded, size: 16, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
