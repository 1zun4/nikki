import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/forecast.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/helpers/food_l10n.dart';
import 'package:mona/i18n/helpers/forecast_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/reports.dart';
import 'package:mona/ui/views/body/toggle_row.dart';
import 'package:mona/ui/widgets/forms/form_date_field.dart';
import 'package:mona/ui/widgets/forms/form_info_text.dart';
import 'package:mona/ui/widgets/forms/form_spacer.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class ForecastPlanPage extends StatefulWidget {
  const ForecastPlanPage({super.key});

  @override
  State<ForecastPlanPage> createState() => _ForecastPlanPageState();
}

/// @agent claude-opus-5-6
class _ForecastPlanPageState extends State<ForecastPlanPage> {
  late final ForecastPlan? _saved;
  late final TextEditingController _intake;
  late final TextEditingController _activity;
  late final TextEditingController _weeks;
  late final TextEditingController _surplus;
  late Date _start;
  late Date _endDate;
  late PlanEnd _end;
  late HormoneTherapy _hormones;

  @override
  void initState() {
    super.initState();
    final preferences = context.read<PreferencesService>();
    final now = clock.now();
    final saved = _saved = preferences.forecastPlan;
    String text(num? value) =>
        value == null || value == 0 ? '' : '${value.round()}';
    _intake = TextEditingController(text: text(saved?.intakeKcal));
    _activity = TextEditingController(text: text(saved?.activityKcal));
    _weeks = TextEditingController(text: text(saved?.transitionWeeks));
    _surplus = TextEditingController(text: text(saved?.surplusKcal));
    _start =
        saved?.start ?? Date(year: now.year, month: now.month, day: now.day);
    _endDate = saved?.endDate ?? _start.addMonths(3);
    _end = saved?.end ?? PlanEnd.never;
    _hormones = saved?.hormones ?? HormoneTherapy.none;
    if (_end == PlanEnd.atGoal && preferences.goalWeightKg == null) {
      _end = PlanEnd.never;
    }
  }

  @override
  void dispose() {
    _intake.dispose();
    _activity.dispose();
    _weeks.dispose();
    _surplus.dispose();
    super.dispose();
  }

  String? _tooHigh(TextEditingController controller, int max) =>
      controller.text.toIntOrZero > max || controller.text.length > 9
          ? t.forecastPlanTooHigh(
              max: formatDecimal(max.toDouble(), context.intlLanguageTag,
                  decimals: 0))
          : null;

  String? get _intakeError =>
      strictlyPositiveInt(_intake.text) ?? _tooHigh(_intake, 20000);

  bool get _endsBeforeStart =>
      _end == PlanEnd.onDate && !_endDate.isAfter(_start);

  bool get _isValid =>
      _intake.text.isNotEmpty &&
      _intakeError == null &&
      _tooHigh(_activity, 20000) == null &&
      !_endsBeforeStart &&
      (_end == PlanEnd.never ||
          _tooHigh(_weeks, 104) == null && _tooHigh(_surplus, 20000) == null);

  Future<void> _save(ForecastPlan? plan) async {
    await context.read<PreferencesService>().setForecastPlan(plan);
    if (mounted) Navigator.pop(context);
  }

  ForecastPlan get _plan {
    final leaves = _end != PlanEnd.never;
    return ForecastPlan(
      intakeKcal: _intake.text.toIntOrZero.toDouble(),
      activityKcal: _activity.text.toIntOrZero.toDouble(),
      start: _start,
      end: _end,
      endDate: _end == PlanEnd.onDate ? _endDate : null,
      transitionWeeks: leaves ? _weeks.text.toIntOrZero : 0,
      surplusKcal: leaves ? _surplus.text.toIntOrZero.toDouble() : 0,
      hormones: _hormones,
    );
  }

  Widget _number(
    String key,
    TextEditingController controller,
    String label, {
    String? hint,
    String? suffix,
    String? error,
  }) =>
      FormTextField(
        fieldKey: ValueKey(key),
        controller: controller,
        inputType: TextInputType.number,
        regexFormatter: RegexPatterns.intNumber,
        onChanged: () => setState(() {}),
        label: label,
        helperText: hint,
        suffixText: suffix,
        errorText: error,
      );

  Widget _heading(String text) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
        child: Text(text),
      );

  @override
  Widget build(BuildContext context) {
    final locale = context.intlLanguageTag;
    final average = context.watchFoodReport().energy?.intakeKcal;
    final goalKg = context.select((PreferencesService p) => p.goalWeightKg);
    final ends = [
      for (final end in PlanEnd.values)
        if (end != PlanEnd.atGoal || goalKg != null) end,
    ];
    return ModelForm(
      title: t.forecastPlan,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('saveForecastPlan'),
      deleteButtonKey: const ValueKey('deleteForecastPlan'),
      isFormValid: _isValid,
      saveChanges: () => _save(_plan),
      onDelete: _saved == null ? null : () => _save(null),
      fields: [
        _number(
          'forecastIntakeField',
          _intake,
          t.forecastPlanIntake,
          hint: average == null
              ? null
              : t.forecastPlanIntakeHint(kcal: formatKcal(average, locale)),
          error: _intakeError,
        ),
        _number(
          'forecastActivityField',
          _activity,
          t.forecastPlanActivity,
          hint: t.forecastPlanActivityHint,
          suffix: 'kcal',
          error: _tooHigh(_activity, 20000),
        ),
        FormDateField(
          date: _start,
          onChanged: (date) => setState(() => _start = date),
          label: t.forecastPlanStart,
        ),
        const FormSpacer(),
        _heading(t.forecastPlanEnd),
        ToggleRow(
          toggleKey: const ValueKey('forecastEndToggle'),
          labels: [for (final end in ends) end.localizedName],
          selected: ends.indexOf(_end),
          onChanged: (index) => setState(() => _end = ends[index]),
        ),
        const FormSpacer(),
        if (_end == PlanEnd.onDate)
          FormDateField(
            date: _endDate,
            onChanged: (date) => setState(() => _endDate = date),
            label: t.forecastPlanEndDate,
            errorText: _endsBeforeStart ? t.forecastPlanEndBeforeStart : null,
          ),
        if (_end != PlanEnd.never) ...[
          _number(
            'forecastWeeksField',
            _weeks,
            t.forecastPlanWeeks,
            hint: _end == PlanEnd.atGoal
                ? t.forecastPlanWeeksGoalHint
                : t.forecastPlanWeeksHint,
            error: _tooHigh(_weeks, 104),
          ),
          _number(
            'forecastSurplusField',
            _surplus,
            t.forecastPlanSurplus,
            hint: t.forecastPlanSurplusHint,
            suffix: 'kcal',
            error: _tooHigh(_surplus, 20000),
          ),
        ],
        const FormSpacer(),
        _heading(t.forecastHormones),
        ToggleRow(
          toggleKey: const ValueKey('forecastHormonesToggle'),
          labels: [
            for (final therapy in HormoneTherapy.values) therapy.localizedName,
          ],
          selected: _hormones.index,
          onChanged: (index) =>
              setState(() => _hormones = HormoneTherapy.values[index]),
        ),
        if (_hormones != HormoneTherapy.none)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FormInfoText(infoText: ' ${t.forecastHormonesHint}'),
          ),
      ],
    );
  }
}
