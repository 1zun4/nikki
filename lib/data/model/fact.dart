import 'package:dart_mappable/dart_mappable.dart';

part 'fact.mapper.dart';

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class FactTopic with FactTopicMappable {
  final LocalizedText title;
  final List<Fact> facts;

  const FactTopic({required this.title, required this.facts});
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class Statement with StatementMappable {
  final LocalizedText text;
  final List<FactSource> sources;

  Statement({required this.text, required this.sources}) {
    if (sources.isEmpty) throw ArgumentError('"${text.en}" has no source');
  }
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class Fact extends Statement with FactMappable {
  final String id;
  final List<Statement> disagreeing;

  Fact({
    required this.id,
    required super.text,
    required super.sources,
    this.disagreeing = const [],
  });

  List<Statement> get statements => [this, ...disagreeing];
}

/// @agent claude-opus-5-6
@MappableEnum()
enum SourceKind {
  study,
  review,
  medicineLabel,
  guideline,
  report,
  communityModel,
}

/// @agent claude-opus-5-6
@MappableEnum()
enum QuoteCheck { pubMed, openFda, hand }

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
@MappableClass(generateMethods: GenerateMethods.decode)
class FactSource with FactSourceMappable {
  final SourceKind kind;
  final LocalizedText? who;
  final String? name;
  final String? pmid;
  final String? doi;
  final String? setId;
  final String? euNumber;
  final String? url;
  final String quote;
  final QuoteCheck checkedBy;
  final DateTime checkedOn;

  FactSource({
    required this.kind,
    this.who,
    this.name,
    this.pmid,
    this.doi,
    this.setId,
    this.euNumber,
    this.url,
    required this.quote,
    required this.checkedBy,
    required this.checkedOn,
  }) {
    if (quoteParts.any((part) => part.trim().isEmpty)) {
      throw ArgumentError('$reference has no quote');
    }
    final isNamed = switch (kind) {
      SourceKind.study => who?.en.contains(RegExp(r'\d')) ?? false,
      SourceKind.review => true,
      _ => _hasText(name),
    };
    if (!isNamed) throw ArgumentError('$reference does not say who or what');
    final isFound = switch (kind) {
      SourceKind.study || SourceKind.review => _hasText(pmid),
      SourceKind.medicineLabel =>
        _hasText(setId) || (_hasText(euNumber) && _hasText(url)),
      _ => _hasText(pmid) || _hasText(url),
    };
    if (!isFound) throw ArgumentError('"$quote" cannot be looked up');
    final isChecked = switch (checkedBy) {
      QuoteCheck.pubMed => _hasText(pmid),
      QuoteCheck.openFda => _hasText(setId),
      QuoteCheck.hand => true,
    };
    if (!isChecked) throw ArgumentError('$reference is not in $checkedBy');
  }

  List<String> get quoteParts => quote.split('[…]');

  Uri get link => Uri.parse(switch (this) {
        FactSource(:final pmid?) => 'https://pubmed.ncbi.nlm.nih.gov/$pmid/',
        FactSource(:final setId?) =>
          'https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=$setId',
        _ => url!,
      });

  String get reference => [
        if (pmid != null) 'PubMed $pmid',
        if (doi != null) 'doi $doi',
        if (setId != null) 'DailyMed $setId',
        if (euNumber != null) euNumber,
        if (url != null) url,
      ].join(', ');
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class LocalizedText with LocalizedTextMappable {
  final String en;
  final String de;

  LocalizedText({required this.en, required this.de}) {
    if (en.trim().isEmpty || de.trim().isEmpty) {
      throw ArgumentError('"$en$de" is not translated');
    }
  }
}

/// @agent gemini-4-neon
bool _hasText(String? value) => value != null && value.trim().isNotEmpty;
