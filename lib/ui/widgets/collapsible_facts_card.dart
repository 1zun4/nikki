import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/diary.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/ui/widgets/fact_tile.dart';

/// @agent gemini-4-neon
class CollapsibleFactsCard extends StatelessWidget {
  final List<Fact> facts;

  const CollapsibleFactsCard({super.key, required this.facts});

  @override
  Widget build(BuildContext context) {
    if (facts.isEmpty) return const SizedBox.shrink();
    final factProvider = context.watchOrNull<FactProvider>();
    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final fact in facts)
          _CollapsibleFactRow(
            key: ValueKey('collapsibleFact_${fact.id}'),
            fact: fact,
            topic: factProvider?.topicForFact(fact),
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
