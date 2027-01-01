import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/util/fractions.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';
import 'package:mona/util/validators.dart';
import 'package:rational/rational.dart';

/// @agent claude-opus-5-6
class _Typed {
  final TextEditingController controller;
  final String _text;
  final Rational? _value;

  _Typed([this._value, this._text = ''])
      : controller = TextEditingController(text: _text);

  Rational? value([Decimal Function(Decimal entered)? toStored]) {
    if (controller.text == _text && _value != null) return _value;
    final entered = controller.text.toDecimalOrNull;
    if (entered == null || entered <= Decimal.zero) return null;
    return (toStored?.call(entered) ?? entered).toRational();
  }

  bool get isEmpty => controller.text.trim().isEmpty;

  String? get error =>
      isEmpty ? null : requiredStrictlyPositiveDecimal(controller.text);
}

/// @agent claude-opus-5-6
class CountedEntry {
  Measure measure;
  DoseUnit? unit;
  Molecule? _molecule;
  final _Typed _count;
  _Typed _amount;
  final _Typed _sprayVolume;

  CountedEntry(this.measure)
      : _count = _Typed(),
        _amount = _Typed(),
        _sprayVolume = _Typed();

  factory CountedEntry.of(VialHistory history, {required Molecule molecule}) {
    final start = history.start;
    final unit = molecule.displayDoseUnit();
    final strength = start.strength.value;
    final count = start.volume.value;
    final sprayVolume = history.vial?.sprayVolume;
    final amount = molecule.massUnit != history.item.molecule.massUnit
        ? null
        : _isPerCount(start.measure)
            ? strength
            : start.amount.toRational();
    return CountedEntry._(
      start.measure,
      unit,
      molecule,
      _Typed(count, count?.localized(digits: 3) ?? ''),
      _amountTyped(molecule, unit, amount),
      _Typed(sprayVolume, sprayVolume?.localized(digits: 4) ?? ''),
    );
  }

  CountedEntry._(
    this.measure,
    this.unit,
    this._molecule,
    this._count,
    this._amount,
    this._sprayVolume,
  );

  void dispose() {
    for (final typed in [_count, _amount, _sprayVolume]) {
      typed.controller.dispose();
    }
  }

  static bool _isPerCount(Measure measure) => switch (measure) {
        Measure.milliliters || Measure.clicks => false,
        Measure.doses || Measure.sprays || Measure.pieces => true,
      };

  static _Typed _amountTyped(
          Molecule molecule, DoseUnit? unit, Rational? amount) =>
      _Typed(
        amount,
        amount == null
            ? ''
            : molecule.localizedNumberOf(amount.stored, unit: unit, digits: 4),
      );

  Molecule? get molecule => _molecule;

  bool get _isAmountKnown => _molecule?.massUnit != DoseUnit.pieces.symbol;

  Rational? get _storedAmount => switch (_molecule) {
        final molecule? => _amount.value((entered) =>
            molecule.toStoredAmount(entered, DosingBasis.mass, unit: unit)),
        null => null,
      };

  void changeMolecule(Molecule molecule) {
    final before = _molecule;
    final amount = _storedAmount;
    final unitBefore = unit;
    _molecule = molecule;
    if (before == null) {
      unit = molecule.displayDoseUnit();
      return;
    }
    if (before.massUnit != molecule.massUnit) {
      unit = molecule.displayDoseUnit();
      _amount.controller.text = '';
      return;
    }
    unit = molecule.unitFor(typed: _amount.isEmpty ? null : unitBefore);
    if (unit != unitBefore) _replaceAmount(amount);
  }

  void changeUnit(DoseUnit next) {
    final amount = _storedAmount;
    unit = next;
    _replaceAmount(amount);
  }

  void _replaceAmount(Rational? amount) {
    if (amount == null) return;
    final before = _amount.controller;
    _amount = _amountTyped(_molecule!, unit, amount);
    WidgetsBinding.instance.addPostFrameCallback((_) => before.dispose());
  }

  Rational? get sprayVolume =>
      measure == Measure.sprays ? _sprayVolume.value() : null;

  bool get _countsOnly =>
      !_isAmountKnown || measure == Measure.clicks && _amount.isEmpty;

  Molecule? get storedMolecule =>
      _countsOnly && measure != Measure.milliliters && _molecule != null
          ? Molecule(
              name: _molecule!.name,
              massUnit: DoseUnit.pieces.symbol,
            )
          : _molecule;

