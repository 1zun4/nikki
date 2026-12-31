import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/dosing_basis.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/compound_l10n.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';

/// @agent gemini-4-neon
class DoseUnitPicker extends StatelessWidget {
  final Molecule molecule;
  final DosingBasis dosingBasis;
  final DoseUnit selectedUnit;
  final ValueChanged<DoseUnit> onUnitChanged;

  const DoseUnitPicker({
    super.key,
    required this.molecule,
    required this.dosingBasis,
    required this.selectedUnit,
    required this.onUnitChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (dosingBasis != DosingBasis.mass) return const SizedBox.shrink();
    final units =
        convertibleUnitsFor(molecule.normalizedName, molecule.massUnit);
    if (units.isEmpty) return const SizedBox.shrink();
    final selectedIndex = units.indexOf(selectedUnit);
    final factProvider = context.watchOrNull<FactProvider>();
    final unitFact = selectedUnit == DoseUnit.iu &&
            supportsVitaminDIu(molecule.normalizedName)
        ? factProvider?.factById(vitaminDUnitsFactId)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EToggleButtonGroup(
              key: const ValueKey('doseUnitPicker'),
              type: M3EButtonGroupType.connected,
              size: M3EButtonSize.md,
              selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
              onSelectedIndexChanged: (index) {
                if (index == null) return;
                onUnitChanged(units[index]);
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
        if (unitFact != null) CollapsibleFactsCard(facts: [unitFact]),
      ],
    );
  }
}
