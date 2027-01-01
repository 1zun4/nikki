import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/i18n/helpers/half_life_l10n.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';

/// @agent claude-opus-5-6
class HoursController extends TextEditingController {
  HoursController({super.text, this.unit = TimeUnit.days});

  TimeUnit unit;

  Decimal? get hours => switch (text.toDecimalOrNull) {
        final value? when Timespan.isUsable(value.toDouble()) =>
          value * Decimal.fromInt(unit.inHours),
        _ => null,
      };

  String? get error => text.isEmpty ? null : strictlyPositiveDecimal(text);
}

/// @agent claude-opus-5-6
class HoursField extends StatelessWidget {
  final HoursController controller;
  final String label;
  final String name;
  final VoidCallback onChanged;

  const HoursField({
    super.key,
    required this.controller,
    required this.label,
    required this.name,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormTextField(
            controller: controller,
            label: label,
            fieldKey: ValueKey(name),
            suffixText: controller.unit.nameFor(2),
            errorText: controller.error,
            onChanged: onChanged,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: M3EToggleButtonGroup(
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.sm,
              selectedIndex: controller.unit.index,
              onSelectedIndexChanged: (index) {
                if (index == null) return;
                controller.unit = TimeUnit.values[index];
                onChanged();
              },
              actions: [
                for (final unit in TimeUnit.values)
                  M3EToggleButtonGroupAction(
                    label: Text(
                      unit.nameFor(2),
                      key: ValueKey('${name}_${unit.name}'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      );
}
