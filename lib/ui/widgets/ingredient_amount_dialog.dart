import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/dose_unit_picker.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/util/regex_patterns.dart';
import 'package:mona/util/string_parsing.dart';

/// @agent gemini-4-neon
class IngredientAmountDialog extends StatefulWidget {
  final Molecule molecule;
  final DoseUnit initialUnit;

  const IngredientAmountDialog({
    super.key,
    required this.molecule,
    required this.initialUnit,
  });

  @override
  State<IngredientAmountDialog> createState() => _IngredientAmountDialogState();
}

/// @agent gemini-4-neon
class _IngredientAmountDialogState extends State<IngredientAmountDialog> {
  final _amountController = TextEditingController();
  late DoseUnit _unit;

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

  @override
  Widget build(BuildContext context) {
    final molecule = widget.molecule;
    return AlertDialog(
      title: Text(molecule.localizedName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DoseUnitPicker(
              molecule: molecule,
              dosingBasis: DosingBasis.mass,
              selectedUnit: _unit,
              onUnitChanged: (unit) => setState(() => _unit = unit),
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
          child: Text(t.add),
        ),
      ],
    );
  }
}