  VialContents? get contents {
    final count = _count.value();
    if (count == null ||
        _molecule == null ||
        measure == Measure.sprays &&
            !_sprayVolume.isEmpty &&
            sprayVolume == null) {
      return null;
    }
    final counting = (measure: measure, volume: sprayVolume);
    if (measure != Measure.milliliters && _countsOnly) {
      return VialContents.ofStrength(count.stored, Rational.one,
          count: counting);
    }
    final amount = _storedAmount;
    if (amount == null) return null;
    return _isPerCount(measure)
        ? VialContents.ofStrength((amount * count).stored, amount,
            count: counting)
        : VialContents.ofStrength(amount.stored, amount / count,
            count: counting);
  }

  PenKind? get pen => switch (measure) {
        Measure.milliliters => PenKind.volume,
        Measure.doses => PenKind.doses,
        Measure.clicks => PenKind.clicks,
        _ => null,
      };

  List<Widget> penKinds(VoidCallback onChanged) => [
        FormDropdownField<PenKind>(
          key: const ValueKey('penKind'),
          value: pen,
          label: t.penKind,
          items: [
            for (final kind in PenKind.values)
              DropdownMenuItem(
                value: kind,
                child: Text(
                  kind.localizedName,
                  key: ValueKey('penKind_${kind.name}'),
                ),
              ),
          ],
          onChanged: (kind) {
            final next = switch (kind) {
              PenKind.volume => Measure.milliliters,
              PenKind.doses => Measure.doses,
              PenKind.clicks => Measure.clicks,
              null => measure,
            };
            if (next == measure) return;
            measure = next;
            _count.controller.text = '';
            _amount.controller.text = '';
            onChanged();
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text(pen!.localizedHint),
        ),
      ];

  List<Widget> fields(VoidCallback onChanged) {
    final molecule = _molecule;
    return [
      _field(
        _count,
        key: 'countedCount',
        label: switch (measure) {
          Measure.milliliters => t.penVolume,
          Measure.doses => t.penDoses,
          Measure.clicks => t.penClicks,
          Measure.sprays => t.spraysPerBottle,
          Measure.pieces => t.piecesPerPack,
        },
        suffix: measure.localizedUnit(2),
        isWhole: measure != Measure.milliliters,
        onChanged: onChanged,
      ),
      if (molecule != null &&
          (_isAmountKnown || measure == Measure.milliliters)) ...[
        if (unit case final unit?)
          DoseUnitPicker(
            molecule: molecule,
            dosingBasis: DosingBasis.mass,
            selectedUnit: unit,
            onUnitChanged: (next) {
              if (next == unit) return;
              changeUnit(next);
              onChanged();
            },
          ),
        _field(
          _amount,
          key: 'countedAmount',
          label: switch (measure) {
            Measure.milliliters || Measure.clicks => t.penAmount,
            Measure.doses => t.amountPerDose,
            Measure.sprays => t.amountPerSpray,
            Measure.pieces => t.amountPerPiece,
          },
          helper: measure == Measure.clicks && _amount.isEmpty
              ? t.penAmountOptional(
                  unit: molecule.localizedDisplayUnit(DosingBasis.mass,
                      unit: unit))
              : null,
          suffix: molecule.localizedDisplayUnit(DosingBasis.mass, unit: unit),
          onChanged: onChanged,
        ),
      ],
      if (measure == Measure.sprays)
        _field(
          _sprayVolume,
          key: 'countedSprayVolume',
          label: t.sprayVolume,
          helper: t.sprayVolumeHint,
          suffix: t.milliliters,
          onChanged: onChanged,
        ),
    ];
  }

  Widget _field(
    _Typed typed, {
    required String key,
    required String label,
    required String suffix,
    String? helper,
    bool isWhole = false,
    required VoidCallback onChanged,
  }) =>
      FormTextField(
        controller: typed.controller,
        label: label,
        fieldKey: ValueKey(key),
        helperText: helper,
        suffixText: suffix,
        inputType: TextInputType.numberWithOptions(decimal: !isWhole),
        regexFormatter:
            isWhole ? RegexPatterns.intNumber : RegexPatterns.floatNumber,
        errorText: typed.error,
        onChanged: onChanged,
      );
}
