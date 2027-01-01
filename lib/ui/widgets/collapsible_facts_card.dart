import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/model/molecule.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/helpers/molecule_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/views/library/compound_page.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/tappable_list_tile.dart';

const _initialFactLimit = 3;

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class CollapsibleFactsCard extends StatefulWidget {
  final List<Fact> facts;
  final String? allFactsLabel;
  final Molecule? allFactsOn;

  const CollapsibleFactsCard({
    super.key,
    required this.facts,
    this.allFactsLabel,
    this.allFactsOn,
  });

  @override
  State<CollapsibleFactsCard> createState() => _CollapsibleFactsCardState();
}

/// @agent gemini-4-neon
/// @agent claude-opus-5-6
class _CollapsibleFactsCardState extends State<CollapsibleFactsCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final allFactsOn = widget.allFactsOn;
    if (widget.facts.isEmpty && allFactsOn == null) {
      return const SizedBox.shrink();
    }
    final factProvider = context.watchOrNull<FactProvider>();
    final visibleFacts = _showAll || widget.facts.length <= _initialFactLimit
        ? widget.facts
        : widget.facts.take(_initialFactLimit).toList();
    final remaining = widget.facts.length - visibleFacts.length;

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final fact in visibleFacts)
          _CollapsibleFactRow(
            key: ValueKey('collapsibleFact_${fact.id}'),
            fact: fact,
            topic: factProvider?.topicForFact(fact),
          ),
        if (remaining > 0)
          TappableListTile(
            key: const ValueKey('showMoreFacts'),
            title: t.moreFacts(count: remaining),
            leading: const Icon(Symbols.expand_more_rounded),
            onTap: () => setState(() => _showAll = true),
          ),
        if (allFactsOn != null)
          TappableListTile(
            key: const ValueKey('allFactsOnCompound'),
            title: widget.allFactsLabel ??
                t.allFactsOn(name: allFactsOn.localizedName),
            leading: const Icon(Symbols.menu_book_rounded),
            trailing: const Icon(Symbols.chevron_right_rounded),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CompoundPage(molecule: allFactsOn),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// @agent gemini-4-neon
class _CollapsibleFactRow extends StatefulWidget {
  final Fact fact;
  final FactTopic? topic;

  const _CollapsibleFactRow({
    super.key,
    required this.fact,
    required this.topic,
  });

  @override
  State<_CollapsibleFactRow> createState() => _CollapsibleFactRowState();
}

/// @agent gemini-4-neon
class _CollapsibleFactRowState extends State<_CollapsibleFactRow> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = widget.fact.localizedLabel(topic: widget.topic);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _isOpen,
          child: InkWell(
            onTap: () => setState(() => _isOpen = !_isOpen),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Symbols.menu_book_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isOpen
                        ? Symbols.expand_less_rounded
                        : Symbols.expand_more_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isOpen) FactTile(widget.fact),
      ],
    );
  }
}
