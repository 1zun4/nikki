import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class IngredientAmountDialog extends StatefulWidget {
  final Molecule molecule;
  final DoseUnit initialUnit;
  final Decimal? amount;

  const IngredientAmountDialog({
    super.key,
    required this.molecule,
    required this.initialUnit,
    this.amount,
  });

  @override
  State<IngredientAmountDialog> createState() => _IngredientAmountDialogState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _IngredientAmountDialogState extends State<IngredientAmountDialog> {
  late final _amountController =
      TextEditingController(text: widget.amount?.localizedInput);
  late DoseUnit _unit;
  late Decimal? _given = widget.amount;

  @override
  void initState() {
    super.initState();
    _unit = widget.initialUnit;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  bool get _canAdd {
    final amount = _amountController.text.toDecimalOrNull;
    return amount != null && amount > Decimal.zero;
  }

  void _onUnitChanged(DoseUnit unit) {
    final before = _unit;
    final isAsGiven = widget.amount != null &&
        _amountController.text.toDecimalOrNull == _given;
    setState(() {
      _unit = unit;
      if (isAsGiven && unit != before) {
        _given = widget.molecule.toDisplayAmount(
          widget.molecule
              .toStoredAmount(_given!, DosingBasis.mass, unit: before),
          DosingBasis.mass,
          unit: unit,
        );
        _amountController.text = _given!.localizedInput;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final molecule = widget.molecule;
    return AlertDialog(
      title: Text(molecule.localizedName),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DoseUnitPicker(
                molecule: molecule,
                dosingBasis: DosingBasis.mass,
                selectedUnit: _unit,
                onUnitChanged: _onUnitChanged,
              ),
              FormTextField(
                controller: _amountController,
                label: t.amount,
                fieldKey: const ValueKey('extraIngredientAmount'),
                suffixText: molecule.localizedDisplayUnit(
                  DosingBasis.mass,
                  unit: _unit,
                ),
                onChanged: () => setState(() {}),
                inputType: const TextInputType.numberWithOptions(decimal: true),
                regexFormatter: RegexPatterns.floatNumber,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        FilledButton(
          key: const ValueKey('confirmExtraIngredient'),
          onPressed: !_canAdd
              ? null
              : () {
                  final entered = _amountController.text.toDecimal;
                  final stored = molecule.toStoredAmount(
                    entered,
                    DosingBasis.mass,
                    unit: _unit,
                  );
                  Navigator.of(context).pop(
                    CompoundPart(
                      compound: molecule.normalizedName,
                      amount: stored,
                      rawUnit: molecule.massUnit,
                      displayUnit: molecule.isConvertibleMass ? _unit : null,
                    ),
                  );
                },
          child: Text(widget.amount == null ? t.add : t.save),
        ),
      ],
    );
  }
}
