import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/controllers/body_calculator.dart';
import 'package:mona/controllers/food_calculator.dart';
import 'package:mona/data/model/date.dart';
import 'package:mona/data/model/measurement.dart';
import 'package:mona/data/providers/meal_provider.dart';
import 'package:mona/data/providers/measurement_provider.dart';
import 'package:mona/i18n/helpers/body_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/dialogs.dart';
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
class NewDayValuesPage extends StatefulWidget {
  final Date? date;

  const NewDayValuesPage({super.key, this.date});

  @override
  State<NewDayValuesPage> createState() => _NewDayValuesPageState();
}

/// @agent claude-opus-5-6
class _NewDayValuesPageState extends State<NewDayValuesPage> {
  static const _kinds = [
    MeasurementKind.heartRate,
    MeasurementKind.restingHeartRate,
    MeasurementKind.hrv,
    MeasurementKind.systolic,
    MeasurementKind.diastolic,
    MeasurementKind.steps,
    MeasurementKind.activeEnergy,
    MeasurementKind.water,
    MeasurementKind.energy,
    MeasurementKind.carbs,
    MeasurementKind.protein,
    MeasurementKind.fat,
  ];
  static const _zeroAllowed = {
    MeasurementKind.carbs,
    MeasurementKind.protein,
    MeasurementKind.fat,
  };

