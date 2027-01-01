import 'package:collection/collection.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:mona/data/model/ester.dart';
import 'package:mona/data/model/half_life.dart';
import 'package:mona/data/model/lab_marker.dart';
import 'package:mona/data/model/time_to_peak.dart';

part 'fact.mapper.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
@MappableClass(generateMethods: GenerateMethods.decode)
class FactTopic with FactTopicMappable {
  final LocalizedText title;
  final List<Fact> facts;

  FactTopic({required this.title, required this.facts}) {
    if (facts.isEmpty) throw ArgumentError('"${title.en}" has no facts');
  }
}

/// @agent claude-opus-5-6
@MappableClass(generateMethods: GenerateMethods.decode)
class Statement with StatementMappable {
  final LocalizedText text;
  final List<FactSource> sources;
  final HalfLife? halfLife;
  final TimeToPeak? timeToPeak;

  Statement({
    required this.text,
    required this.sources,
    this.halfLife,
    this.timeToPeak,
  }) {
    if (sources.isEmpty) throw ArgumentError('"${text.en}" has no source');
    final quotes = [for (final source in sources) ...source.quoteParts];
    if (halfLife case final halfLife?) {
      if (!quotes.any(halfLife.isIn)) {
        throw ArgumentError('no quote of "${text.en}" has its half-life');
      }
    }
    if (timeToPeak case final timeToPeak?) {
      if (!quotes.any(timeToPeak.isIn)) {
        throw ArgumentError('no quote of "${text.en}" has its peak');
      }
    }
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
@MappableClass(generateMethods: GenerateMethods.decode)
class Fact extends Statement with FactMappable {
  final String id;
  final List<String> compounds;
  final List<String> alongside;
  final List<String> markers;
  final FactAspect? aspect;
  final LocalizedText? label;
  final List<String> routes;
  final Ester? ester;
  final List<Statement> disagreeing;

  Fact({
    required this.id,
    this.compounds = const [],
    this.alongside = const [],
    this.markers = const [],
    this.aspect,
    this.label,
    super.halfLife,
    super.timeToPeak,
    this.routes = const [],
    this.ester,
    required super.text,
    required super.sources,
    this.disagreeing = const [],
  }) {
    if (!_hasText(id)) throw ArgumentError('fact has no id');
    for (final name in [...compounds, ...alongside]) {
      if (name.isEmpty || name != name.trim().toLowerCase()) {
        throw ArgumentError('"$name" is not a normalized name');
      }
    }
    for (final marker in markers) {
      if (LabMarker.named(marker) == null || aspect != FactAspect.labs) {
        throw ArgumentError('$id cannot stand at the lab value "$marker"');
      }
    }
    if (compounds.isEmpty && alongside.isNotEmpty) {
      throw ArgumentError('$id is alongside nothing');
    }
    if (halfLife != null && timeToPeak != null) {
      throw ArgumentError('$id says two things at once');
    }
    if (halfLife != null || timeToPeak != null) {
      if (aspect != FactAspect.halfLife || compounds.isEmpty) {
        throw ArgumentError('$id is not about a half-life');
      }
      if (routes.isEmpty) throw ArgumentError('$id has no route');
    } else if (ester != null) {
      throw ArgumentError('$id names an ester without its half-life');
    }
  }

  bool holdsFor(String? route) =>
      route == null || routes.isEmpty || routes.contains(route);

  HalfLife? get disagreeingHalfLife {
    final own = halfLife;
    final others = [
      for (final other in disagreeing)
        if (other.halfLife case final it?) it,
    ];
    if (own == null || !others.any(own.differsWidelyFrom)) return null;
    final shortest = minBy(others, (it) => it.shortestHours)!;
    final longest = maxBy(others, (it) => it.longestHours)!;
    return shortest.unit == longest.unit
        ? HalfLife(from: shortest.from, to: longest.to, unit: longest.unit)
        : HalfLife(from: shortest.shortestHours, to: longest.longestHours);
  }

  List<Statement> get statements => [this, ...disagreeing];
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
@MappableEnum()
enum FactAspect {
  status,
  mechanism,
  studied,
  halfLife,
  dose,
  taking,
  storage,
  sideEffects,
  warnings,
  units,
  labs,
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
  final String? erratum;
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
    this.erratum,
    this.setId,
    this.euNumber,
    this.url,
    required this.quote,
    required this.checkedBy,
    required this.checkedOn,
  }) {
    if (name != null && !_hasText(name)) {
      throw ArgumentError('name is blank');
    }
    if (doi != null && !_hasText(doi)) {
      throw ArgumentError('doi is blank');
    }
    if (pmid != null && !_digits.hasMatch(pmid!)) {
      throw ArgumentError('invalid pmid "$pmid"');
    }
    if (erratum != null && !_digits.hasMatch(erratum!)) {
      throw ArgumentError('invalid erratum "$erratum"');
    }
    if (setId != null && !_uuid.hasMatch(setId!)) {
      throw ArgumentError('invalid setId "$setId"');
    }
    if (euNumber != null && !_euApproval.hasMatch(euNumber!)) {
      throw ArgumentError('invalid euNumber "$euNumber"');
    }
    if (url != null) {
      final parsed = Uri.tryParse(url!);
      if (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty) {
        throw ArgumentError('invalid url "$url"');
      }
    }
    if (quoteParts.any((part) => part.trim().isEmpty)) {
      throw ArgumentError('$reference has no quote');
    }
    final isNamed = switch (kind) {
      SourceKind.study => who?.en.contains(RegExp(r'\d')) ?? false,
      SourceKind.review => true,
      _ => name != null,
    };
    if (!isNamed) throw ArgumentError('$reference does not say who or what');
    final isFound = switch (kind) {
      SourceKind.study || SourceKind.review => pmid != null,
      SourceKind.medicineLabel =>
        setId != null || (euNumber != null && url != null),
      _ => pmid != null || url != null,
    };
    if (!isFound) throw ArgumentError('"$quote" cannot be looked up');
    final isChecked = switch (checkedBy) {
      QuoteCheck.pubMed => pmid != null,
      QuoteCheck.openFda => setId != null,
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

final _digits = RegExp(r'^\d+$');
final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final _euApproval = RegExp(r'^EU/\d/\d{2}/\d{3,4}(?:/\d{3})?$');

/// @agent gemini-4-neon
bool _hasText(String? value) => value != null && value.trim().isNotEmpty;
