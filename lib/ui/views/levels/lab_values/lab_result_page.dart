import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/lab_result.dart';
import 'package:mona/i18n/helpers/lab_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/util/validators.dart';

final _typedBound = RegExp(r'^\s*([<>])');

/// @agent claude-opus-5-6
class LabResultPage extends StatefulWidget {
  final String marker;
  final LabResult? result;
  final String? usualUnit;

  const LabResultPage({
    super.key,
    required this.marker,
    this.result,
    this.usualUnit,
  });

  @override
  State<LabResultPage> createState() => _LabResultPageState();
}

/// @agent claude-opus-5-6
class _LabResultPageState extends State<LabResultPage> {
  late final LabResult? _before = widget.result;
  late final LabMarker? _known = LabMarker.named(widget.marker);
  late final _units = _known?.units ?? const <String>[];
  late final _firstUnit =
      _before?.unit ?? widget.usualUnit ?? _units.firstOrNull ?? '';
  late String? _chosenUnit = _units.contains(_firstUnit) ? _firstUnit : null;
  late LabBound _bound = _before?.bound ?? LabBound.exact;
  late final _value = TextEditingController(text: _before?.localizedNumber);
  late final _typedUnit =
      TextEditingController(text: _chosenUnit == null ? _firstUnit : null);
  late final _referenceRange =
      TextEditingController(text: _before?.referenceRange);

  @override
  void dispose() {
    _value.dispose();
    _typedUnit.dispose();
    _referenceRange.dispose();
    super.dispose();
  }

  String get _unit => _chosenUnit ?? _typedUnit.text.trim();

  String? get _valueError => labValueError(_value.text);

  bool get _hasValue => _value.text.trim().isNotEmpty && _valueError == null;

  void _takeBoundFromValue() => setState(() {
        final match = _typedBound.firstMatch(_value.text);
        if (match == null) return;
        _bound = LabBound.values.firstWhere((it) => it.symbol == match[1]);
        final number = _value.text.substring(match.end).trimLeft();
        _value.value = TextEditingValue(
          text: number,
          selection: TextSelection.collapsed(offset: number.length),
        );
      });

  String? get _unitError => _known == null ? null : requiredString(_unit);

  void _done() {
    final referenceRange = _referenceRange.text.trim();
    Navigator.of(context).pop((
      result: LabResult(
        id: _before?.id,
        marker: widget.marker,
        bound: _bound,
        value: LabResult.valueFrom(_value.text)!,
        unit: _unit,
        referenceRange: referenceRange.isEmpty ? null : referenceRange,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => ModelForm(
        title: _known?.shortName ?? widget.marker,
        isFormValid: _hasValue && _unitError == null,
        saveChanges: _done,
        submitButtonLabel: t.labDone,
        submitButtonKey: const ValueKey('saveLabResult'),
        deleteButtonKey: const ValueKey('deleteLabResult'),
        onDelete: _before == null
            ? null
            : () => Navigator.of(context).pop((result: null)),
        fields: [
          const SizedBox(height: 8),
          Row(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: M3EButton(
                  key: const ValueKey('labBound'),
                  onPressed: () => setState(() => _bound = _bound.next),
                  style: M3EButtonStyle.outlined,
                  size: M3EButtonSize.md,
                  tooltip: _bound.localizedName,
                  child: Text(_bound.symbol),
                ),
              ),
              Expanded(
                child: FormTextField(
                  fieldKey: const ValueKey('labValue'),
                  controller: _value,
                  label: t.labValue,
                  onChanged: _takeBoundFromValue,
                  inputType:
                      const TextInputType.numberWithOptions(decimal: true),
                  errorText: _valueError,
                ),
              ),
            ],
          ),
          if (_units.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final unit in _units)
                  ChoiceChip(
                    key: ValueKey('labUnit_$unit'),
                    label: Text(unit),
                    selected: _chosenUnit == unit,
                    onSelected: (_) => setState(() {
                      _chosenUnit = unit;
                      _typedUnit.clear();
                    }),
                  ),
              ],
            ),
          FormTextField(
            fieldKey: const ValueKey('labUnit'),
            controller: _typedUnit,
            label: _known == null ? t.labUnit : t.labOtherUnit,
            helperText: t.labUnitHint,
            errorText: _unitError,
            inputType: TextInputType.text,
            onChanged: () => setState(() => _chosenUnit = null),
          ),
          FormTextField(
            fieldKey: const ValueKey('labReferenceRange'),
            controller: _referenceRange,
            label: t.labReferenceRange,
            helperText: t.labReferenceRangeHint,
            inputType: TextInputType.text,
            onChanged: () {},
          ),
        ],
      );
}
