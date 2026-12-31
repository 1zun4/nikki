import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class VialContentsCard extends StatelessWidget {
  final Molecule molecule;
  final DoseUnit? unit;
  final VialContents contents;
  final bool showsStrength;
  final String? title;

  const VialContentsCard({
    super.key,
    required this.molecule,
    this.unit,
    required this.contents,
    this.showsStrength = true,
    this.title,
  });

  @override
  Widget build(BuildContext context) => TitledCard(
        key: const ValueKey('vialContents'),
        title: title,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                if (showsStrength)
                  switch (contents.strength) {
                    (value: _?, problem: _) => LargeValue(
                        label: t.vialStrength,
                        value: contents.localizedStrength(molecule, unit: unit),
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    (value: _, problem: final problem) =>
                      ProblemText(problem?.localizedText ?? '–'),
                  },
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    if (!contents.countsOnly(molecule))
                      LargeValue(
                        label: contents.measure == Measure.milliliters
                            ? t.vialAmount
                            : t.wholeHolds,
                        value:
                            molecule.localizedMass(contents.amount, unit: unit),
                      ),
                    if (contents.volume.value != null && showsStrength)
                      LargeValue(
                        label: contents.measure == Measure.milliliters
                            ? t.vialVolume
                            : t.wholeHolds,
                        value: contents.localizedVolume,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
}
