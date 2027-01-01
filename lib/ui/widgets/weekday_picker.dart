// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
// SPDX-FileContributor: Hexyliae
//
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/translations.g.dart';

typedef WeekdayToggleCallback = void Function(int day, bool selected);

/// @agent claude-opus-5-6
class WeekdayPicker extends StatelessWidget {
  static const List<int> _weekdays = [1, 2, 3, 4, 5, 6, 7];

  final List<int> selectedDays;
  final WeekdayToggleCallback onDayToggled;
  final String? errorText;

  const WeekdayPicker({
    super.key,
    required this.selectedDays,
    required this.onDayToggled,
    this.errorText,
  });

  void _toggle(List<int> days, bool selected) {
    for (final day in days) {
      onDayToggled(day, selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missing = [
      for (final day in _weekdays)
        if (!selectedDays.contains(day)) day,
    ];
    final weekdayFormat = DateFormat.E(context.intlLanguageTag);

    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (errorText != null)
            Text(
              errorText!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall!
                  .copyWith(color: theme.colorScheme.error),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: _weekdays.map((day) {
              final isSelected = selectedDays.contains(day);
              return FilterChip(
                label: Text(_weekdayName(weekdayFormat, day)),
                selected: isSelected,
                showCheckmark: false,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                onSelected: (selected) => onDayToggled(day, selected),
              );
            }).toList(),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                key: const ValueKey('everyWeekday'),
                onPressed:
                    missing.isEmpty ? null : () => _toggle(missing, true),
                child: Text(t.everyDay),
              ),
              TextButton(
                key: const ValueKey('noWeekday'),
                onPressed: selectedDays.isEmpty
                    ? null
                    : () => _toggle(selectedDays.toList(), false),
                child: Text(t.clearDays),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Jan 1, 2024 is a Monday, so DateTime(2024, 1, day) maps 1..7 to Mon..Sun.
  String _weekdayName(DateFormat format, int day) =>
      format.format(DateTime(2024, 1, day));
}
