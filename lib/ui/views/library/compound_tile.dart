import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CompoundTile extends StatelessWidget {
  final Compound compound;

  const CompoundTile(this.compound, {super.key});

  @override
  Widget build(BuildContext context) {
    final facts = context.watch<FactProvider>();
    final own = facts.factsNaming(compound.key).length;
    final blended =
        context.watchOrNull<SupplyItemProvider>()?.blendedIn(compound.key);
    final all = facts.factsOn(compound, parts: blended ?? const {}).length;
    return TappableListTile(
      title: compound.localizedName,
      subtitle: [
        if (compound.pickerSubtitle case final subtitle?) subtitle,
        if (own > 0)
          t.factCount(count: all)
        else if (all > 0)
          t.factCountOfParts(count: all)
        else
          t.noFacts,
      ].join(' • '),
      onTap: () => openCompound(context, compound.toMolecule()),
    );
  }
}