  final _hours = TextEditingController();
  final _minutes = TextEditingController();
  final _fields = {for (final kind in _kinds) kind: TextEditingController()};
  late final _filled = {
    for (final field in [_hours, _minutes, ..._fields.values]) field: '',
  };
  var _fromMeals = <MeasurementKind>{};
  late Date _date;

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    _date = widget.date ?? Date(year: now.year, month: now.month, day: now.day);
    _fill();
  }

  @override
  void dispose() {
    for (final field in _filled.keys) {
      field.dispose();
    }
    super.dispose();
  }

  void _fill() {
    final rows = _rows();
    final totals = foodDays(rows, [
          for (final meal in context.read<MealProvider>().meals)
            if (meal.date == _date) meal,
        ]).firstOrNull?.totals ??
        const {};
    final withoutMeals =
        foodDays(rows, const []).firstOrNull?.totals ?? const {};
    _fromMeals = {
      for (final MapEntry(key: kind, :value) in totals.entries)
        if (withoutMeals[kind] != value) kind,
    };
    final sleep = totals[MeasurementKind.sleep]?.round();
    final texts = {
      _hours: sleep == null ? '' : '${sleep ~/ 60}',
      _minutes: sleep == null ? '' : '${sleep % 60}',
      for (final MapEntry(key: kind, value: field) in _fields.entries)
        field: totals[kind] == null ? '' : inputText(totals[kind]!),
    };
    for (final MapEntry(key: field, value: text) in texts.entries) {
      if (!_isChanged(field)) field.text = text;
      _filled[field] = text;
    }
  }

  List<Measurement> _rows() => [
        for (final row in context.read<MeasurementProvider>().dayTotals)
          if (row.calendarDay == _date) row,
      ];

  bool _isChanged(TextEditingController field) =>
      field.text.trim() != _filled[field];

  double? get _asleep => _hours.text.isEmpty && _minutes.text.isEmpty
      ? null
      : _hours.text.toDecimalOrZero.toDouble() * 60 +
          _minutes.text.toDecimalOrZero.toDouble();

  String? _tooHigh(MeasurementKind kind, double? value, {int perUnit = 1}) =>
      value != null && value > kind.highest
          ? t.valueTooHigh(highest: (kind.highest / perUnit).round())
          : null;

  String? get _sleepError {
    final asleep = _asleep;
    if (asleep == null) return null;
    return positiveDecimal(_hours.text) ??
        positiveDecimal(_minutes.text) ??
        (asleep <= 0 ? t.mustBePositiveNumber : null) ??
        _tooHigh(MeasurementKind.sleep, asleep, perUnit: 60);
  }

  String? _errorOf(MeasurementKind kind) {
    final text = _fields[kind]!.text;
    if (text.trim().isEmpty && _fromMeals.contains(kind)) {
      return t.valueFromMeals;
    }
    return (_zeroAllowed.contains(kind)
            ? positiveDecimal(text)
            : strictlyPositiveDecimal(text)) ??
        _tooHigh(kind, text.toDecimalOrNull?.toDouble());
  }

  bool get _isValid =>
      _filled.keys.any(_isChanged) &&
      _sleepError == null &&
      _kinds.every((kind) => _errorOf(kind) == null);

  Future<void> _save() async {
    final rows = _rows();
    final best = bestSourceOf(rows);
    final insert = <Measurement>[];
    final cleared = <Measurement>[];
    void set(MeasurementKind kind, double? value) {
      if (value == null) {
        cleared.addAll(rows.where((row) => row.kind == kind));
        return;
      }
      final corrected = best.firstWhereOrNull((row) => row.kind == kind);
      insert.add(corrected?.copyWith(value: value, source: 'manual') ??
          Measurement(
            time: _date.toDateTime(),
            kind: kind,
            value: value,
            unit: kind.dayTotalUnit,
          ));
    }

    if (_isChanged(_hours) || _isChanged(_minutes)) {
      set(MeasurementKind.sleep, _asleep);
    }
    for (final MapEntry(key: kind, value: field) in _fields.entries) {
      if (_isChanged(field)) {
        set(kind, field.text.toDecimalOrNull?.toDouble());
      }
    }
    if (cleared.isNotEmpty && !await _mayDelete(cleared)) return;
    if (!mounted) return;
    await context.read<MeasurementProvider>().saveChanges(
        insert: insert, deleteIds: [for (final row in cleared) row.id]);
    if (mounted) Navigator.pop(context);
  }

  Future<bool> _mayDelete(List<Measurement> cleared) async {
    cleared.sort((a, b) => a.sourceRank.compareTo(b.sourceRank));
    final sources = {
      for (final kind in {for (final row in cleared) row.kind})
        kind: {
          for (final row in cleared)
            if (row.kind == kind)
              row.linkedApp ??
                  (row.source == 'manual' ? t.typedByHand : t.importedValue),
        },
    };
    return await Dialogs.confirmDeleteDialog(
          context: context,
          title: t.deleteDayValues,
          content: [
            for (final MapEntry(key: kind, value: names) in sources.entries)
              '${kind.localizedName}: ${names.join(', ')}',
            '',
            t.deleteDayValuesHint,
          ].join('\n'),
        ) ??
        false;
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String label, {
    String? error,
  }) =>
      FormTextField(
        fieldKey: ValueKey('${key}Field'),
        controller: controller,
        inputType: const TextInputType.numberWithOptions(decimal: true),
        regexFormatter: RegexPatterns.floatNumber,
        onChanged: () => setState(() {}),
        label: label,
        errorText: error,
      );

  @override
  Widget build(BuildContext context) => ModelForm(
        title: t.dayValuesOfDay,
        avatar: Symbols.monitor_heart_rounded,
        submitButtonLabel: t.save,
        submitButtonKey: const ValueKey('saveDayValuesButton'),
        isFormValid: _isValid,
        saveChanges: _save,
        fields: [
          FormDateField(
            date: _date,
            label: t.date,
            onChanged: (date) => setState(() {
              _date = date;
              _fill();
            }),
          ),
          const FormSpacer(),
          _field('sleepHours', _hours, t.sleepHours),
          _field('sleepMinutes', _minutes, t.sleepMinutes, error: _sleepError),
          for (final kind in _kinds)
            _field(
              kind.dbName,
              _fields[kind]!,
              '${kind.localizedName}'
              '${kind.dayTotalUnit.isEmpty ? '' : ' (${kind.dayTotalUnit})'}',
              error: _errorOf(kind),
            ),
          const FormSpacer(),
          FormInfoText(infoText: ' ${t.dayValuesHint}'),
        ],
      );
}
