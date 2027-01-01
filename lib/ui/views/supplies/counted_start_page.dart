import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial_history.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/compound_store.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/supplies/counted_entry.dart';
import 'package:mona/ui/views/supplies/saving.dart';
import 'package:mona/ui/views/supplies/strength_change.dart';
import 'package:mona/ui/views/supplies/vial_contents_card.dart';
import 'package:mona/ui/widgets/forms/model_form.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class CountedStartPage extends StatefulWidget {
  final int itemId;
  final Molecule? wanted;

  const CountedStartPage({super.key, required this.itemId, this.wanted});

  @override
  State<CountedStartPage> createState() => _CountedStartPageState();
}

/// @agent claude-opus-5-6
class _CountedStartPageState extends State<CountedStartPage>
    with Saving<CountedStartPage> {
  late final VialHistory _before =
      context.read<SupplyItemProvider>().historyOf(widget.itemId)!;
  late final Molecule _molecule = widget.wanted ??
      (_before.item.molecule.massUnit == DoseUnit.pieces.symbol
          ? activeCompoundFor(_before.item.molecule)?.toMolecule()
          : null) ??
      _before.item.molecule;
  late final CountedEntry _entry =
      CountedEntry.of(_before, molecule: _molecule);

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final history =
        context.watch<SupplyItemProvider>().historyOf(widget.itemId);
    if (history == null) return const Scaffold();
    final before = history.item.molecule;
    final contents = _entry.contents;
    final strength = contents?.strength.value;
    final molecule = _entry.storedMolecule!;
    final pen = history.pen == null ? null : _entry.pen;
    final sprayVolume = _entry.sprayVolume;
    final changesUnit =
        molecule.massUnit != before.massUnit || pen != history.pen;
    final isRefused = changesUnit && history.doses.isNotEmpty;
    final isChanged = contents != null &&
        strength != null &&
        contents.amount > Decimal.zero &&
        (changesUnit ||
            contents.amount != history.start.amount ||
            strength != history.start.strength.value ||
            sprayVolume != null && sprayVolume != history.vial?.sprayVolume);
    return ModelForm(
      title: t.correctStart,
      avatar: history.item.administrationRoute.icon,
      submitButtonLabel: t.save,
      submitButtonKey: const ValueKey('countedStartSave'),
      isFormValid: !isSaving && isChanged && !isRefused,
      saveChanges: () => save(
        (store) => store.correctStart(
          widget.itemId,
          totalDose: contents!.amount,
          strength: strength!,
          molecule: molecule.massUnit == before.massUnit ? null : molecule,
          pen: pen,
          sprayVolume: sprayVolume,
        ),
      ),
      fields: [
        if (history.pen != null && history.doses.isEmpty)
          ..._entry.penKinds(_refresh),
        ..._entry.fields(_refresh),
        if (isRefused)
          Padding(
            padding: const EdgeInsets.all(contentInset),
            child: ProblemText(t.unitStaysAfterDoses),
          ),
        if (contents != null)
          VialContentsCard(
            molecule: molecule,
            unit: _entry.unit,
            contents: contents,
            title: t.vialFilled,
          ),
        if (isChanged && !changesUnit)
          StrengthChange(
            before: history,
            after: history.withStart(
              totalDose: contents.amount,
              strength: strength,
              sprayVolume: sprayVolume,
            ),
          ),
      ],
    );
  }
}
