import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/administration_route.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/medication_schedule.dart';
import 'package:mona/data/model/scheduling_strategy.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/home/settings/schedules/scheduling_fields.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';

/// @agent claude-opus-5-6
class TitrationStepPage extends StatefulWidget {
  final TitrationStep? step;
  final int? startWeek;
  final Decimal? dose;
  final SchedulingStrategy? scheduling;
  final Set<int> takenWeeks;
  final MedicationSchedule schedule;
  final DoseUnit? unit;

  const TitrationStepPage({
    super.key,
    this.step,
    this.startWeek,
    this.dose,
    this.scheduling,
    required this.takenWeeks,
    required this.schedule,
    required this.unit,
  });

  @override
  State<TitrationStepPage> createState() => _TitrationStepPageState();
}

/// @agent claude-opus-5-6
class _TitrationStepPageState extends State<TitrationStepPage> {
  late final _weekController = TextEditingController(
      text: '${widget.step?.startWeek ?? widget.startWeek ?? ''}');
  late final _amountController = TextEditingController(
    text: switch (widget.step?.dose ?? widget.dose) {
      final dose? => widget.schedule.molecule.localizedAmountNumber(
          dose,
          widget.schedule.dosingBasis,
          unit: widget.unit,
        ),
      null => '',
    },
  );
  late final _drawController =
      TextEditingController(text: widget.step?.draw ?? '');
  late SchedulingStrategy? _scheduling =
      widget.step?.scheduling ?? widget.scheduling;

  String? get _weekError =>
      requiredStrictlyPositiveInt(_weekController.text) ??
      (_weekController.text.toInt > maxWeeks
          ? t.mustBeAtMost(max: maxWeeks)
          : null) ??
      (widget.takenWeeks.contains(_weekController.text.toInt)
          ? t.startWeekTaken
          : null);

  String? get _amountError =>
      MedicationSchedule.validateDose(_amountController.text);

  Decimal? get _dose => switch (_amountController.text.toDecimalOrNull) {
        final entered? when _amountError == null =>
          widget.schedule.molecule.toStoredAmount(
            entered,
            widget.schedule.dosingBasis,
            unit: widget.unit,
          ),
        _ => null,
      };

  void _save() {
    final draw = _drawController.text.trim();
    Navigator.of(context).pop(TitrationStep(
      startWeek: _weekController.text.toInt,
      dose: _dose!,
      draw: draw.isEmpty ? null : draw,
      scheduling: _scheduling!,
    ));
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _weekController.dispose();
    _amountController.dispose();
    _drawController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.scheduleFrequencyTitration,
      submitButtonLabel: t.ok,
      submitButtonKey: const ValueKey('stepSave'),
      isFormValid:
          _weekError == null && _amountError == null && _scheduling != null,
      saveChanges: _save,
      fields: [
        FormTextField(
          controller: _weekController,
          label: t.startWeek,
          fieldKey: const ValueKey('stepWeek'),
          errorText: _weekError,
          onChanged: _refresh,
          inputType: TextInputType.number,
          regexFormatter: RegexPatterns.intNumber,
        ),
        FormTextField(
          controller: _amountController,
          label: t.amount,
          fieldKey: const ValueKey('stepAmount'),
          suffixText: widget.schedule.molecule.localizedDisplayUnit(
            widget.schedule.dosingBasis,
            unit: widget.unit,
          ),
          errorText: _amountError,
          onChanged: _refresh,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
        ),
        if (widget.schedule.administrationRoute ==
            AdministrationRoute.injection) ...[
          FormTextField(
            controller: _drawController,
            label: t.draw,
            fieldKey: const ValueKey('stepDraw'),
            onChanged: _refresh,
            inputType: TextInputType.text,
          ),
          FormInfoText(infoText: t.drawHint),
        ],
        FormSpacer(),
        SchedulingFields(
          initial: _scheduling,
          schedule: widget.schedule.copyWith(dose: _dose ?? Decimal.zero),
          unit: widget.unit,
          hasAmounts: _dose != null,
          isStep: true,
          onChanged: (scheduling) => setState(() => _scheduling = scheduling),
        ),
      ],
    );
  }
}
