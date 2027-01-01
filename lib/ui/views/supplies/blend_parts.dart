import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/views/home/settings/compounds/compound_picker_page.dart';
import 'package:mona/ui/widgets/ingredient_amount_dialog.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class BlendParts extends StatelessWidget {
  final List<CompoundPart> parts;
  final ValueChanged<List<CompoundPart>> onChanged;
  final VialProblem? problem;
  final bool isFixed;
  final Set<String> excludes;

  const BlendParts({
    super.key,
    required this.parts,
    required this.onChanged,
    this.problem,
    this.isFixed = false,
    this.excludes = const {},
  });

  Future<void> _add(BuildContext context) async {
    final preferences = context.read<PreferencesService>();
    final picked = await Navigator.of(context).push<Molecule>(
      MaterialPageRoute<Molecule>(
        fullscreenDialog: true,
        builder: (_) => CompoundPickerPage(
          singleOnly: true,
          excludeKeys: {
            ...excludes,
            for (final part in parts) part.normalizedCompound,
          },
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final part = await showDialog<CompoundPart>(
      context: context,
      builder: (_) => IngredientAmountDialog(
        molecule: picked,
        initialUnit: preferences.compoundFor(picked)?.effectiveDisplayUnit ??
            DoseUnit.mg,
      ),
    );
    if (part != null) onChanged([...parts, part]);
  }

  Future<void> _edit(BuildContext context, int index) async {
    final part = parts[index];
    final changed = await showDialog<CompoundPart>(
      context: context,
      builder: (_) => IngredientAmountDialog(
        molecule: part.molecule,
        initialUnit: part.effectiveDisplayUnit ?? DoseUnit.mg,
        amount: part.hasAmount ? part.displayAmount : null,
      ),
    );
    if (changed != null) onChanged([...parts]..[index] = changed);
  }

  @override
  Widget build(BuildContext context) => TitledCard(
        title: t.blendParts,
        children: [
          for (final (index, part) in parts.indexed)
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                key: ValueKey('blendPart_${part.normalizedCompound}'),
                title: Text(part.molecule.localizedName),
                subtitle: part.hasAmount
                    ? Text(
                        part.localizedShare(part.amount.toRational()),
                        style: Theme.of(context).textTheme.titleLarge,
                      )
                    : ProblemText(VialProblem.noDose.localizedText),
                trailing: isFixed
                    ? const Icon(Symbols.edit_rounded)
                    : IconButton(
                        tooltip: '${t.delete}: ${part.molecule.localizedName}',
                        icon: const Icon(Symbols.delete_rounded),
                        onPressed: () => onChanged([...parts]..removeAt(index)),
                      ),
                onTap: () => _edit(context, index),
              ),
            ),
          if (problem case final problem? when problem != VialProblem.noDose)
            Padding(
              padding: const EdgeInsets.all(16),
              child: ProblemText(problem.localizedText),
            ),
          if (!isFixed && parts.length < 10)
            TappableListTile(
              key: const ValueKey('addBlendPart'),
              leading: const Icon(Symbols.add_rounded),
              title: t.addAnotherIngredient,
              onTap: () => _add(context),
            ),
        ],
      );
}

/// @agent claude-opus-5-6
class TwoChoices extends StatelessWidget {
  final List<String> labels;
  final List<String> keys;
  final int selected;
  final ValueChanged<int> onSelected;

  const TwoChoices({
    super.key,
    required this.labels,
    required this.keys,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: M3EToggleButtonGroup(
          type: M3EButtonGroupType.connected,
          size: M3EButtonSize.md,
          selectedIndex: selected,
          onSelectedIndexChanged: (index) {
            if (index != null) onSelected(index);
          },
          actions: [
            for (final (index, label) in labels.indexed)
              M3EToggleButtonGroupAction(
                label: Text(label, key: ValueKey(keys[index])),
              ),
          ],
        ),
      );
}
