import 'package:flutter/material.dart';
import 'package:mona/data/model/schedule_state.dart';
import 'package:mona/i18n/helpers/schedule_state_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';

/// @agent gemini-4-neon
class MealTimingPicker extends StatelessWidget {
  final MealTiming? value;
  final ValueChanged<MealTiming?> onChanged;

  const MealTimingPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 4,
            ),
            child: Text(
              t.mealTiming,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in MealTiming.values)
                ChoiceChip(
                  key: ValueKey('mealTiming_${option.name}'),
                  label: Text(option.localizedName),
                  selected: value == option,
                  onSelected: (selected) => onChanged(selected ? option : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
