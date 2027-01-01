import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:mona/data/model/compound.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/widgets/collapsible_facts_card.dart';
import 'package:mona/ui/widgets/forms/form_dropdown_field.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:rational/rational.dart';

typedef DrawSource = ({String name, Decimal amount, Draw draw});

/// @agent claude-opus-5-6
class DrawCard extends StatelessWidget {
  final Molecule molecule;
  final DoseUnit? unit;
  final Draw? draw;
  final SyringeSize? syringe;
  final ValueChanged<SyringeSize?> onSyringeChanged;
  final bool hasSyringe;
  final List<DrawSource> sources;
  final List<(CompoundPart, Rational)> parts;
  final List<Widget> actions;

  const DrawCard({
    super.key,
    required this.molecule,
    this.unit,
    required this.draw,
    required this.syringe,
    required this.onSyringeChanged,
    this.hasSyringe = true,
    this.sources = const [],
    this.parts = const [],
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unitsFact = hasSyringe
        ? context.watchOrNull<FactProvider>()?.factById('u100_units')
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TitledCard(
          title: hasSyringe ? t.drawTitle : t.takeTitle,
          children: [
            if (draw case final draw?) _amount(theme, draw),
            for (final (index, source) in sources.indexed)
              Padding(
                padding: const EdgeInsets.all(16),
                child: LargeValue(
                  label:
                      '${index == 0 ? t.firstVial(name: source.name) : t.secondVial(name: source.name)}'
                      ' • ${molecule.localizedMass(source.amount, unit: unit)}',
                  value: source.draw.localized(syringe: syringe),
                ),
              ),
            ...actions,
            if (hasSyringe)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: FormDropdownField<SyringeSize?>(
                  key: const ValueKey('syringeSize'),
                  value: syringe,
                  label: t.syringeSize,
                  items: [
                    DropdownMenuItem(child: Text(t.syringeNone)),
                    for (final size in SyringeSize.values)
                      DropdownMenuItem(
                        value: size,
                        child: Text(size.localizedName),
                      ),
                  ],
                  onChanged: onSyringeChanged,
                ),
              ),
          ],
        ),
        if (parts.isNotEmpty)
          TitledCard(
            title: t.inThisDraw,
            children: [
              for (final (part, share) in parts)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LargeValue(
                    label: part.molecule.localizedName,
                    value: part.localizedShare(share),
                  ),
                ),
            ],
          ),
        if (unitsFact != null) CollapsibleFactsCard(facts: [unitsFact]),
      ],
    );
  }

  Widget _amount(ThemeData theme, Draw draw) {
    final volume = draw.volume.value;
    final units = draw.units.value;
    final style = theme.textTheme.headlineMedium;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (volume == null || units == null)
            ProblemText(draw.volume.problem?.localizedText ?? '–')
          else if (draw.measure != Measure.milliliters)
            FittingText(
              volume.localizedIn(draw.measure),
              key: const ValueKey('drawAmount'),
              style: style,
            )
          else ...[
            Wrap(
              key: const ValueKey('drawAmount'),
              spacing: 24,
              children: [
                if (syringe != SyringeSize.ml3)
                  FittingText(
                    units.localizedUnits,
                    style: style?.copyWith(color: theme.colorScheme.tertiary),
                  ),
                FittingText(volume.localizedVolume, style: style),
              ],
            ),
            if (syringe case final syringe?) _Syringe(draw, syringe),
          ],
          for (final problem in draw.doesNotFit)
            ProblemText(
              switch (draw.localizedMissing(molecule, unit: unit)) {
                final missing? when problem == VialProblem.vialTooEmpty =>
                  '${problem.localizedText}: $missing',
                _ => problem.localizedText,
              },
            ),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _Syringe extends StatelessWidget {
  final Draw draw;
  final SyringeSize size;

  const _Syringe(this.draw, this.size);

  List<String> get _marks => switch (size) {
        SyringeSize.units30 => ['0', '10', '20', '30'],
        SyringeSize.units50 => ['0', '25', '50'],
        SyringeSize.units100 => ['0', '25', '50', '75', '100'],
        SyringeSize.ml3 => ['0', '1', '2', '3'],
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      label: t.drawOnSyringe(
        draw: draw.localized(syringe: size),
        size: size.localizedName,
      ),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('syringeBar'),
            height: 28,
            clipBehavior: Clip.antiAlias,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              border: Border.all(color: colors.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: FractionallySizedBox(
              widthFactor: draw.partOf(size),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.tertiary,
                  border: BorderDirectional(
                    end: BorderSide(color: colors.onSurface, width: 3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final mark in _marks)
                Text(mark, style: theme.textTheme.labelMedium),
            ],
          ),
        ],
      ),
    );
  }
}
