import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/compound_catalogue.dart';
import 'package:mona/data/model/compound_facts.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/model/vial_contents.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/data/providers/supply_item_provider.dart';
import 'package:mona/i18n/helpers/compound_facts_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/helpers/vial_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/services/preferences_service.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/narrow_screen.dart';
import 'package:mona/ui/extensions/single_page.dart';
import 'package:mona/ui/views/home/settings/compounds/blend_page.dart';
import 'package:mona/ui/views/library/compound_diary_card.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';
import 'package:mona/ui/widgets/titled_card.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
Future<void> openCompound(BuildContext context, Molecule molecule) =>
    Navigator.of(context).bringToTop(
      (CompoundPage, molecule.normalizedName),
      (_) => CompoundPage(molecule: molecule),
    );

/// @agent claude-opus-5-6
class CompoundPage extends StatefulWidget {
  final Molecule molecule;

  const CompoundPage({super.key, required this.molecule});

  @override
  State<CompoundPage> createState() => _CompoundPageState();
}

/// @agent claude-opus-5-6
class _CompoundPageState extends State<CompoundPage> {
  final _warnings = GlobalKey();

  void _showWarnings() => Scrollable.ensureVisible(
        _warnings.currentContext!,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );

  @override
  Widget build(BuildContext context) {
    final compound =
        context.watch<PreferencesService>().compoundOf(widget.molecule);
    final provider = context.watchOrNull<FactProvider>();
    final name = compound.localizedName;
    final blended =
        context.watchOrNull<SupplyItemProvider>()?.blendedIn(compound.key);
    final parts = {...CompoundCatalogue.partsOf(compound), ...?blended};
    final facts = CompoundFacts(
      provider?.factsOn(compound, parts: parts) ?? const [],
      compound: compound.key,
      parts: parts,
    );
    final synonyms = {
      if (compound.localizedDisplaySynonym case final synonym?) synonym,
      for (final synonym in compound.synonyms)
        if (synonym.toLowerCase() != name.toLowerCase()) synonym,
    };
    final warnings = facts.countOf(FactAspect.warnings);
    return Scaffold(
      appBar: AppBar(title: FittedTitle(name)),
      body: MainPageWrapper(
        isLoading: provider?.isLoading ?? false,
        isEmpty: false,
        emptyMessage: '',
        child: SingleChildScrollView(
          padding: pagePadding.copyWith(
            bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (synonyms.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: contentInset, vertical: 4),
                  child: Text(synonyms.join(', ')),
                ),
              if (compound.isBlend)
                TitledCard(
                  title: t.blend,
                  children: [
                    TappableListTile(
                      key: const ValueKey('openBlend'),
                      leading: const Icon(Symbols.group_work_rounded),
                      title: compound.partsSummary,
                      subtitle: compound.knowsShares
                          ? null
                          : VialProblem.noDose.localizedText,
                      trailing: context.isNarrow
                          ? null
                          : const Icon(Symbols.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BlendPage(compound: compound),
                        ),
                      ),
                    ),
                  ],
                )
              else if (compound.parts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: contentInset, vertical: 4),
                  child: Text(compound.partsSummary),
                ),
              if (warnings > 0)
                TitledCard(
                  children: [
                    TappableListTile(
                      key: const ValueKey('jumpToWarnings'),
                      leading: Icon(
                        Symbols.warning_rounded,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: t.jumpToWarnings(count: warnings),
                      fitsTitle: true,
                      trailing: const Icon(Symbols.arrow_downward_rounded),
                      onTap: _showWarnings,
                    ),
                  ],
                ),
              CompoundDiaryCard(compound: compound),
              if (provider?.factsNaming(compound.key).isEmpty ?? true)
                Padding(
                  key: const ValueKey('noFacts'),
                  padding: const EdgeInsets.all(contentInset),
                  child: Text(
                    facts.isEmpty
                        ? t.noFactsOn(name: name)
                        : t.onlyFactsOnParts(name: name),
                  ),
                ),
              for (final MapEntry(key: aspect, value: groups)
                  in facts.byAspect.entries)
                _AspectCard(
                  key: aspect == FactAspect.warnings
                      ? _warnings
                      : ValueKey(aspect),
                  aspect: aspect,
                  groups: groups,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _AspectCard extends StatefulWidget {
  final FactAspect aspect;
  final List<ScopedFacts> groups;

  const _AspectCard({super.key, required this.aspect, required this.groups});

  @override
  State<_AspectCard> createState() => _AspectCardState();
}

/// @agent claude-opus-5-6
class _AspectCardState extends State<_AspectCard> {
  late bool _showsAll =
      const {FactAspect.warnings, FactAspect.taking}.contains(widget.aspect);

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final group in widget.groups)
        for (final (index, fact) in group.facts.indexed)
          (scope: index == 0 ? group.localizedScope : null, fact: fact),
    ];
    final shown = _showsAll || rows.length <= 4 ? rows.length : 3;
    return TitledCard(
      title: widget.aspect.localizedName,
      children: [
        for (final (:scope, :fact) in rows.take(shown)) ...[
          if (scope != null) _ScopeLabel(scope),
          FactTile(fact, key: ValueKey(fact.id)),
        ],
        if (shown < rows.length)
          TappableListTile(
            key: ValueKey('more_${widget.aspect.name}'),
            leading: const Icon(Symbols.expand_more_rounded),
            title: t.moreFacts(count: rows.length - shown),
            onTap: () => setState(() => _showsAll = true),
          ),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _ScopeLabel extends StatelessWidget {
  final String text;

  const _ScopeLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: contentInset, vertical: 12),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Icon(
              Symbols.group_work_rounded,
              size: 20,
              color: theme.colorScheme.tertiary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.tertiary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
