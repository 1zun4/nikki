import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class NewWeightPage extends StatefulWidget {
  final Measurement? existing;

  const NewWeightPage({super.key, this.existing});

  @override
  State<NewWeightPage> createState() => _NewWeightPageState();
}

/// @agent gemini-4-neon
class _NewWeightPageState extends State<NewWeightPage> {
  late final TextEditingController _weightController;
  late final TextEditingController _fatPctController;
  late final TextEditingController _muscleController;
  late final TextEditingController _waterPctController;
  late final TextEditingController _visceralFatController;
  late final TextEditingController _boneController;
  late DateTime _dateTime;
  late final WeightUnit _weightUnit;
  bool _valueEdited = false;

  bool get _isEditingSingle => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<PreferencesService>();
    final existing = widget.existing;
    _weightUnit = existing != null && WeightUnit.parse(existing.unit) != null
        ? WeightUnit.parse(existing.unit)!
        : prefs.weightUnit;
    _dateTime = existing?.time ?? clock.now();
    _weightController = TextEditingController(
      text: existing?.kind == MeasurementKind.weight
          ? _formatInput(existing!.value)
          : '',
    );
    _fatPctController = TextEditingController(
      text: existing?.kind == MeasurementKind.fatPct
          ? _formatInput(existing!.value)
          : '',
    );
    _muscleController = TextEditingController(
      text: existing?.kind == MeasurementKind.muscle
          ? _formatInput(existing!.value)
          : '',
    );
    _waterPctController = TextEditingController(
      text: existing?.kind == MeasurementKind.waterPct
          ? _formatInput(existing!.value)
          : '',
    );
    _visceralFatController = TextEditingController(
      text: existing?.kind == MeasurementKind.visceralFat
          ? _formatInput(existing!.value)
          : '',
    );
    _boneController = TextEditingController(
      text: existing?.kind == MeasurementKind.bone
          ? _formatInput(existing!.value)
          : '',
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _fatPctController.dispose();
    _muscleController.dispose();
    _waterPctController.dispose();
    _visceralFatController.dispose();
    _boneController.dispose();
    super.dispose();
  }

