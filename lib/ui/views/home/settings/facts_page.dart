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
/// @agent gemini-4-neon
class FactsPage extends StatefulWidget {
  const FactsPage({super.key, this.query = ''});

  final String query;

  @override
  State<FactsPage> createState() => _FactsPageState();
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class _FactsPageState extends State<FactsPage> {
  late final _search = TextEditingController(text: widget.query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FactProvider>();
    final topics = matchingFactTopics(provider.topics, _search.text);

    return Scaffold(
      appBar: AppBar(title: Text(t.facts)),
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

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
@visibleForTesting
List<FactTopic> matchingFactTopics(
  List<FactTopic> topics,
  String query,
) {
  final words = _normalize(query)
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  return [
    for (final FactTopic(:title, :facts) in topics)
      if ([
        for (final fact in facts)
          if (words.every(_searchable(title, fact).contains)) fact,
      ]
          case final matched when matched.isNotEmpty)
        FactTopic(title: title, facts: matched),
  ].sortedBy((topic) => topic.title.localized.toLowerCase());
}

final _searchTexts = Expando<({AppLocale locale, String text})>();

/// @agent claude-opus-5-6
String _searchable(LocalizedText title, Fact fact) {
  final locale = LocaleSettings.currentLocale;
  final known = _searchTexts[fact];
  if (known != null && known.locale == locale) return known.text;
  final text = _searchTextOf(title, fact);
  _searchTexts[fact] = (locale: locale, text: text);
  return text;
}

/// @agent claude-opus-5-6
String _searchTextOf(LocalizedText title, Fact fact) => _normalize([
      title.en,
      title.de,
      for (final Statement(:text, :sources) in fact.statements) ...[
        text.en,
        text.de,
        for (final source in sources) ...[
          source.localizedKind,
          if (source.who case final who?) ...[who.en, who.de],
          if (source.name case final name?) name,
          source.reference,
          source.quote,
        ],
      ],
    ].join(' '));

/// @agent gemini-4-neon
String _normalize(String text) => text.toLowerCase().replaceAll('μ', 'µ');
