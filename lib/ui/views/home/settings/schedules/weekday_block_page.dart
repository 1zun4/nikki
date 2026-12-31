import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/dose_list_card.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/weekday_picker.dart';

/// @agent claude-opus-5-6
class WeekdayBlockPage extends StatefulWidget {
  final WeekdayBlock? block;
  final int number;
  final MedicationSchedule schedule;
  final DoseUnit? unit;
  final bool hasAmounts;

  const WeekdayBlockPage({
    super.key,
    this.block,
    required this.number,
    required this.schedule,
    required this.unit,
    required this.hasAmounts,
  });

  @override
  State<WeekdayBlockPage> createState() => _WeekdayBlockPageState();
}

/// @agent claude-opus-5-6
class _WeekdayBlockPageState extends State<WeekdayBlockPage> {
  late final List<int> _days = [...?widget.block?.daysOfWeek];
  late List<TimedDose> _doses = widget.block?.doses ?? const [];

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.blockNumber(number: widget.number),
      submitButtonLabel: t.ok,
      submitButtonKey: const ValueKey('blockSave'),
      isFormValid: _days.isNotEmpty && _doses.isNotEmpty,
      saveChanges: () => Navigator.of(context)
          .pop(WeekdayBlock(daysOfWeek: _days, doses: _doses)),
      fields: [
        WeekdayPicker(
          selectedDays: _days,
          errorText: WeeklySchedule.validateDaysOfWeek(_days),
          onDayToggled: (day, selected) => setState(() {
            selected ? _days.add(day) : _days.remove(day);
            _days.sort();
          }),
        ),
        FormSpacer(),
        DoseListCard(
          doses: _doses,
          schedule: widget.schedule,
          unit: widget.unit,
          hasAmounts: widget.hasAmounts,
          onChanged: (doses) => setState(() => _doses = doses),
        ),
      ],
    );
  }
}
