import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:m3e_core/m3e_core.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/build_context_extensions.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/extensions/source_kind_icon.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// @agent gemini-4-neon
class FactsCard extends StatelessWidget {
  final List<String> factIds;

  const FactsCard({super.key, required this.factIds});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FactProvider>();
    final facts = [
      for (final id in factIds)
        if (provider.factById(id) case final fact?) fact,
    ];
    if (facts.isEmpty) return const SizedBox.shrink();

    return M3ESegmentedColumn(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      children: [
        for (final fact in facts) FactTile(fact),
      ],
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactTile extends StatelessWidget {
  const FactTile(this.fact, {super.key});

  final Fact fact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding:
              const EdgeInsets.only(left: contentInset, top: 12, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatementView(fact),
              if (fact.disagreeing.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: contentInset),
                  child: Row(
                    children: [
                      Icon(Symbols.balance_rounded,
                          size: 20, color: theme.colorScheme.tertiary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.factsOtherStudies,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(color: theme.colorScheme.tertiary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                ...fact.disagreeing.map(_StatementView.new),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _StatementView extends StatelessWidget {
  const _StatementView(this.statement);

  final Statement statement;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          child: Padding(
            padding: const EdgeInsets.only(right: contentInset),
            child: Text(statement.text.localized,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
        ),
        ...statement.sources.map(_SourceView.new),
      ],
    );
  }
}

/// @agent claude-opus-5-6
class _SourceView extends StatefulWidget {
  const _SourceView(this.source);

  final FactSource source;

  @override
  State<_SourceView> createState() => _SourceViewState();
}

/// @agent claude-opus-5-6
class _SourceViewState extends State<_SourceView> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final source = widget.source;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                expanded: _isOpen,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _isOpen = !_isOpen),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(source.kind.icon, size: 20, color: color),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            source.localizedKind,
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: color),
                          ),
                        ),
                        Icon(
                          _isOpen
                              ? Symbols.expand_less_rounded
                              : Symbols.expand_more_rounded,
                          size: 20,
                          color: color,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: t.openSource(source: source.reference),
              icon: const Icon(Symbols.open_in_new_rounded),
              iconSize: 20,
              color: color,
              onPressed: () =>
                  launchUrl(source.link, mode: LaunchMode.externalApplication),
            ),
          ],
        ),
        if (_isOpen) _QuoteView(source),
      ],
    );
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _QuoteView extends StatelessWidget {
  const _QuoteView(this.source);

  final FactSource source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date =
        DateFormat.yMMMd(context.intlLanguageTag).format(source.checkedOn);
    final check = switch (source.checkedBy) {
      QuoteCheck.pubMed => t.quoteCompared(service: 'PubMed', date: date),
      QuoteCheck.openFda => t.quoteCompared(service: 'openFDA', date: date),
      QuoteCheck.hand => t.quoteCheckedByHand(date: date),
    };

    return Semantics(
      container: true,
      child: Container(
        margin: const EdgeInsets.only(right: contentInset, bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('“${source.quote}”', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              '${source.reference}\n$check',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
