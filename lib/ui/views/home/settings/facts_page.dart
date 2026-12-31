import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:mona/data/model/fact.dart';
import 'package:mona/data/providers/fact_provider.dart';
import 'package:mona/i18n/helpers/fact_l10n.dart';
import 'package:mona/i18n/translations.g.dart';
import 'package:mona/ui/constants/dimensions.dart';
import 'package:mona/ui/widgets/fact_tile.dart';
import 'package:mona/ui/widgets/forms/form_text_field.dart';
import 'package:mona/ui/widgets/main_page_wrapper.dart';
import 'package:provider/provider.dart';

/// @agent claude-opus-5-6
class FactsPage extends StatefulWidget {
  const FactsPage({super.key});

  @override
  State<FactsPage> createState() => _FactsPageState();
}

/// @agent claude-opus-5-6
class _FactsPageState extends State<FactsPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<FactTopic> _matches(List<FactTopic> topics) {
    final words = _search.text.toLowerCase().split(' ');
    return [
      for (final FactTopic(:title, :facts) in topics)
        FactTopic(
          title: title,
          facts: [
            for (final fact in facts)
              if (words.every(_searchable(title, fact).contains)) fact,
          ],
        ),
    ]
        .where((topic) => topic.facts.isNotEmpty)
        .sortedBy((topic) => topic.title.localized.toLowerCase());
  }

  String _searchable(LocalizedText title, Fact fact) => [
        title.localized,
        for (final Statement(:text, :sources) in fact.statements) ...[
          text.localized,
          for (final source in sources) ...[
            source.localizedKind,
            source.reference,
            source.quote,
          ],
        ],
      ].join(' ').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FactProvider>();
    final topics = _matches(provider.topics);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.facts),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: Column(
        children: [
          Padding(
            padding: pagePadding,
            child: FormTextField(
              fieldKey: const ValueKey('factsSearch'),
              controller: _search,
              inputType: TextInputType.text,
              onChanged: () => setState(() {}),
              label: t.factsSearch,
            ),
          ),
          Expanded(
            child: MainPageWrapper(
              isLoading: provider.isLoading,
              isEmpty: topics.isEmpty,
              emptyMessage: t.factsNoMatch,
              child: ListView.builder(
                padding: pagePadding +
                    EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: topics.length,
                itemBuilder: (context, index) => _TopicView(topics[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// @agent claude-opus-5-6
class _TopicView extends StatelessWidget {
  const _TopicView(this.topic);

  final FactTopic topic;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: contentInset, vertical: 8),
          child: Text(topic.title.localized),
        ),
        M3ESegmentedColumn(
          padding: EdgeInsets.zero,
          children: [
            for (final fact in topic.facts)
              FactTile(fact, key: ValueKey(fact.id)),
          ],
        ),
        const SizedBox(height: borderPadding),
      ],
    );
  }
}
