import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/import/measurements_csv.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent gemini-4-neon
class BodySettingsPage extends StatefulWidget {
  const BodySettingsPage({super.key});

  @override
  State<BodySettingsPage> createState() => _BodySettingsPageState();
}

/// @agent gemini-4-neon
class _BodySettingsPageState extends State<BodySettingsPage> {
  late final TextEditingController _heightController;
  late final TextEditingController _goalController;
  late WeightUnit _weightUnit;
  late LengthUnit _lengthUnit;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<PreferencesService>();
    _weightUnit = prefs.weightUnit;
    _lengthUnit = prefs.lengthUnit;
    _heightController = TextEditingController(
      text: prefs.heightCm == null
          ? ''
          : _formatNumber(_lengthUnit.fromCm(prefs.heightCm!)),
    );
    _goalController = TextEditingController(
      text: prefs.goalWeightKg == null
          ? ''
          : _formatNumber(_weightUnit.fromKg(prefs.goalWeightKg!)),
    );
  }

  @override
  void dispose() {
    _heightController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    final rounded = (value * 10).round() / 10;
    if ((rounded - rounded.roundToDouble()).abs() < 1e-9) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  double? _parseOptional(TextEditingController c) {
    final raw = c.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    if (v == null || !v.isFinite || v <= 0) return double.nan;
    return v;
  }

  String? _errorFor(TextEditingController c) {
    final v = _parseOptional(c);
    if (v != null && v.isNaN) return t.bodyInvalidNumber;
    return null;
  }

  bool get _isValid =>
      _errorFor(_heightController) == null &&
      _errorFor(_goalController) == null;

  void _changeWeightUnit(WeightUnit next) {
    if (next == _weightUnit) return;
    final current = _parseOptional(_goalController);
    if (current != null && !current.isNaN) {
      final kg = _weightUnit.toKg(current);
      _goalController.text = _formatNumber(next.fromKg(kg));
    }
    setState(() => _weightUnit = next);
  }

  void _changeLengthUnit(LengthUnit next) {
    if (next == _lengthUnit) return;
    final current = _parseOptional(_heightController);
    if (current != null && !current.isNaN) {
      final cm = _lengthUnit.toCm(current);
      _heightController.text = _formatNumber(next.fromCm(cm));
    }
    setState(() => _lengthUnit = next);
  }

  Future<void> _save() async {
    final prefs = context.read<PreferencesService>();
    final heightVal = _parseOptional(_heightController);
    final goalVal = _parseOptional(_goalController);
    await prefs.setWeightUnit(_weightUnit);
    await prefs.setLengthUnit(_lengthUnit);
    await prefs.setHeightCm(heightVal == null || heightVal.isNaN
        ? null
        : _lengthUnit.toCm(heightVal));
    await prefs.setGoalWeightKg(
        goalVal == null || goalVal.isNaN ? null : _weightUnit.toKg(goalVal));
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    final items = context.read<MeasurementProvider>().measurements;
    if (items.isEmpty) {
      messenger
          .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvEmpty)));
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? box.localToGlobal(Offset.zero) & box.size : null;
    if (await shareMeasurementsCsv(items, sharePositionOrigin: origin) &&
        mounted) {
      messenger
          .showSnackBar(SnackBar(content: Text(t.exportMeasurementsCsvDone)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModelForm(
      title: t.bodySettings,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('saveBodySettingsButton'),
      isFormValid: _isValid,
      saveChanges: _save,
      fields: [
        FormTextField(
          fieldKey: const ValueKey('bodyHeightField'),
          controller: _heightController,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: () => setState(() {}),
          label: t.bodyHeight,
          suffixText: _lengthUnit.localizedName,
          errorText: _errorFor(_heightController),
        ),
        FormTextField(
          fieldKey: const ValueKey('bodyGoalWeightField'),
          controller: _goalController,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: () => setState(() {}),
          label: t.bodyGoalWeight,
          suffixText: _weightUnit.localizedName,
          errorText: _errorFor(_goalController),
        ),
        const FormSpacer(),
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
          child: Text(t.bodyWeightUnit),
        ),
        M3EToggleButtonGroup(
          key: const ValueKey('weightUnitToggle'),
          type: M3EButtonGroupType.connected,
          selectedIndex: _weightUnit.index,
          onSelectedIndexChanged: (i) {
            if (i != null) _changeWeightUnit(WeightUnit.values[i]);
          },
          actions: [
            for (final u in WeightUnit.values)
              M3EToggleButtonGroupAction(label: Text(u.localizedName)),
          ],
        ),
        const FormSpacer(),
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
          child: Text(t.bodyLengthUnit),
        ),
        M3EToggleButtonGroup(
          key: const ValueKey('lengthUnitToggle'),
          type: M3EButtonGroupType.connected,
          selectedIndex: _lengthUnit.index,
          onSelectedIndexChanged: (i) {
            if (i != null) _changeLengthUnit(LengthUnit.values[i]);
          },
          actions: [
            for (final u in LengthUnit.values)
              M3EToggleButtonGroupAction(label: Text(u.localizedName)),
          ],
        ),
        const FormSpacer(),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            TappableListTile(
              key: const ValueKey('bodyExportCsvTile'),
              title: t.exportMeasurementsCsv,
              subtitle: t.exportMeasurementsCsvDescription,
              trailing: const Icon(Symbols.table_view_rounded),
              onTap: _exportCsv,
            ),
          ],
        ),
      ],
    );
  }
}
