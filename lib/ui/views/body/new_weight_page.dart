import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/widgets/dialogs.dart';
import 'package:mona/ui/widgets/forms/form_datetime_field.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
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

  double? _parseField(TextEditingController controller) {
    final raw = controller.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite || parsed <= 0) return double.nan;
    return parsed;
  }

  String? _fieldError(TextEditingController controller, {double? maxValue}) {
    final v = _parseField(controller);
    if (v == null) return null;
    if (v.isNaN || (maxValue != null && v > maxValue)) {
      return t.bodyInvalidNumber;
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

  bool get _isValid =>
      _hasAnyInput &&
      _fieldError(_weightController) == null &&
      _fieldError(_fatPctController, maxValue: 100) == null &&
      _fieldError(_muscleController) == null &&
      _fieldError(_waterPctController, maxValue: 100) == null &&
      _fieldError(_visceralFatController) == null &&
      _fieldError(_boneController) == null;

  void _refresh() => setState(() {});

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
      final value = _parseField(controller);
      if (value == null || value.isNaN) return;
      await provider.update(existing.copyWith(time: _dateTime, value: value));
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }

    final items = <Measurement>[];
    void addIfSet(TextEditingController c, MeasurementKind kind, String unit) {
      final val = _parseField(c);
      if (val != null && !val.isNaN) {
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

  @override
  Widget build(BuildContext context) {
    final weightLabel = _weightUnit.localizedName;
    return ModelForm(
      title: _isEditingSingle ? t.bodyEditWeight : t.bodyAddWeight,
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
            onChanged: _refresh,
            label: t.bodyWeight,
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
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
            onChanged: _refresh,
            label: t.bodyFatPct,
            suffixText: '%',
            errorText: _fieldError(_fatPctController, maxValue: 100),
          ),
        if (_showField(MeasurementKind.muscle))
          FormTextField(
            fieldKey: const ValueKey('muscleField'),
            controller: _muscleController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _refresh,
            label: t.bodyMuscle,
            suffixText: _isEditingSingle
                ? (widget.existing!.unit.isEmpty ? null : widget.existing!.unit)
                : weightLabel,
            errorText: _fieldError(_muscleController),
          ),
        if (_showField(MeasurementKind.waterPct))
          FormTextField(
            fieldKey: const ValueKey('waterPctField'),
            controller: _waterPctController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _refresh,
            label: t.bodyWaterPct,
            suffixText: '%',
            errorText: _fieldError(_waterPctController, maxValue: 100),
          ),
        if (_showField(MeasurementKind.visceralFat))
          FormTextField(
            fieldKey: const ValueKey('visceralFatField'),
            controller: _visceralFatController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _refresh,
            label: t.bodyVisceralFat,
            errorText: _fieldError(_visceralFatController),
          ),
        if (_showField(MeasurementKind.bone))
          FormTextField(
            fieldKey: const ValueKey('boneField'),
            controller: _boneController,
            inputType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _refresh,
            label: t.bodyBone,
            suffixText: weightLabel,
            errorText: _fieldError(_boneController),
          ),
      ],
    );
  }
}
