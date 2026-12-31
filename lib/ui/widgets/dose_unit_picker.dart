import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';

/// @agent gemini-4-neon
class DoseUnitPicker extends StatelessWidget {
  final Molecule molecule;
  final DosingBasis dosingBasis;
  final DoseUnit selectedUnit;
  final IuForm? selectedIuForm;
  final ValueChanged<DoseUnit> onUnitChanged;
  final ValueChanged<IuForm?> onIuFormChanged;

  const DoseUnitPicker({
    super.key,
    required this.molecule,
    required this.dosingBasis,
    required this.selectedUnit,
    required this.selectedIuForm,
    required this.onUnitChanged,
    required this.onIuFormChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (dosingBasis != DosingBasis.mass) return const SizedBox.shrink();
    final stored = molecule.storedDoseUnit();
    if (stored != DoseUnit.mg) return const SizedBox.shrink();
    final forms = iuFormsFor(molecule.normalizedName);
    final units = [
      DoseUnit.mg,
      DoseUnit.ug,
      if (forms.isNotEmpty) DoseUnit.iu,
    ];
    final selectedIndex = units.indexOf(selectedUnit);
    final factProvider = context.watchOrNull<FactProvider>();
    final unitFact = selectedUnit == DoseUnit.iu && forms.isNotEmpty
        ? factProvider?.factById(forms.first.factId)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: M3EToggleButtonGroup(
              key: const ValueKey('doseUnitPicker'),
              type: M3EButtonGroupType.connected,
              selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
              onSelectedIndexChanged: (index) {
                if (index == null) return;
                final next = units[index];
                onUnitChanged(next);
                if (next == DoseUnit.iu && forms.length == 1) {
                  onIuFormChanged(forms.single);
                } else if (next != DoseUnit.iu) {
                  onIuFormChanged(null);
                }
              },
              actions: [
                for (final unit in units)
                  M3EToggleButtonGroupAction(
                    label: Text(
                      unit.localizedName,
                      key: ValueKey('doseUnit_${unit.name}'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (selectedUnit == DoseUnit.iu && forms.length > 1)
          FormDropdownField<IuForm>(
            key: const ValueKey('iuFormField'),
            value: selectedIuForm,
            label: t.iuForm,
            items: [
              for (final form in forms)
                DropdownMenuItem(
                  value: form,
                  child: Text(form.localizedName),
                ),
            ],
            onChanged: onIuFormChanged,
          ),
        if (selectedUnit == DoseUnit.iu &&
            forms.length > 1 &&
            selectedIuForm == null)
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 4),
            child: Text(
              t.iuFormRequired,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
          ),
        if (unitFact != null) CollapsibleFactsCard(facts: [unitFact]),
      ],
    );
  }
}
