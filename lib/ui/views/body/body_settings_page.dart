import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/data/model/body_units.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/measurements_page.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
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
  double? _heightCm;
  double? _goalWeightKg;
  bool _heightEdited = false;
  bool _goalEdited = false;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<PreferencesService>();
    _weightUnit = prefs.weightUnit;
    _lengthUnit = prefs.lengthUnit;
    _heightCm = prefs.heightCm;
    _goalWeightKg = prefs.goalWeightKg;
    _heightController = TextEditingController(
      text: _heightCm == null
          ? ''
          : _formatNumber(_lengthUnit.fromCm(_heightCm!)),
    );
    _goalController = TextEditingController(
      text: _goalWeightKg == null
          ? ''
          : _formatNumber(_weightUnit.fromKg(_goalWeightKg!)),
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

  String? _errorFor(TextEditingController c) => strictlyPositiveDecimal(c.text);

  bool get _isValid =>
      _errorFor(_heightController) == null &&
      _errorFor(_goalController) == null;

  void _onHeightChanged() {
    _heightEdited = true;
    final parsed = _heightController.text.toDecimalOrNull?.toDouble();
    _heightCm = parsed != null && parsed > 0 ? _lengthUnit.toCm(parsed) : null;
    setState(() {});
  }

  void _onGoalChanged() {
    _goalEdited = true;
    final parsed = _goalController.text.toDecimalOrNull?.toDouble();
    _goalWeightKg =
        parsed != null && parsed > 0 ? _weightUnit.toKg(parsed) : null;
    setState(() {});
  }

  void _changeWeightUnit(WeightUnit next) {
    if (next == _weightUnit) return;
    if (_goalWeightKg != null) {
      _goalController.text = _formatNumber(next.fromKg(_goalWeightKg!));
    }
    setState(() => _weightUnit = next);
  }

  void _changeLengthUnit(LengthUnit next) {
    if (next == _lengthUnit) return;
    if (_heightCm != null) {
      _heightController.text = _formatNumber(next.fromCm(_heightCm!));
    }
    setState(() => _lengthUnit = next);
  }

  Future<void> _save() async {
    final prefs = context.read<PreferencesService>();
    final measurements = context.read<MeasurementProvider>().measurements;
    await prefs.setWeightUnit(_weightUnit);
    await prefs.setLengthUnit(_lengthUnit);
    if (_heightEdited) {
      await prefs.setHeightCm(_heightCm);
    }
    if (_goalEdited) {
      final previous = prefs.goalWeightKg;
      final changed = previous == null ||
          _goalWeightKg == null ||
          (previous - _goalWeightKg!).abs() > 1e-9;
      if (changed) {
        final report = cachedBodyReport(
          measurements,
          heightCm: _heightCm,
          goalWeightKg: _goalWeightKg,
          weightUnit: _weightUnit,
        );
        await prefs.setGoalWeightKg(
          _goalWeightKg,
          startKg: report.trend?.trendKg,
        );
      }
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lengthLabel = _lengthUnit.localizedName;
    final weightLabel = _weightUnit.localizedName;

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
          regexFormatter: RegexPatterns.floatNumber,
          onChanged: _onHeightChanged,
          label: '${t.bodyHeight} ($lengthLabel)',
          suffixText: lengthLabel,
          errorText: _errorFor(_heightController),
        ),
        FormTextField(
          fieldKey: const ValueKey('bodyGoalWeightField'),
          controller: _goalController,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          regexFormatter: RegexPatterns.floatNumber,
          onChanged: _onGoalChanged,
          label: '${t.bodyGoalWeight} ($weightLabel)',
          suffixText: weightLabel,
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
              onTap: () => exportMeasurementsCsv(context),
            ),
          ],
        ),
      ],
    );
  }
}
