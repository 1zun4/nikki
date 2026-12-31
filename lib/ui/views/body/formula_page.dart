import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/views/body/titled_card.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/liquid_glass_bottom_clamp.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class FormulaPage extends StatelessWidget {
  final String title;
  final List<String> steps;
  final List<String> sourcedSteps;
  final List<String> factIds;

  const FormulaPage({
    super.key,
    required this.title,
    required this.steps,
    this.sourcedSteps = const [],
    required this.factIds,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final facts = context.watch<FactProvider>();
    final isSourced = factIds.every((id) => facts.factById(id) != null);
    return LiquidGlassBottomClamp(
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        appBar: AppBar(
          title: Text(title),
          backgroundColor: colorScheme.surfaceContainer,
        ),
        body: SafeArea(
          child: ListView(
            padding: pagePadding.copyWith(bottom: 24),
            children: [
              TitledCard(
                title: t.howCalculated,
                children: [
                  for (final step in [
                    ...steps,
                    if (isSourced) ...sourcedSteps,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(step),
                    ),
                ],
              ),
              FactsCard(factIds: factIds),
              if (!facts.isLoading && !isSourced)
                M3ESegmentedColumn(
                  padding: EdgeInsets.zero,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  color: colorScheme.surface,
                  children: [
                    TappableListTile(
                      key: const ValueKey('sourceFollows'),
                      leading: const Icon(Symbols.hourglass_empty_rounded),
                      title: t.sourceFollows,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