  String _formatInput(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 1e-9) return rounded.toInt().toString();
    return value.toString();
  }

  String? _fieldError(
    TextEditingController controller, {
    bool isPercent = false,
  }) {
    final positiveErr = strictlyPositiveDecimal(controller.text);
    if (positiveErr != null) return positiveErr;
    if (isPercent) {
      final parsed = controller.text.toDecimalOrNull?.toDouble();
      if (parsed != null && parsed > 100.0) return t.bodyMaxPercent;
    }
    return null;
  }

  bool get _hasAnyInput {
    for (final c in [
      _weightController,
      _fatPctController,
      _muscleController,
      _waterPctController,
      _visceralFatController,
      _boneController,
    ]) {
      if (c.text.trim().isNotEmpty) return true;
    }
    return false;
  }

  bool get _muscleIsPercent =>
      _isEditingSingle && widget.existing!.unit.trim() == '%';

  bool get _isValid =>
      _hasAnyInput &&
      _fieldError(_weightController) == null &&
      _fieldError(_fatPctController, isPercent: true) == null &&
      _fieldError(_muscleController, isPercent: _muscleIsPercent) == null &&
      _fieldError(_waterPctController, isPercent: true) == null &&
      _fieldError(_visceralFatController) == null &&
      _fieldError(_boneController) == null;

  void _onValueChanged() {
    _valueEdited = true;
    setState(() {});
  }

  Future<void> _save() async {
    final provider = context.read<MeasurementProvider>();
    final existing = widget.existing;
    if (existing != null) {
      final controller = switch (existing.kind) {
        MeasurementKind.weight => _weightController,
        MeasurementKind.fatPct => _fatPctController,
        MeasurementKind.muscle => _muscleController,
        MeasurementKind.waterPct => _waterPctController,
        MeasurementKind.visceralFat => _visceralFatController,
        MeasurementKind.bone => _boneController,
        _ => _weightController,
      };
      final nextValue = _valueEdited
          ? controller.text.toDecimalOrNull?.toDouble()
          : existing.value;
      if (nextValue == null || nextValue <= 0) return;
      if (!_valueEdited && _dateTime == existing.time) {
        if (mounted) Navigator.pop(context);
        return;
      }
      await provider
          .update(existing.copyWith(time: _dateTime, value: nextValue));
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }

    final items = <Measurement>[];
    void addIfSet(TextEditingController c, MeasurementKind kind, String unit) {
      final val = c.text.toDecimalOrNull?.toDouble();
      if (val != null && val > 0) {
        items.add(Measurement(
          time: _dateTime,
          kind: kind,
          value: val,
          unit: unit,
        ));
      }
    }

    addIfSet(_weightController, MeasurementKind.weight, _weightUnit.symbol);
    addIfSet(_fatPctController, MeasurementKind.fatPct, '%');
    addIfSet(_muscleController, MeasurementKind.muscle, _weightUnit.symbol);
    addIfSet(_waterPctController, MeasurementKind.waterPct, '%');
    addIfSet(_visceralFatController, MeasurementKind.visceralFat, '');
    addIfSet(_boneController, MeasurementKind.bone, _weightUnit.symbol);

    await provider.addAll(items);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await Dialogs.confirmDeleteDialog(
      context: context,
      title: t.bodyDeleteMeasurement,
      content: t.bodyDeleteMeasurementConfirm,
    );
    if (confirmed != true || !mounted) return;
    await context.read<MeasurementProvider>().delete(existing.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  bool _showField(MeasurementKind kind) =>
      !_isEditingSingle || widget.existing!.kind == kind;

  String _labelWithUnit(String base, String? unit) =>
      unit == null || unit.isEmpty ? base : '$base ($unit)';

  @override
  Widget build(BuildContext context) {
    final weightLabel = _weightUnit.localizedName;
    final muscleSuffix = _isEditingSingle
        ? (widget.existing!.unit.isEmpty ? null : widget.existing!.unit)
        : weightLabel;

    return ModelForm(
      title: _isEditingSingle
          ? widget.existing!.kind.localizedName
          : t.bodyAddWeight,
      avatar: Symbols.monitor_weight_rounded,
      submitButtonLabel: _isEditingSingle ? t.save : t.add,
      submitButtonKey: const ValueKey('saveWeightButton'),
      deleteButtonKey: const ValueKey('deleteMeasurementButton'),
      onDelete: _isEditingSingle ? _delete : null,
      isFormValid: _isValid,
      saveChanges: _save,
      fields: [
        if (_showField(MeasurementKind.weight))
          FormTextField(
            fieldKey: const ValueKey('weightField'),
            controller: _weightController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: _labelWithUnit(t.bodyWeight, weightLabel),
            suffixText: weightLabel,
            errorText: _fieldError(_weightController),
          ),
        FormDateTimeField(
          datetime: _dateTime,
          label: t.date,
          onChanged: (dt) => setState(() => _dateTime = dt),
        ),
        if (!_isEditingSingle) ...[
          const FormSpacer(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: contentInset,
              vertical: 4,
            ),
            child: Text(
              t.bodyScaleValues,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
        if (_showField(MeasurementKind.fatPct))
          FormTextField(
            fieldKey: const ValueKey('fatPctField'),
            controller: _fatPctController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: _labelWithUnit(t.bodyFatPct, '%'),
            suffixText: '%',
            errorText: _fieldError(_fatPctController, isPercent: true),
          ),
        if (_showField(MeasurementKind.muscle))
          FormTextField(
            fieldKey: const ValueKey('muscleField'),
            controller: _muscleController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: _labelWithUnit(t.bodyMuscle, muscleSuffix),
            suffixText: muscleSuffix,
            errorText: _fieldError(
              _muscleController,
              isPercent: _muscleIsPercent,
            ),
          ),
        if (_showField(MeasurementKind.waterPct))
          FormTextField(
            fieldKey: const ValueKey('waterPctField'),
            controller: _waterPctController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: _labelWithUnit(t.bodyWaterPct, '%'),
            suffixText: '%',
            errorText: _fieldError(_waterPctController, isPercent: true),
          ),
        if (_showField(MeasurementKind.visceralFat))
          FormTextField(
            fieldKey: const ValueKey('visceralFatField'),
            controller: _visceralFatController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: t.bodyVisceralFat,
            errorText: _fieldError(_visceralFatController),
          ),
        if (_showField(MeasurementKind.bone))
          FormTextField(
            fieldKey: const ValueKey('boneField'),
            controller: _boneController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            regexFormatter: RegexPatterns.floatNumber,
            onChanged: _onValueChanged,
            label: _labelWithUnit(t.bodyBone, weightLabel),
            suffixText: weightLabel,
            errorText: _fieldError(_boneController),
          ),
      ],
    );
  }
}
