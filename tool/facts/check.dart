import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'package:mona/data/model/fact.dart';
import 'package:xml/xml.dart';

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Future<void> main() async {
  final client = http.Client();
  final check = FactCheck(client);
  await check.run([
    for (final file in Directory('assets/facts')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json')))
      ...FactTopicMapper.fromJson(file.readAsStringSync()).facts,
  ]);
  client.close();

  stdout.writeln('${check.found.length} quotes found at their source');
  for (final (title, lines) in [
    ('Checked by hand', check.byHand),
    ('Errata', check.errata),
    ('Could not be compared', check.unchecked),
    ('Warnings', check.warnings),
    ('Problems', check.problems),
  ]) {
    if (lines.isEmpty) continue;
    stdout.writeln('\n$title');
    lines.sorted().map((line) => '- $line').forEach(stdout.writeln);
  }
  if (check.problems.isNotEmpty) exitCode = 1;
}

typedef _Citation = ({String factId, FactSource source});

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
class FactCheck {
  FactCheck(this._client, {this.pause = const Duration(seconds: 2)});

  final http.Client _client;
  final Duration pause;

  final found = <String>[];
  final byHand = <String>[];
  final errata = <String>[];
  final unchecked = <String>[];
  final warnings = <String>[];
  final problems = <String>[];

  Future<void> run(Iterable<Fact> facts) async {
    final citations = [
      for (final fact in facts)
        for (final statement in fact.statements)
          for (final source in statement.sources)
            (factId: fact.id, source: source),
    ];
    for (final (:factId, :source) in citations) {
      if (source.checkedBy != QuoteCheck.hand) continue;
      final day = source.checkedOn.toIso8601String().substring(0, 10);
      byHand.add('$day $factId: ${source.reference}');
    }
    await _checkPapers(citations.where((c) => c.source.pmid != null));
    await _checkLabels(citations.where((c) => c.source.setId != null));
  }

  Future<void> _checkPapers(Iterable<_Citation> citations) async {
    final byPmid = groupBy(citations, (c) => c.source.pmid!);
    for (final pmids in byPmid.keys.slices(100)) {
      final records = await _answer(
        Uri.https('eutils.ncbi.nlm.nih.gov', 'entrez/eutils/efetch.fcgi',
            {'db': 'pubmed', 'retmode': 'xml', 'id': pmids.join(',')}),
        _paperRecords,
      );
      if (records == null) {
        for (final pmid in pmids) {
          for (final citation in byPmid[pmid]!) {
            _unchecked(citation);
          }
        }
        continue;
      }
      for (final pmid in pmids) {
        for (final citation in byPmid[pmid]!) {
          _checkPaper(citation, records[pmid]);
        }
      }
    }
  }

  void _checkPaper(_Citation citation, XmlElement? record) {
    if (record == null) return _problem(citation, 'is not in PubMed');

    Iterable<String> texts(String name) =>
        record.findAllElements(name).map((element) => element.innerText);

    final corrections = record.findAllElements('CommentsCorrections').toList();
    final refTypes =
        corrections.map((element) => element.getAttribute('RefType')).toSet();

    var isCompromised = false;
    if (texts('PublicationType').contains('Retracted Publication') ||
        refTypes.contains('RetractionIn') ||
        refTypes.contains('PartialRetractionIn')) {
      _problem(citation, 'was retracted');
      isCompromised = true;
    }
    if (refTypes.contains('ExpressionOfConcernIn')) {
      _problem(citation, 'has an expression of concern');
      isCompromised = true;
    }
    for (final correction in corrections) {
      if (correction.getAttribute('RefType') != 'ErratumIn') continue;
      final erratumPmid = correction.getElement('PMID')?.innerText;
      if (erratumPmid != null && citation.source.erratum == erratumPmid) {
        continue;
      }
      final label = erratumPmid == null ? 'erratum' : 'erratum $erratumPmid';
      errata.add('${citation.factId}: ${citation.source.reference} ($label)');
    }
    final doi = record
        .getElement('PubmedData')
        ?.getElement('ArticleIdList')
        ?.childElements
        .firstWhereOrNull((id) => id.getAttribute('IdType') == 'doi')
        ?.innerText;
    if (citation.source.doi != null &&
        citation.source.doi!.toLowerCase() != doi?.toLowerCase()) {
      _problem(citation, 'has the doi $doi');
    }
    if (isCompromised) return;
    _checkQuote(citation, [...texts('ArticleTitle'), ...texts('AbstractText')]);
  }

  Future<void> _checkLabels(Iterable<_Citation> citations) async {
    final bySetId = groupBy(citations, (c) => c.source.setId!);
    for (final MapEntry(key: setId, value: citations) in bySetId.entries) {
      final label = await _answer(
        Uri.https(
            'api.fda.gov', 'drug/label.json', {'search': 'set_id:"$setId"'}),
        _labelFields,
      );
      if (label == null) {
        for (final citation in citations) {
          _unchecked(citation);
        }
        continue;
      }
      for (final citation in citations) {
        _checkLabel(citation, label);
      }
    }
  }

  void _checkLabel(_Citation citation, Map<String, dynamic> label) {
    if (label.isEmpty) return _problem(citation, 'is not in openFDA');

    final isApproved = switch (label) {
      {'openfda': {'application_number': final List<dynamic> numbers}} =>
        numbers.any((n) => RegExp(r'^(NDA|BLA|ANDA)\d+$').hasMatch('$n')),
      _ => false,
    };
    if (!isApproved) return _problem(citation, 'has no approval number');
    _checkQuote(citation, [
      for (final field in label.values)
        if (field is List) ...field.whereType<String>(),
    ]);
  }

  void _checkQuote(_Citation citation, Iterable<String> texts) {
    if (citation.source.checkedBy == QuoteCheck.hand) return;

    final sections = [...texts.map(_withSingleSpaces)];
    final text = sections.join('\n');
    var end = 0;
    for (final part in citation.source.quoteParts.map(_withSingleSpaces)) {
      if (_wordCount(part) < 3 && !sections.contains(part)) {
        return _problem(
            citation, 'has a quote part shorter than 3 words: "$part"');
      }
      final start = _indexOfBounded(text, part, end);
      if (start < 0) return _problem(citation, 'does not say "$part"');
      end = start + part.length;
    }
    found.add(citation.factId);
  }

  void _unchecked(_Citation citation) =>
      unchecked.add('${citation.factId}: ${citation.source.reference}');

  void _problem(_Citation citation, String problem) =>
      problems.add('${citation.factId}: ${citation.source.reference} $problem');

  Future<T?> _answer<T>(Uri address, T Function(String body) read) async {
    for (var attempt = 1;; attempt++) {
      try {
        final response =
            await _client.get(address).timeout(const Duration(seconds: 30));
        if (response.statusCode != 200 && response.statusCode != 404) {
          throw HttpException('status ${response.statusCode}');
        }
        return read(utf8.decode(response.bodyBytes));
      } on Exception catch (error) {
        if (attempt == 6) {
          warnings.add('${address.host} did not answer: $error');
          return null;
        }
        await Future<void>.delayed(pause * attempt);
      }
    }
  }
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
Map<String, XmlElement> _paperRecords(String body) {
  final root = XmlDocument.parse(body).rootElement;
  if (root.name.local != 'PubmedArticleSet') {
    throw FormatException('no records', body);
  }
  final records = <String, XmlElement>{};
  for (final record in root.childElements) {
    final pmid = record.findAllElements('PMID').firstOrNull?.innerText;
    if (pmid == null) throw FormatException('record without PMID', body);
    records[pmid] = record;
  }
  return records;
}

/// @agent claude-opus-5-6
Map<String, dynamic> _labelFields(String body) => switch (jsonDecode(body)) {
      {'results': [final Map<String, dynamic> label, ...]} => label,
      {'error': {'code': 'NOT_FOUND'}} => const {},
      _ => throw FormatException('no label', body),
    };

/// @agent claude-opus-5-6
String _withSingleSpaces(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();

final _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);
final _digit = RegExp(r'[0-9]');

/// @agent gemini-4-neon
int _wordCount(String text) => text.split(' ').where(_wordChar.hasMatch).length;

/// @agent gemini-4-neon
int _indexOfBounded(String text, String part, int from) {
  var offset = from;
  while (true) {
    final start = text.indexOf(part, offset);
    if (start < 0) return -1;
    final end = start + part.length;
    if (_isLeftBoundary(text, part, start) &&
        _isRightBoundary(text, part, end)) {
      return start;
    }
    offset = start + 1;
  }
}

/// @agent gemini-4-neon
bool _isLeftBoundary(String text, String part, int start) {
  if (start == 0) return true;
  final before = text[start - 1];
  final first = part[0];
  if (_wordChar.hasMatch(first) && _wordChar.hasMatch(before)) return false;
  if (_digit.hasMatch(first)) {
    if (before == '-' || before == '−') return false;
    if ((before == '.' || before == ',') &&
        start > 1 &&
        _digit.hasMatch(text[start - 2])) {
      return false;
    }
  }
  return true;
}

/// @agent gemini-4-neon
bool _isRightBoundary(String text, String part, int end) {
  if (end == text.length) return true;
  final after = text[end];
  final last = part[part.length - 1];
  if (_wordChar.hasMatch(last) && _wordChar.hasMatch(after)) return false;
  if (_digit.hasMatch(last) &&
      (after == '.' || after == ',') &&
      end + 1 < text.length &&
      _digit.hasMatch(text[end + 1])) {
    return false;
  }
  return true;
}
